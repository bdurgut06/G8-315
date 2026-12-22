-- =============================================================================
-- CENG315 G8 - Makerspace Management System
-- Drops every table created by db/create_tables.sql (and all of their data),
-- together with their triggers and the packages g8_counters and g8_rules.
-- Run as the application user (G8). Tables are dropped children first, so no
-- CASCADE CONSTRAINTS is needed; IF EXISTS (Oracle 23ai) skips missing ones.
-- =============================================================================

DROP TABLE IF EXISTS incident_machine PURGE;
DROP TABLE IF EXISTS incident_member PURGE;
DROP TABLE IF EXISTS incident PURGE;
DROP TABLE IF EXISTS workshop_registration PURGE;
DROP TABLE IF EXISTS workshop_instructor PURGE;
DROP TABLE IF EXISTS workshop PURGE;
DROP TABLE IF EXISTS reservation PURGE;
DROP TABLE IF EXISTS certification PURGE;
DROP TABLE IF EXISTS machine PURGE;
DROP TABLE IF EXISTS machine_type PURGE;
DROP TABLE IF EXISTS room PURGE;
DROP TABLE IF EXISTS membership PURGE;
DROP TABLE IF EXISTS membership_type PURGE;
DROP TABLE IF EXISTS staff PURGE;
DROP TABLE IF EXISTS instructor PURGE;
DROP TABLE IF EXISTS member PURGE;
DROP TABLE IF EXISTS person_phone PURGE;
DROP TABLE IF EXISTS person PURGE;

-- Packages used by the triggers of create_tables.sql and triggers.sql (the
-- triggers are dropped with their tables).
DROP PACKAGE IF EXISTS g8_rules;
DROP PACKAGE IF EXISTS g8_counters;
