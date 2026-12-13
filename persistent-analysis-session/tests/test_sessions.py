"""Loopback checks. Run with python -m unittest discover -s tests."""

import http.client
import json
import os
import pickle
import secrets
import shutil
import socket
import subprocess
import sys
import tempfile
import time
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path


SCRIPTS = Path(__file__).resolve().parents[1] / "skills/persistent-analysis-session/scripts"


def request(port, token, code=None):
    client = http.client.HTTPConnection("127.0.0.1", port, timeout=5)
    headers = {"Authorization": "Bearer " + token} if token else {}
    try:
        if code is None:
            client.request("GET", "/status", headers=headers)
        else:
            client.request("POST", "/run", code.encode(), headers)
        reply = client.getresponse()
        return reply.status, json.loads(reply.read())
    finally:
        client.close()


class SessionTests(unittest.TestCase):
    def check_server(self, prefix, command):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            token = secrets.token_hex(32)
            env = {k: v for k, v in os.environ.items() if not k.startswith(prefix)}
            env.update({prefix + "SKIP_LOAD": "1", "ANALYSIS_SESSION_TOKEN": token})
            with socket.socket() as unused:
                unused.bind(("127.0.0.1", 0))
                port = unused.getsockname()[1]
            env[prefix + "PORT"] = str(port)
            for key, bad in [(prefix + "HOST", "0.0.0.0"), ("ANALYSIS_SESSION_TOKEN", "")]:
                result = subprocess.run(command, cwd=root, env={**env, key: bad},
                                        capture_output=True, timeout=10)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(key.encode(), result.stderr)

            log = root / "test.log"
            with log.open("wb") as stream:
                proc = subprocess.Popen(command, cwd=root, env=env, stderr=stream)
                try:
                    for _ in range(200):
                        if b"listening on" in log.read_bytes() or proc.poll() is not None:
                            break
                        time.sleep(0.05)
                    self.assertIn(b"listening on", log.read_bytes())
                    self.assertEqual(request(port, None)[0], 401)
                    self.assertEqual(request(port, "wrong", "probe = 100")[0], 401)
                    status, info = request(port, token)
                    self.assertEqual(status, 200)
                    self.assertFalse(info["loaded"])
                    self.assertNotIn("probe", info["objects"])
                    self.assertTrue(request(port, token, "probe = 41")[1]["ok"])
                    self.assertEqual(request(port, token, "missing_function()")[0], 400)
                    self.assertIn("42", request(port, token, "print(probe + 1)")[1]["output"])
                    if prefix == "PY_SESSION_":
                        self.check_busy(root, port, token)
                finally:
                    proc.terminate()
                    proc.wait(timeout=5)
            self.assertNotIn(token.encode(), log.read_bytes())

    def check_busy(self, root, port, token):
        code = ("from pathlib import Path\nimport time\nPath('ready').touch()\n"
                "for _ in range(300):\n    if Path('done').exists(): break\n    time.sleep(.01)")
        with ThreadPoolExecutor(1) as executor:
            running = executor.submit(request, port, token, code)
            try:
                for _ in range(100):
                    if (root / "ready").exists():
                        break
                    time.sleep(0.01)
                self.assertTrue((root / "ready").exists())
                self.assertEqual(request(port, token, "probe = 99")[0], 409)
            finally:
                (root / "done").touch()
            self.assertTrue(running.result()[1]["ok"])
            self.assertIn("41", request(port, token, "print(probe)")[1]["output"])

    def test_python(self):
        self.check_server("PY_SESSION_", [sys.executable, str(SCRIPTS / "python_session_server.py")])

    @unittest.skipUnless(shutil.which("Rscript"), "Rscript not found")
    def test_r(self):
        self.check_server("R_SESSION_", ["Rscript", "--vanilla", str(SCRIPTS / "r_session_server.R")])
