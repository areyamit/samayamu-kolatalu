ROLES
--------
--
-- Connected as tsdbadmin
--
CREATE ROLE eos_db_admin LOGIN CREATEDB CREATEROLE NOSUPERUSER; -- This role wiil create and own "eosdb" database
ALTER ROLE eos_db_admin WITH PASSWORD 'XXXXXX';
GRANT CONNECT ON DATABASE tsdb TO eos_db_admin;
GRANT eos_db_admin TO tsdbadmin;
ALTER DATABASE tsdb OWNER TO eos_db_admin;

-- List database owners
SELECT datname AS database_name, pg_catalog.pg_get_userbyid(datdba) AS owner
FROM pg_database;

--
-- Connected as eos_db_admin
--
-- Confirm that eos_db_admin is the owner of tsdb
SELECT datname AS database_name, pg_catalog.pg_get_userbyid(datdba) AS owner
FROM pg_database
WHERE datname = current_database();

CREATE SCHEMA api; 
CREATE SCHEMA meta;
CREATE SCHEMA tsdata;

-- Confirm that eos_db_admin is the owner of schemas: api, meta and tsdata
SELECT nspname AS schema_name, pg_catalog.pg_get_userbyid(nspowner) AS owner
FROM pg_namespace
ORDER BY schema_name;

-- Create roles
CREATE ROLE customer_role NOLOGIN INHERIT NOCREATEDB NOCREATEROLE NOSUPERUSER;
CREATE ROLE anonymous NOLOGIN NOINHERIT NOCREATEDB NOCREATEROLE NOSUPERUSER;
CREATE ROLE authenticator LOGIN NOINHERIT NOCREATEDB NOCREATEROLE NOSUPERUSER;
ALTER ROLE authenticator WITH PASSWORD 'XXXXX';
 
-- Grant role privileges
---------------     
GRANT USAGE ON SCHEMA api TO customer_role;
GRANT USAGE ON SCHEMA meta TO customer_role; -- Required by functions in API schema to access tables in META schema
GRANT USAGE ON SCHEMA tsdata TO customer_role; -- Required by functions in API schema to access tables in TSDATA schema

GRANT CONNECT ON DATABASE  tsdb TO authenticator;

ALTER DEFAULT PRIVILEGES IN SCHEMA api GRANT SELECT ON TABLES TO customer_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA api GRANT EXECUTE ON FUNCTIONS TO customer_role;
 
ALTER DEFAULT PRIVILEGES IN SCHEMA meta GRANT SELECT ON TABLES TO customer_role; -- Required by functions and views in API schema to access tables in META schema
 
ALTER DEFAULT PRIVILEGES IN SCHEMA tsdata GRANT SELECT ON TABLES TO customer_role; -- Required by functions and views in API schema to access tables in TSDATA schema
ALTER DEFAULT PRIVILEGES IN SCHEMA tsdata GRANT EXECUTE ON FUNCTIONS TO customer_role; -- Functions in API schema call functions in TSDATA schema

REVOKE CONNECT ON DATABASE tsdb FROM PUBLIC;

ALTER DEFAULT PRIVILEGES IN SCHEMA api REVOKE ALL ON TABLES FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA api REVOKE ALL ON FUNCTIONS FROM PUBLIC;

ALTER DEFAULT PRIVILEGES IN SCHEMA meta REVOKE ALL ON TABLES FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA meta REVOKE ALL ON FUNCTIONS FROM PUBLIC;

ALTER DEFAULT PRIVILEGES IN SCHEMA tsdata REVOKE ALL ON TABLES FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA tsdata REVOKE ALL ON FUNCTIONS FROM PUBLIC; 

-- Grant role to roles
GRANT anonymous TO authenticator;

----create eos_db_consumer role
CREATE ROLE eos_db_consumer WITH LOGIN PASSWORD '******';
GRANT CONNECT ON DATABASE  tsdb TO eos_db_consumer;
--Grant role privileges
GRANT USAGE ON SCHEMA tsdata to eos_db_consumer

-- Create eos_db_reader
CREATE ROLE eos_db_reader LOGIN INHERIT NOCREATEDB NOCREATEROLE NOSUPERUSER;
ALTER ROLE eos_db_reader WITH PASSWORD 'XXXXXX';
GRANT CONNECT ON DATABASE tsdb TO eos_db_reader;

GRANT USAGE ON SCHEMA api TO eos_db_reader;
GRANT USAGE ON SCHEMA meta TO eos_db_reader; 
GRANT USAGE ON SCHEMA tsdata TO eos_db_reader;

ALTER DEFAULT PRIVILEGES IN SCHEMA api GRANT SELECT ON TABLES TO eos_db_reader;
ALTER DEFAULT PRIVILEGES IN SCHEMA meta GRANT SELECT ON TABLES TO eos_db_reader; 
ALTER DEFAULT PRIVILEGES IN SCHEMA tsdata GRANT SELECT ON TABLES TO eos_db_reader;

GRANT SELECT ON ALL TABLES IN SCHEMA meta TO eos_db_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA tsdata TO eos_db_reader;
