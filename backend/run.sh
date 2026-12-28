#!/bin/bash
# Starts the backend. Press Ctrl+C to stop it.
cd "$(dirname "$0")"
.venv/bin/python -m uvicorn app.main:app --reload --reload-dir app --port 8000
