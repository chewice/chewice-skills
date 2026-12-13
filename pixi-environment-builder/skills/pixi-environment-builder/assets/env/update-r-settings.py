"""Patch only the requested VS Code settings in a Linux Pixi workspace."""
import argparse
import json
import os
from pathlib import Path
import re
import stat
import tempfile


def unique_keys(pairs):
    obj = dict(pairs)
    if len(obj) != len(pairs):
        raise ValueError("duplicate settings keys")
    return obj


def invalid_constant(_):
    raise ValueError("invalid JSON constant")


DECODER = json.JSONDecoder(object_pairs_hook=unique_keys, parse_constant=invalid_constant)
STRING = r'"(?:[^"\\]|\\.)*"'


def patch_object(text, changes):
    # Mask JSONC comments and trailing commas without shifting character offsets.
    # Match quoted strings first so URLs, escape sequences and literal commas survive.
    def mask(match):
        token = match[0]
        if token == ',' and clean[:match.start()].rstrip().endswith(('{', '[', ',')):
            raise ValueError("unexpected comma in settings")
        return token if token.startswith('"') else ' ' * len(token)

    clean = re.sub(STRING + r'|//[^\r\n]*|/\*.*?\*/', mask, text, flags=re.S)
    clean = re.sub(STRING + r'|,(?=\s*[}\]])', mask, clean)
    original = DECODER.decode(clean)
    if not isinstance(original, dict):
        raise ValueError("expected a settings object")

    # The decoder already checked the syntax. Locate each value in the original
    # text and replace only its span, leaving unrelated keys and comments intact.
    opening = clean.index("{") + 1
    end = opening
    edits = []
    for key, old in original.items():
        _, end = DECODER.raw_decode(clean, clean.index('"', end))
        start = clean.index(':', end) + 1
        while clean[start].isspace():
            start += 1
        _, end = DECODER.raw_decode(clean, start)
        if key not in changes:
            continue
        new = changes[key]
        if isinstance(new, dict):
            value = patch_object(text[start:end], new)
        elif isinstance(old, (dict, list)):
            raise ValueError("unexpected structured value for " + key)
        elif type(new) is type(old) and old == new:
            continue
        else:
            value = json.dumps(new)
        edits.append((start, end, value))

    for start, end, value in reversed(edits):
        text = text[:start] + value + text[end:]
    added = {key: value for key, value in changes.items() if key not in original}
    if added:
        nl = '\r\n' if '\r\n' in text else '\n'
        fields = json.dumps(added, indent=4)[1:-2].replace('\n', nl)
        suffix = (',' if original else '') + ('' if text[opening:].startswith(nl) else nl)
        text = text[:opening] + fields + suffix + text[opening:]
    return text


def switch(root, name, reticulate):
    if not re.fullmatch(r'[a-zA-Z0-9_-]+', name):
        raise ValueError("invalid environment name")
    bindir = root / ".pixi" / "envs" / name / "bin"
    for program in (["R", "python"] if reticulate else ["R"]):
        if not (bindir / program).is_file() or not os.access(bindir / program, os.X_OK):
            raise ValueError(f"missing executable {program} in environment {name}")
    prefix = "${workspaceFolder}/.pixi/envs/" + name + "/bin/"
    changes = {"r.rpath.linux": prefix + "R", "r.rterm.linux": prefix + "R"}
    if reticulate:
        changes["r.env"] = {"RETICULATE_PYTHON": prefix + "python"}
        changes["python.terminal.activateEnvironment"] = False

    path = root / ".vscode" / "settings.json"
    if path.parent.is_symlink() or path.is_symlink():
        raise ValueError("refusing to replace symlinked settings")
    before = path.read_bytes() if path.exists() else None
    if before is None:
        after = (json.dumps(changes, indent=4) + "\n").encode()
    else:
        text = before.decode("utf-8-sig")
        updated = patch_object(text, changes)
        if updated == text:
            return
        after = updated.encode("utf-8-sig" if before.startswith(b"\xef\xbb\xbf") else "utf-8")

    path.parent.mkdir(exist_ok=True)
    handle = tempfile.NamedTemporaryFile(dir=path.parent, delete=False)
    temp = Path(handle.name)
    try:
        with handle:
            handle.write(after)
        if before is not None:
            temp.chmod(stat.S_IMODE(path.stat().st_mode))
        if (path.read_bytes() if path.exists() else None) != before:
            raise ValueError("settings changed during update")
        os.replace(temp, path)
    finally:
        temp.unlink(missing_ok=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("environment", nargs="?", default="default")
    parser.add_argument("--reticulate", action="store_true")
    args = parser.parse_args()
    try:
        switch(Path(__file__).resolve().parents[1], args.environment, args.reticulate)
    except (OSError, ValueError, RecursionError) as exc:
        parser.exit(1, f"Could not safely update .vscode/settings.json: {exc}\n")
