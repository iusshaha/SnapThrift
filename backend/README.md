# SnapThrift backend

FastAPI and PostgreSQL.

## Run it
1. Start Docker Desktop and the database.
2. The first time only: `bash setup.sh`
3. Start the backend: `bash run.sh`. Press Ctrl+C to stop.
4. Open http://localhost:8000/api/health

`bash test.sh` runs the tests. The database must be running.

## Files
| File | What it does |
|---|---|
| `app/main.py` | Starts the app. It also has the health check |
| `app/config.py` | Reads the settings from `.env` |
| `app/database.py` | Keeps the connections to PostgreSQL |
| `tests/` | The tests |
