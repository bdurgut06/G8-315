-- =============================================================================
-- CENG315 G8 - Makerspace Management System
-- Rebuilds the whole schema from scratch: drops every table, creates the
-- tables again and inserts the sample data. Use it whenever the tables or
-- their data get into a bad state.
--
-- Run as the application user (G8) on FREEPDB1, from any SQL*Plus-compatible
-- client. The other files are found next to this one (@@):
--   SQL*Plus / SQLcl : @db/rebuild.sql
--   SQL Developer    : open this file and press F5 (Run Script)
--   Container        : scripts/rebuild_db.sh   (Windows: scripts\rebuild_db.ps1)
--
-- WARNING: every row in the 18 tables is deleted and replaced by the sample data.
-- The first error stops the script (in SQL*Plus and SQLcl), and the data
-- load is rolled back as a whole.
-- =============================================================================

WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET FEEDBACK OFF
SET VERIFY OFF

PROMPT
PROMPT == 1/3  Dropping the tables (db/drop_tables.sql)
@@drop_tables.sql

PROMPT == 2/3  Creating the tables (db/create_tables.sql)
@@create_tables.sql

PROMPT == 3/3  Inserting the sample data (db/populate.sql)
@@populate.sql

-- Triggers, views and other objects go here when they exist: after the data,
-- because the sample data contains past rows that BR-4 / BR-22 would reject.

PROMPT
PROMPT == Done. Rows per table:
@@row_counts.sql
