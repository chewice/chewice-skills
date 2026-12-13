# Local HTTP under Bash

Use a trusted terminal with shell tracing off. Scripts below are relative to the skill directory. For a project launch use the actual script path and project working directory. Choose an unused port. Keep the same shell for launch and requests. Do not forward the port, log headers or paste the token into chat.

## Launch one backend

```bash
set +x
base=http://127.0.0.1:8787
start_session() {
  token=$(openssl rand -hex 32) || return 1
  ANALYSIS_SESSION_TOKEN="$token" "$@" &
  session_pid=$!
}

start_session env PY_SESSION_SKIP_LOAD=1 PY_SESSION_PORT=8787 python3 scripts/python_session_server.py
# R alternative
# start_session env R_SESSION_SKIP_LOAD=1 R_SESSION_PORT=8787 Rscript scripts/r_session_server.R
```

If OpenSSL is unavailable use `python3 -c 'import secrets; print(secrets.token_hex(32))'` as the generator. The server requires exactly 64 lowercase hexadecimal characters. Keep the token in a private shell variable or approved secret store. Use a new token for every process.

## Verify and submit

Wait for this process's listening message before sending the secret. Confirm unauthenticated access returns 401. With curl 7.55 or later, read the header from stdin to keep the token out of command arguments.

```bash
curl --noproxy '*' -sS -i "$base/status"
session_request() {
  printf 'Authorization: Bearer %s\n' "$token" |
    curl --noproxy '*' -sS -i --header @- "$@"
}
session_request "$base/status"
session_request --data-binary 'probe = 41' "$base/run"
session_request --data-binary 'print(probe + 1)' "$base/run"
```

Expect HTTP 200 with `ok: true`, `loaded: false` on status and 42 on the second run. A 409 indicates a busy session. A 400 can include a script error. Inspect the response before proceeding.

End only your own new test server after checking its identity. Start a separate real session with skip-load disabled. For example, choose one launch below and adjust paths. Verify authenticated status and the object before submitting a trusted file.

```bash
start_session env PY_SESSION_SKIP_LOAD=0 PY_SESSION_PORT=8787 PY_SESSION_OBJECT_PATH=data/cells.h5ad PY_SESSION_OBJECT_NAME=adata python3 tools/python_session_server.py
# start_session env R_SESSION_SKIP_LOAD=0 R_SESSION_PORT=8787 R_SESSION_OBJECT_PATH=data/object.rds R_SESSION_OBJECT_NAME=obj Rscript tools/r_session_server.R
# Once the expected process is listening
session_request "$base/status"
session_request --data-binary @scripts/step_01.py "$base/run"
```

For a project Makefile, pass the token via the environment of the specific target and use a shell variable in the recipe. Keep credentials out of make arguments and files. Use the matching .R or .py file. Server memory and the shell variable are lost when their respective processes exit.
