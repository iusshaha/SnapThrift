-- The login your FastAPI backend uses. It cannot create tables or make admins.
-- This password is for your own computer only. Use a new one before you put the project online.
CREATE ROLE snapthrift_api LOGIN PASSWORD 'snapthrift_local' IN ROLE snapthrift_app;
