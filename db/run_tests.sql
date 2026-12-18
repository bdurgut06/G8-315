-- =============================================================================
-- CENG315 G8 - Makerspace Management System
-- Runs all tests: the end-of-transaction rules (test_counters.sql) and the
-- business-rule triggers (test_triggers.sql). No data is changed.
--   SQL*Plus / SQLcl : @db/run_tests.sql
--   Container        : scripts/rebuild_db.sh test
-- =============================================================================

PROMPT
PROMPT ######## Counter columns and deferred CHECK constraints (db/test_counters.sql)
@@test_counters.sql

PROMPT
PROMPT ######## Business-rule triggers (db/test_triggers.sql)
@@test_triggers.sql
