"""The connection to PostgreSQL.

A pool keeps a few connections open, so each request does not have to make a new one.
"""
from psycopg.rows import dict_row
from psycopg_pool import ConnectionPool

from app.config import settings

pool = ConnectionPool(
    settings.database_url,
    min_size=1,
    max_size=5,
    timeout=5,
    check=ConnectionPool.check_connection,  # replaces connections that were lost
    open=False,  # main.py opens it when the app starts
    kwargs={"row_factory": dict_row},  # rows come back as dictionaries
)
