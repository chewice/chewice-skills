# Windows PowerShell

Use PowerShell 7 or later for the example below. On older versions use a client that bypasses proxies for loopback and sends the same Authorization header without putting secrets on the command line. Avoid mixing WSL paths and native interpreters.

## Start one test process

Run from the skill directory in a private shell. Use the project's actual interpreter and paths as needed. Select an unused port. Keep the secret in this shell, never in history, a PID file, a log or a project record.

```powershell
$exe = 'python'
$server = 'scripts\python_session_server.py'
$env:PY_SESSION_SKIP_LOAD = '1'
$env:PY_SESSION_PORT = '8787'
# For R replace the four lines above with
# $exe = 'Rscript'
# $server = 'scripts\r_session_server.R'
# $env:R_SESSION_SKIP_LOAD = '1'
# $env:R_SESSION_PORT = '8787'

$bytes = [byte[]]::new(32)
[Security.Cryptography.RandomNumberGenerator]::Fill($bytes)
$token = [BitConverter]::ToString($bytes).Replace('-', '').ToLowerInvariant()
$headers = @{Authorization = "Bearer $token"}
$log = Join-Path $env:TEMP ("session-" + [guid]::NewGuid().ToString('N'))
$env:ANALYSIS_SESSION_TOKEN = $token
try {
    $p = Start-Process -FilePath $exe -ArgumentList ('"' + $server + '"') `
        -WorkingDirectory (Get-Location).Path -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput "$log.out" -RedirectStandardError "$log.err"
} finally {
    Remove-Item Env:ANALYSIS_SESSION_TOKEN -ErrorAction SilentlyContinue
}
$p.Id
Get-Content "$log.err"
```

Wait for the listening message in this process's error log and confirm `$p.HasExited` is false before sending credentials. On failure, inspect the log and avoid contacting an unknown service on the same port.

## Check the connection and shared state

```powershell
$base = 'http://127.0.0.1:8787'
$req = @{ NoProxy = $true; MaximumRedirection = 0 }
(Invoke-WebRequest @req -Uri "$base/status" -SkipHttpErrorCheck).StatusCode
$req.Headers = $headers
Invoke-RestMethod @req -Uri "$base/status"
Invoke-RestMethod @req -Method Post -Uri "$base/run" -Body 'probe = 41'
Invoke-RestMethod @req -Method Post -Uri "$base/run" -Body 'print(probe + 1)'
```

Expect 401 without credentials, `loaded: false` in the authenticated status, `ok: true` and then 42. A busy response (409) means the request was rejected. Inspect errors before retrying.

Stop only your own temporary test process using its verified process object. Never use a stale PID alone to identify a user process.

## Real data

Set `$env:PY_SESSION_OBJECT_PATH` and `$env:PY_SESSION_OBJECT_NAME` or their R counterparts. Repeat the launch block with the selected skip-load variable set to `'0'`, generating a new secret and choosing the project's log location. Check the new process and status as above. Remove stale launch variables from the shell when done.

```powershell
$code = Get-Content -Raw -Encoding UTF8 -LiteralPath 'scripts\step_01.py'
Invoke-RestMethod @req -Method Post -Uri "$base/run" `
    -ContentType 'text/plain; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes($code))
```

Use the same command with a trusted .R file for R. Keep the session available only as long as needed.
