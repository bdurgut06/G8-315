-- =============================================================================
-- CENG315 G8 - Makerspace Management System
-- Demonstrates the end-of-transaction rules of Section 7.3 (S1 total, BR-12,
-- BR-13): counter columns kept by triggers + DEFERRABLE INITIALLY DEFERRED
-- CHECK constraints.
--
-- Run after db/rebuild.sql, as the application user (G8):
--   SQL*Plus / SQLcl : @db/test_counters.sql
-- Every test rolls back or fails at COMMIT, so the sample data is unchanged.
-- Expected: tests 1-3 print "OK", tests 4-7 print an Oracle error
-- (ORA-02091 / ORA-02290 at COMMIT, ORA-20001..20003 for direct changes).
-- If a result is not the expected one, a FAIL line is printed and the script
-- ends with an error (and a non-zero exit code of SQL*Plus).
-- =============================================================================

WHENEVER SQLERROR CONTINUE
SET FEEDBACK OFF
SET SERVEROUTPUT ON
SET DEFINE OFF
SET PAGESIZE 50
SET LINESIZE 120
VARIABLE g_failed NUMBER
VARIABLE g_pending NUMBER
EXECUTE :g_failed := 0

PROMPT
PROMPT == Counters of the sample data (all must satisfy the rules)
SELECT 'PERSON with role_count < 1' AS violation, COUNT(*) AS cnt FROM person WHERE role_count < 1
UNION ALL SELECT 'WORKSHOP with lead_count <> 1', COUNT(*) FROM workshop WHERE lead_count <> 1
UNION ALL SELECT 'INCIDENT with no member/room/machine', COUNT(*) FROM incident
          WHERE room_id IS NULL AND involvement_count = 0
UNION ALL SELECT 'role_count differs from subclass rows', COUNT(*) FROM person p
          WHERE p.role_count <> (SELECT COUNT(*) FROM member m WHERE m.person_id = p.person_id)
                             + (SELECT COUNT(*) FROM instructor i WHERE i.person_id = p.person_id)
                             + (SELECT COUNT(*) FROM staff s WHERE s.person_id = p.person_id)
UNION ALL SELECT 'lead_count differs from LEAD rows', COUNT(*) FROM workshop w
          WHERE w.lead_count <> (SELECT COUNT(*) FROM workshop_instructor wi
                                  WHERE wi.workshop_id = w.workshop_id AND wi.role = 'LEAD')
UNION ALL SELECT 'involvement_count differs from rows', COUNT(*) FROM incident i
          WHERE i.involvement_count <> (SELECT COUNT(*) FROM incident_member im WHERE im.incident_id = i.incident_id)
                                     + (SELECT COUNT(*) FROM incident_machine ix WHERE ix.incident_id = i.incident_id);

PROMPT
PROMPT == Test 1: a person inserted together with a MEMBER row (expected: OK)
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth)
VALUES (9001, 'Test', 'Person', 'test.person@mail.example.com', DATE '2000-01-01');
INSERT INTO member (person_id, registration_date, emergency_contact_phone)
VALUES (9001, DATE '2026-12-18', '+90 555 000 0000');
SELECT person_id, role_count FROM person WHERE person_id = 9001;
-- SET CONSTRAINT ... IMMEDIATE checks the deferred rule now without committing
BEGIN
    EXECUTE IMMEDIATE 'SET CONSTRAINT ck_person_role_count IMMEDIATE';
    DBMS_OUTPUT.PUT_LINE('OK');
EXCEPTION WHEN OTHERS THEN
    :g_failed := :g_failed + 1;
    DBMS_OUTPUT.PUT_LINE('FAIL: ' || SQLERRM);
END;
/
ROLLBACK;

PROMPT
PROMPT == Test 2: a workshop inserted together with its LEAD (expected: OK)
INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
SELECT 9001, 'Test workshop', TIMESTAMP '2027-03-01 10:00:00', TIMESTAMP '2027-03-01 12:00:00',
       1, 0, 'SCHEDULED', MIN(room_id) FROM room;
INSERT INTO workshop_instructor (workshop_id, instructor_id, role)
SELECT 9001, MIN(person_id), 'LEAD' FROM instructor;
SELECT workshop_id, lead_count FROM workshop WHERE workshop_id = 9001;
BEGIN
    EXECUTE IMMEDIATE 'SET CONSTRAINT ck_workshop_lead_count IMMEDIATE';
    DBMS_OUTPUT.PUT_LINE('OK');
EXCEPTION WHEN OTHERS THEN
    :g_failed := :g_failed + 1;
    DBMS_OUTPUT.PUT_LINE('FAIL: ' || SQLERRM);
END;
/
ROLLBACK;

PROMPT
PROMPT == Test 3: an incident inserted together with an involved machine (expected: OK)
INSERT INTO incident (incident_id, occurred_at, description, severity, status, reported_by)
SELECT 9001, TIMESTAMP '2026-12-18 10:00:00', 'Test incident', 'LOW', 'OPEN', MIN(person_id) FROM staff;
INSERT INTO incident_machine (incident_id, machine_id)
SELECT 9001, MIN(machine_id) FROM machine;
SELECT incident_id, room_id, involvement_count FROM incident WHERE incident_id = 9001;
BEGIN
    EXECUTE IMMEDIATE 'SET CONSTRAINT ck_incident_involvement IMMEDIATE';
    DBMS_OUTPUT.PUT_LINE('OK');
EXCEPTION WHEN OTHERS THEN
    :g_failed := :g_failed + 1;
    DBMS_OUTPUT.PUT_LINE('FAIL: ' || SQLERRM);
END;
/
ROLLBACK;

PROMPT
PROMPT == Test 4: a person without any role (expected: error at COMMIT, ORA-02091 / ORA-02290)
INSERT INTO person (person_id, first_name, last_name, email)
VALUES (9002, 'No', 'Role', 'no.role@mail.example.com');
BEGIN SELECT COUNT(*) INTO :g_pending FROM person WHERE person_id = 9002; END;
/
COMMIT;
DECLARE v_rows PLS_INTEGER; BEGIN
    SELECT COUNT(*) INTO v_rows FROM person WHERE person_id = 9002;
    IF :g_pending <> 1 OR v_rows <> 0 THEN
        :g_failed := :g_failed + 1;
        DBMS_OUTPUT.PUT_LINE('FAIL: the row was ' || CASE WHEN v_rows > 0 THEN 'committed' ELSE 'not inserted' END);
    END IF;
END;
/

PROMPT
PROMPT == Test 5: a workshop without a LEAD instructor (expected: error at COMMIT)
INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
SELECT 9002, 'Workshop without lead', TIMESTAMP '2027-03-02 10:00:00', TIMESTAMP '2027-03-02 12:00:00',
       1, 0, 'SCHEDULED', MIN(room_id) FROM room;
INSERT INTO workshop_instructor (workshop_id, instructor_id, role)
SELECT 9002, MIN(person_id), 'ASSISTANT' FROM instructor;
BEGIN SELECT COUNT(*) INTO :g_pending FROM workshop WHERE workshop_id = 9002; END;
/
COMMIT;
DECLARE v_rows PLS_INTEGER; BEGIN
    SELECT COUNT(*) INTO v_rows FROM workshop WHERE workshop_id = 9002;
    IF :g_pending <> 1 OR v_rows <> 0 THEN
        :g_failed := :g_failed + 1;
        DBMS_OUTPUT.PUT_LINE('FAIL: the row was ' || CASE WHEN v_rows > 0 THEN 'committed' ELSE 'not inserted' END);
    END IF;
END;
/

PROMPT
PROMPT == Test 6: an incident with no member, room or machine (expected: error at COMMIT)
INSERT INTO incident (incident_id, occurred_at, description, severity, status, reported_by)
SELECT 9002, TIMESTAMP '2026-12-18 11:00:00', 'Incident with no involvement', 'LOW', 'OPEN',
       MIN(person_id) FROM staff;
BEGIN SELECT COUNT(*) INTO :g_pending FROM incident WHERE incident_id = 9002; END;
/
COMMIT;
DECLARE v_rows PLS_INTEGER; BEGIN
    SELECT COUNT(*) INTO v_rows FROM incident WHERE incident_id = 9002;
    IF :g_pending <> 1 OR v_rows <> 0 THEN
        :g_failed := :g_failed + 1;
        DBMS_OUTPUT.PUT_LINE('FAIL: the row was ' || CASE WHEN v_rows > 0 THEN 'committed' ELSE 'not inserted' END);
    END IF;
END;
/

PROMPT
PROMPT == Test 7: changing a counter directly (expected: ORA-20001, ORA-20002, ORA-20003)
UPDATE person SET role_count = 5 WHERE person_id = (SELECT MIN(person_id) FROM person);
UPDATE workshop SET lead_count = 0 WHERE workshop_id = (SELECT MIN(workshop_id) FROM workshop);
UPDATE incident SET involvement_count = 9 WHERE incident_id = (SELECT MIN(incident_id) FROM incident);
-- the counters still have to be correct, for the changed rows and all others
DECLARE v_wrong PLS_INTEGER; BEGIN
    SELECT SUM(cnt) INTO v_wrong FROM (
        SELECT 'PERSON with role_count < 1' AS violation, COUNT(*) AS cnt FROM person WHERE role_count < 1
        UNION ALL SELECT 'WORKSHOP with lead_count <> 1', COUNT(*) FROM workshop WHERE lead_count <> 1
        UNION ALL SELECT 'INCIDENT with no member/room/machine', COUNT(*) FROM incident
                  WHERE room_id IS NULL AND involvement_count = 0
        UNION ALL SELECT 'role_count differs from subclass rows', COUNT(*) FROM person p
                  WHERE p.role_count <> (SELECT COUNT(*) FROM member m WHERE m.person_id = p.person_id)
                                     + (SELECT COUNT(*) FROM instructor i WHERE i.person_id = p.person_id)
                                     + (SELECT COUNT(*) FROM staff s WHERE s.person_id = p.person_id)
        UNION ALL SELECT 'lead_count differs from LEAD rows', COUNT(*) FROM workshop w
                  WHERE w.lead_count <> (SELECT COUNT(*) FROM workshop_instructor wi
                                          WHERE wi.workshop_id = w.workshop_id AND wi.role = 'LEAD')
        UNION ALL SELECT 'involvement_count differs from rows', COUNT(*) FROM incident i
                  WHERE i.involvement_count <> (SELECT COUNT(*) FROM incident_member im WHERE im.incident_id = i.incident_id)
                                             + (SELECT COUNT(*) FROM incident_machine ix WHERE ix.incident_id = i.incident_id));
    IF v_wrong > 0 THEN
        :g_failed := :g_failed + 1;
        DBMS_OUTPUT.PUT_LINE('FAIL: ' || v_wrong || ' wrong counter(s)');
    END IF;
END;
/
ROLLBACK;

PROMPT
PROMPT == Rows left behind by the tests (expected: 0)
SELECT (SELECT COUNT(*) FROM person WHERE person_id >= 9000)
     + (SELECT COUNT(*) FROM workshop WHERE workshop_id >= 9000)
     + (SELECT COUNT(*) FROM incident WHERE incident_id >= 9000) AS test_rows
  FROM dual;

-- Tell the caller (scripts/rebuild_db.sh) when a test failed.
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
BEGIN
    IF :g_failed > 0 THEN
        RAISE_APPLICATION_ERROR(-20000, :g_failed || ' counter test(s) failed');
    END IF;
END;
/
