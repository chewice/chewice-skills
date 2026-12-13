# Python backend

Use [python_session_server.py](../scripts/python_session_server.py) with the project's Python 3 interpreter. The server needs only the standard library. Run it from a known working directory. Choose the [Unix](http.md) or [Windows](windows.md) launcher, which supplies a fresh `ANALYSIS_SESSION_TOKEN`.

| Setting | Default | Use |
| --- | --- | --- |
| `PY_SESSION_OBJECT_PATH` | `data/object.pkl` | Trusted input relative to the server's initial directory, or an explicit path |
| `PY_SESSION_OBJECT_NAME` | `obj` | Python name for the object |
| `PY_SESSION_LOADER` | `auto` | Infer from extension or set an explicit loader below |
| `PY_SESSION_SKIP_LOAD` | `0` | Set to `1` to check the API without data |
| `PY_SESSION_PORT` | `8787` | Free local port |
| `PY_SESSION_HOST` | `127.0.0.1` | Only accepted address |

- `pickle` reads .pkl and .pickle. `joblib` requires the matching package. These formats can run code during loading. Only load trusted artifacts.
- `h5ad` uses scanpy or anndata. `csv` and `parquet` use pandas. Parquet also needs a compatible engine.
- Confirm dependencies in the chosen environment. Report missing packages and follow the project's installation rules.

Use the actual object name in fragments. For a matrix-like input, inspect type, shape and a small slice. Check the current directory after any change to relative paths. Keep the initial load in the reproducible entry point.
