#!/bin/bash
# Runs the tests. The database must be running.
cd "$(dirname "$0")"
.venv/bin/python -m pytest -q
