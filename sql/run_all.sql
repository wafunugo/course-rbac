-- run_all.sql: rebuilds the whole project
-- Usage (from the sql/ folder): psql -U postgres -d coursedb -f run_all.sql

\set ON_ERROR_STOP on

\ir 01_tables.sql
\ir 02_data.sql
\ir 03_roles.sql
\ir 04_rls.sql
\ir 05_audit.sql
\ir 06_tests.sql
