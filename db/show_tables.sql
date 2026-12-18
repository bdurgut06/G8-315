-- =============================================================================
-- CENG315 G8 - Makerspace Management System
-- Shows the contents of every table (long text columns are shortened).
--   SQL*Plus / SQLcl : @db/show_tables.sql
--   Container        : scripts/rebuild_db.sh show
-- =============================================================================

SET FEEDBACK OFF
SET PAGESIZE 200
SET LINESIZE 220
SET TRIMSPOOL ON
SET TAB OFF
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';
ALTER SESSION SET NLS_TIMESTAMP_FORMAT = 'YYYY-MM-DD HH24:MI';
SET FEEDBACK ON

COLUMN first_name FORMAT A12
COLUMN date_of_birth HEADING BIRTH_DATE
COLUMN last_name FORMAT A12
COLUMN email FORMAT A34
COLUMN phone FORMAT A17
COLUMN emergency_contact_phone FORMAT A17 HEADING EMERGENCY_PHONE
COLUMN expertise_area FORMAT A28
COLUMN staff_role FORMAT A10
COLUMN type_name FORMAT A22
COLUMN description FORMAT A40 TRUNCATED
COLUMN room_name FORMAT A20
COLUMN room_type FORMAT A10
COLUMN status FORMAT A12
COLUMN serial_no FORMAT A14
COLUMN brand FORMAT A10
COLUMN model FORMAT A14
COLUMN purpose FORMAT A26 TRUNCATED
COLUMN title FORMAT A30 TRUNCATED
COLUMN role FORMAT A9
COLUMN attendance_status FORMAT A10 HEADING ATTENDANCE
COLUMN severity FORMAT A8
COLUMN resolution_notes FORMAT A30 TRUNCATED
COLUMN involvement_role FORMAT A11 HEADING INVOLVEMENT
COLUMN damage_note FORMAT A30
COLUMN reservation_type FORMAT A7 HEADING TYPE
COLUMN is_bookable FORMAT A8 HEADING BOOKABLE
COLUMN requires_certification FORMAT A9 HEADING CERT_REQ
COLUMN reservation_id FORMAT 9999 HEADING RES_ID
COLUMN member_id FORMAT 99999 HEADING MEMBER
COLUMN room_id FORMAT 99999 HEADING ROOM
COLUMN machine_id FORMAT 99999 HEADING MACH
COLUMN machine_type_id FORMAT 9999 HEADING TYPE
COLUMN attendee_count FORMAT 999 HEADING ATT
COLUMN workshop_id FORMAT 9999 HEADING WS_ID
COLUMN incident_id FORMAT 9999 HEADING INC_ID
COLUMN reported_by FORMAT 9999 HEADING REP_BY
COLUMN involvement_count FORMAT 99 HEADING INV
COLUMN lead_count FORMAT 9 HEADING LEADS
COLUMN capacity FORMAT 999 HEADING CAP
COLUMN fee FORMAT 9990 HEADING FEE
COLUMN start_time FORMAT A16
COLUMN end_time FORMAT A16
COLUMN created_at FORMAT A16
COLUMN occurred_at FORMAT A16
COLUMN resolved_at FORMAT A16
COLUMN max_weekly_hours FORMAT 999 HEADING MAX_H
COLUMN duration_months FORMAT 999 HEADING MONTHS
COLUMN cert_validity_months FORMAT 999 HEADING VALID_M

PROMPT
PROMPT ==== PERSON
SELECT * FROM person ORDER BY person_id;
PROMPT ==== PERSON_PHONE
SELECT * FROM person_phone ORDER BY person_id, phone;
PROMPT ==== MEMBER
SELECT * FROM member ORDER BY person_id;
PROMPT ==== INSTRUCTOR
SELECT * FROM instructor ORDER BY person_id;
PROMPT ==== STAFF
SELECT * FROM staff ORDER BY person_id;
PROMPT ==== MEMBERSHIP_TYPE
SELECT * FROM membership_type ORDER BY type_id;
PROMPT ==== MEMBERSHIP
SELECT * FROM membership ORDER BY member_id, start_date;
PROMPT ==== ROOM
SELECT room_id, room_name, floor, capacity, room_type,
       CASE WHEN is_bookable THEN 'TRUE' ELSE 'FALSE' END AS is_bookable, status
  FROM room ORDER BY room_id;
PROMPT ==== MACHINE_TYPE
SELECT machine_type_id, type_name, description,
       CASE WHEN requires_certification THEN 'TRUE' ELSE 'FALSE' END AS requires_certification,
       cert_validity_months
  FROM machine_type ORDER BY machine_type_id;
PROMPT ==== MACHINE
SELECT * FROM machine ORDER BY machine_id;
PROMPT ==== CERTIFICATION
SELECT * FROM certification ORDER BY cert_id;
PROMPT ==== RESERVATION
SELECT reservation_id, reservation_type, start_time, end_time, status, created_at,
       member_id, room_id, attendee_count, machine_id, purpose
  FROM reservation ORDER BY reservation_id;
PROMPT ==== WORKSHOP
SELECT workshop_id, title, start_time, end_time, capacity, fee, status, room_id,
       machine_type_id, lead_count
  FROM workshop ORDER BY workshop_id;
PROMPT ==== WORKSHOP_INSTRUCTOR
SELECT * FROM workshop_instructor ORDER BY workshop_id, instructor_id;
PROMPT ==== WORKSHOP_REGISTRATION
SELECT * FROM workshop_registration ORDER BY workshop_id, member_id;
PROMPT ==== INCIDENT
SELECT incident_id, occurred_at, severity, status, resolved_at, reported_by, room_id,
       involvement_count, SUBSTR(description, 1, 36) AS description
  FROM incident ORDER BY incident_id;
PROMPT ==== INCIDENT_MEMBER
SELECT * FROM incident_member ORDER BY incident_id, member_id;
PROMPT ==== INCIDENT_MACHINE
SELECT * FROM incident_machine ORDER BY incident_id, machine_id;
