from fastapi.testclient import TestClient
from psycopg import OperationalError

from app.database import pool
from app.main import app


def test_backend_reaches_the_database():
    with TestClient(app) as client:
        answer = client.get("/api/health")
    assert answer.status_code == 200
    assert answer.json() == {"backend": "running", "database": "connected"}


def test_a_stopped_database_is_explained(monkeypatch):
    def fail():
        raise OperationalError("no connection")

    monkeypatch.setattr(pool, "connection", fail)
    answer = TestClient(app).get("/api/health")
    assert answer.status_code == 503
    assert answer.json()["message"] == "The database is not running. Start it, then try again."
