-- =============================================================================
-- CENG315 G8 - Makerspace Management System
-- Rebuilds the whole schema from scratch: drops every table, creates the
-- tables again, inserts the sample data and creates the business-rule
-- triggers. Use it whenever the tables or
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
PROMPT == 1/4  Dropping the tables (db/drop_tables.sql)
@@drop_tables.sql

PROMPT == 2/4  Creating the tables (db/create_tables.sql)
@@create_tables.sql

PROMPT == 3/4  Inserting the sample data (db/populate.sql)
@@populate.sql

-- The business-rule triggers come after the data, because the sample data
-- contains past rows that BR-4 / BR-22 / BR-24 would reject today.
PROMPT == 4/4  Creating the business-rule triggers (db/triggers.sql)
@@triggers.sql

PROMPT
PROMPT == Done. Rows per table:
@@row_counts.sql
