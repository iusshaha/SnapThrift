#!/bin/bash
# Run once. It installs what the backend needs, inside this folder only.
set -e
cd "$(dirname "$0")"
PY=""
for name in python3 python3.13 python3.12 python3.11 python3.14; do
  if command -v $name >/dev/null && $name -c 'import sys; sys.exit(sys.version_info < (3, 11))'; then PY=$name; break; fi
done
if [ -z "$PY" ]; then echo "You need Python 3.11 or newer: https://www.python.org/downloads/"; exit 1; fi
$PY -m venv .venv
.venv/bin/python -m pip install --quiet --upgrade pip
.venv/bin/python -m pip install --quiet -r requirements.txt
if [ ! -f .env ]; then cp .env.example .env; fi
echo "Ready. Now run: bash run.sh"
