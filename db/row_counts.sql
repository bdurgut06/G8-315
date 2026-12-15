-- =============================================================================
-- CENG315 G8 - Makerspace Management System
-- Number of rows in each of the 18 tables.
-- =============================================================================

SET PAGESIZE 50
SET FEEDBACK OFF
COLUMN table_name FORMAT A24
COLUMN row_count  FORMAT 99999

SELECT 'PERSON' AS table_name, COUNT(*) AS row_count FROM person
UNION ALL SELECT 'PERSON_PHONE', COUNT(*) FROM person_phone
UNION ALL SELECT 'MEMBER', COUNT(*) FROM member
UNION ALL SELECT 'INSTRUCTOR', COUNT(*) FROM instructor
UNION ALL SELECT 'STAFF', COUNT(*) FROM staff
UNION ALL SELECT 'MEMBERSHIP_TYPE', COUNT(*) FROM membership_type
UNION ALL SELECT 'MEMBERSHIP', COUNT(*) FROM membership
UNION ALL SELECT 'ROOM', COUNT(*) FROM room
UNION ALL SELECT 'MACHINE_TYPE', COUNT(*) FROM machine_type
UNION ALL SELECT 'MACHINE', COUNT(*) FROM machine
UNION ALL SELECT 'CERTIFICATION', COUNT(*) FROM certification
UNION ALL SELECT 'RESERVATION', COUNT(*) FROM reservation
UNION ALL SELECT 'WORKSHOP', COUNT(*) FROM workshop
UNION ALL SELECT 'WORKSHOP_INSTRUCTOR', COUNT(*) FROM workshop_instructor
UNION ALL SELECT 'WORKSHOP_REGISTRATION', COUNT(*) FROM workshop_registration
UNION ALL SELECT 'INCIDENT', COUNT(*) FROM incident
UNION ALL SELECT 'INCIDENT_MEMBER', COUNT(*) FROM incident_member
UNION ALL SELECT 'INCIDENT_MACHINE', COUNT(*) FROM incident_machine;
