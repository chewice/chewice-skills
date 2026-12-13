# R backend

Use [r_session_server.R](../scripts/r_session_server.R) with the project's Rscript. Both normal and skip-load runs need `httpuv` and `jsonlite`. Use the [Unix](http.md) or [Windows](windows.md) launcher to supply a fresh `ANALYSIS_SESSION_TOKEN`.

| Setting | Default | Use |
| --- | --- | --- |
| `R_SESSION_OBJECT_PATH` | `data/object.qs` | Trusted input relative to the initial working directory, or an explicit path |
| `R_SESSION_OBJECT_NAME` | `obj` | R name for the object |
| `R_SESSION_SKIP_LOAD` | `0` | Set to `1` to check the API without data |
| `R_SESSION_PORT` | `8787` | Free local port |
| `R_SESSION_HOST` | `127.0.0.1` | Only accepted address |

Use `readRDS()` for .rds or `qs::qread()` for .qs. Other formats require an explicit project loader. Keep the initial load reproducible.

Submit R code using the configured object name. Use explicit `print()` for visible output because the backend sources fragments. Verify `getwd()` before a relative directory change and initialize it once per session. Inspect a relevant component before working on a large or sparse object.
