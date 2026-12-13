---
name: persistent-analysis-session
description: Reuse costly R or Python objects (Seurat, AnnData, RDS, qs, h5ad, pickle, joblib, parquet) across exploratory steps, or manage a requested local session backend. Ordinary batch runs, CI and one-off reads do not need a server.
---

# Persistent Analysis Session

## Choose the simplest execution path

Check project instructions, language, environment, working directory and expected object identity. Respect the requested execution mode.

1. Reuse an accessible, trusted R/Python session or notebook kernel. Verify the expected object, its source and current state before using it. A matching variable name or resumed chat alone proves nothing about process memory.
2. For exploration within the current task, keep one ordinary interactive process alive. Load the trusted input once and submit dependent fragments in order.
3. Use the HTTP backend only when persistence across calls requires it or the user requests it. Reuse a compatible authenticated backend if available. Keep reproducible batch jobs independent unless explicitly directed.

## Set up a backend only for path 3

- Use the relevant [R](references/r.md) or [Python](references/python.md) loader and its server script. Adapt paths and dependencies to the project. Follow [Unix launch and requests](references/http.md) or [Windows PowerShell](references/windows.md). Use Unix commands in WSL only when interpreter, server and files share that environment.
- Bind exclusively to `127.0.0.1`. Generate a fresh secret for each launch and authenticate both routes. Never expose the service, record credentials or send code to an unverified process. Anyone with access can execute code as the server user.
- First run a tiny fixture or skip-load check. Verify unauthorized requests fail and consecutive authorized submissions share state. For real data use a new launch with skip-load off. Confirm `/status`, actual object contents and working directory before analysis.
- Submit trusted code serially. Check HTTP status and JSON `ok` after each call. A busy response means the request did not run. On errors or timeouts, inspect state before continuing. Partial mutations can survive failure.
- Report what remains running and how to reconnect without exposing secrets. Stop only your temporary test processes. Never terminate a user session without a request.

## Project boundaries

Follow existing script, output and log conventions. Add reusable launchers only if needed. Produce analysis or plots only on request. Keep the loader and execution order reproducible without reloading the object in each fragment.

Do not create directories, README files, findings or context entries merely because a session exists. When explicitly asked to document it, use the approved location and the [optional record template](references/analysis-record.md).
