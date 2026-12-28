"""The start of the backend."""
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from psycopg import OperationalError

from app.database import pool


@asynccontextmanager
async def lifespan(app: FastAPI):
    pool.open()  # runs when the app starts
    yield
    pool.close()  # runs when it stops


app = FastAPI(title="SnapThrift API", version="0.1.0", lifespan=lifespan)


@app.exception_handler(OperationalError)
def no_database(request: Request, error: OperationalError):
    """Say what is wrong in plain words when the database cannot be reached."""
    return JSONResponse({"message": "The database is not running. Start it, then try again."}, 503)


@app.get("/api/health", tags=["Health"])
def health():
    """Shows that the backend can reach the database."""
    with pool.connection() as db:
        db.execute("SELECT 1")
    return {"backend": "running", "database": "connected"}
