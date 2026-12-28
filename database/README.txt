SnapThrift database on your computer

You need Docker Desktop: https://docs.docker.com/desktop/setup/install/mac-install/

1. Open Docker Desktop and wait until it says it is running.
2. Open Terminal, type "cd " (with the space), drag this folder into the window and press Enter.
3. Start the database. It builds all 27 tables the first time:
   docker compose up -d
4. Check it. The last lines should say 49 and 49:
   docker compose exec db psql -U postgres -d snapthrift -f /check/04_tests.sql

See the tables
   docker compose exec db psql -U postgres -d snapthrift -c "\dt public.*" -c "\dt research.*"

Connect from an app such as TablePlus, DBeaver or pgAdmin
   Host 127.0.0.1   Port 5433   Database snapthrift   User postgres   Password postgres_local

Connect from FastAPI (put this in your .env file, and do not upload that file to GitHub)
   DATABASE_URL=postgresql://snapthrift_api:snapthrift_local@127.0.0.1:5433/snapthrift

Stop it, keeping the data
   docker compose stop

Start again from empty. THIS DELETES EVERYTHING IN THE DATABASE:
   docker compose down -v
   docker compose up -d

The SQL files run only the first time. If you change them, start again from empty.
The passwords are for your own computer only. Choose new ones before you put the project online.
