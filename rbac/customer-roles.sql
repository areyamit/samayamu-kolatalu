CREATE ROLE eos_admin NOLOGIN INHERIT NOCREATEDB NOCREATEROLE NOSUPERUSER;
CREATE ROLE cust_eos_energy NOLOGIN INHERIT NOCREATEDB NOCREATEROLE NOSUPERUSER;

GRANT eos_admin TO authenticator;
GRANT cust_eos_energy TO authenticator;
GRANT customer_role TO eos_admin;
GRANT customer_role TO cust_eos_energy;
