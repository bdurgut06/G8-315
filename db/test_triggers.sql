-- =============================================================================
-- CENG315 G8 - Makerspace Management System
-- Tests of the business-rule triggers (db/triggers.sql).
--
-- Run after db/rebuild.sql, as the application user (G8):
--   SQL*Plus / SQLcl : @db/test_triggers.sql
--   Container        : scripts/rebuild_db.sh test
--
-- The script inserts its own test rows (ids 9101..9199), runs every test in a
-- savepoint that is rolled back afterwards, and rolls everything back at the
-- end, so the sample data is unchanged. If a test fails, the script ends with
-- an error (and a non-zero exit code of SQL*Plus). Each line shows PASS or FAIL, the rule,
-- what was tried and how the database answered. Times are relative to today
-- (most tests use the Monday two weeks ahead), so the script can be run on
-- any day. It takes about 5 seconds: one fixture workshop has to start and
-- end before its participant can be certified (BR-19, BR-22, BR-24).
-- =============================================================================

WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET FEEDBACK OFF
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED FORMAT WRAPPED
SET LINESIZE 200
VARIABLE g_failed NUMBER

-- -----------------------------------------------------------------------------
-- Fixture: test people, rooms, machines and a completed training workshop
-- -----------------------------------------------------------------------------
DECLARE
    v_type_id INTEGER;
BEGIN
    -- the membership type with the highest weekly limit
    SELECT type_id INTO v_type_id FROM membership_type
     ORDER BY max_weekly_hours DESC, type_id FETCH FIRST 1 ROW ONLY;

    INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES
        (9101, 'Test', 'Member', 'test.member@test.example.com', DATE '1990-05-01');
    INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES
        (9102, 'Test', 'NoMembership', 'test.nomembership@test.example.com', DATE '1992-02-02');
    INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES
        (9103, 'Test', 'Minor', 'test.minor@test.example.com', ADD_MONTHS(TRUNC(SYSDATE), -16 * 12));
    -- 9104 is an instructor and also a member (A2)
    INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES
        (9104, 'Test', 'Instructor', 'test.instructor@test.example.com', DATE '1985-03-03');
    INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES
        (9105, 'Other', 'Instructor', 'other.instructor@test.example.com', DATE '1986-04-04');
    INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES
        (9106, 'Test', 'Technician', 'test.technician@test.example.com', DATE '1980-06-06');
    INSERT INTO member (person_id, registration_date, emergency_contact_phone)
        SELECT person_id, TRUNC(SYSDATE), '+90 555 000 0000' FROM person WHERE person_id IN (9101, 9102, 9103, 9104);
    INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (9104, 'Testing', 100);
    INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (9105, 'Testing', 100);
    INSERT INTO staff (person_id, staff_role, hire_date) VALUES (9106, 'TECHNICIAN', TRUNC(SYSDATE));

    -- one year of ACTIVE membership from today for 9101 and 9103 (not 9102)
    INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id)
        VALUES (9101, TRUNC(SYSDATE), TRUNC(SYSDATE) + 365, 0, 'ACTIVE', v_type_id);
    INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id)
        VALUES (9103, TRUNC(SYSDATE), TRUNC(SYSDATE) + 365, 0, 'ACTIVE', v_type_id);

    INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status)
        VALUES (9101, 'Test Room', 9, 10, 'LAB', TRUE, 'AVAILABLE');
    INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status)
        VALUES (9102, 'Test Storage', 9, 5, 'STORAGE', FALSE, 'AVAILABLE');
    INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status)
        VALUES (9103, 'Test Room 2', 9, 10, 'LAB', TRUE, 'AVAILABLE');

    INSERT INTO machine_type (machine_type_id, type_name, requires_certification, cert_validity_months)
        VALUES (9101, 'Test Hazardous Type', TRUE, 12);
    INSERT INTO machine_type (machine_type_id, type_name, requires_certification, cert_validity_months)
        VALUES (9102, 'Test Safe Type', FALSE, 12);
    INSERT INTO machine (machine_id, serial_no, brand, model, status, machine_type_id, room_id)
        VALUES (9101, 'TEST-SAFE-1', 'Test', 'S1', 'AVAILABLE', 9102, 9101);
    INSERT INTO machine (machine_id, serial_no, brand, model, status, machine_type_id, room_id)
        VALUES (9102, 'TEST-HAZ-1', 'Test', 'H1', 'AVAILABLE', 9101, 9101);
    INSERT INTO machine (machine_id, serial_no, brand, model, status, machine_type_id, room_id)
        VALUES (9103, 'TEST-BROKEN-1', 'Test', 'S2', 'OUT_OF_ORDER', 9102, 9101);

    -- A training workshop on the hazardous type that starts in 2 seconds and
    -- ends 1 second later: 9101 registers, attends, the workshop completes.
    INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id, machine_type_id)
        VALUES (9101, 'Test Safety Training', g8_rules.local_now + INTERVAL '2' SECOND,
                g8_rules.local_now + INTERVAL '3' SECOND, 5, 0, 'SCHEDULED', 9103, 9101);
    INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9101, 9104, 'LEAD');
    INSERT INTO workshop_registration (workshop_id, member_id) VALUES (9101, 9101);
    INSERT INTO workshop_registration (workshop_id, member_id) VALUES (9101, 9103);
    DBMS_SESSION.SLEEP(3.5);
    UPDATE workshop_registration SET attendance_status = 'ATTENDED' WHERE workshop_id = 9101;
    UPDATE workshop SET status = 'COMPLETED' WHERE workshop_id = 9101;
END;
/

-- -----------------------------------------------------------------------------
-- Tests
-- -----------------------------------------------------------------------------
DECLARE
    g_pass  PLS_INTEGER := 0;
    g_fail  PLS_INTEGER := 0;
    g_limit INTEGER;
    g_zone  VARCHAR2(64) := SESSIONTIMEZONE;

    -- Runs p_sql (one statement or a BEGIN ... END block) in a savepoint and
    -- compares the error code with p_expect (0 = must be accepted).
    -- #M# = Monday two weeks ahead, 00:00; #N# = now; #H# = one hour; #L# = weekly limit.
    PROCEDURE t(p_rule IN VARCHAR2, p_test IN VARCHAR2, p_expect IN PLS_INTEGER, p_sql IN VARCHAR2) IS
        v_sql  VARCHAR2(32767);
        v_code PLS_INTEGER := 0;
        v_msg  VARCHAR2(4000) := 'accepted';
        v_rest VARCHAR2(4000);
        v_line VARCHAR2(200);
        v_cut  PLS_INTEGER;
    BEGIN
        v_sql := REPLACE(REPLACE(REPLACE(REPLACE(p_sql,
                     '#M#', 'CAST(TRUNC(g8_rules.local_now + 14, ''IW'') AS TIMESTAMP)'),
                     '#N#', 'g8_rules.local_now'),
                     '#H#', 'INTERVAL ''1'' HOUR'),
                     '#L#', TO_CHAR(g_limit));
        SAVEPOINT before_test;
        BEGIN
            EXECUTE IMMEDIATE v_sql;
        EXCEPTION
            WHEN OTHERS THEN
                v_code := SQLCODE;
                v_msg  := SQLERRM;
        END;
        ROLLBACK TO before_test;
        EXECUTE IMMEDIATE 'ALTER SESSION SET TIME_ZONE = ''' || g_zone || '''';
        IF v_code = p_expect THEN
            g_pass := g_pass + 1;
        ELSE
            g_fail := g_fail + 1;
        END IF;
        -- The first line of the answer, wrapped at spaces into lines of at most
        -- 88 characters below each other.
        v_rest := REGEXP_SUBSTR(v_msg, '^[^' || CHR(10) || ']*');
        v_line := RPAD(CASE WHEN v_code = p_expect THEN 'PASS' ELSE 'FAIL' END, 7)
            || RPAD(p_rule, 7) || RPAD(p_test, 49);
        LOOP
            v_cut := CASE WHEN LENGTH(v_rest) <= 88 THEN LENGTH(v_rest)
                          ELSE NVL(NULLIF(INSTR(SUBSTR(v_rest, 1, 89), ' ', -1), 0), 88) END;
            DBMS_OUTPUT.PUT_LINE(v_line || RTRIM(SUBSTR(v_rest, 1, v_cut)));
            v_rest := LTRIM(SUBSTR(v_rest, v_cut + 1));
            EXIT WHEN v_rest IS NULL;
            v_line := RPAD(' ', 63) || '  ';
        END LOOP;
    END t;
BEGIN
    SELECT mt.max_weekly_hours INTO g_limit
      FROM membership m JOIN membership_type mt ON mt.type_id = m.type_id
     WHERE m.member_id = 9101;

    DBMS_OUTPUT.PUT_LINE(CHR(10) || RPAD('Result', 7) || RPAD('Rule', 7) || RPAD('Test', 49)
        || 'Answer of the database');
    DBMS_OUTPUT.PUT_LINE(RPAD('-', 6, '-') || ' ' || RPAD('-', 6, '-') || ' '
        || RPAD('-', 48, '-') || ' ' || RPAD('-', 88, '-'));

    -- Reservations -------------------------------------------------------------
    t('BR-5', 'room booking, free slot', 0, q'[
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, room_id, attendee_count)
        VALUES ('ROOM', #M# + 10 * #H#, #M# + 12 * #H#, 'CONFIRMED', 9101, 9101, 4)]');
    t('BR-5', 'overlapping booking of the same room', -20105, q'[BEGIN
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, room_id, attendee_count)
        VALUES ('ROOM', #M# + 10 * #H#, #M# + 12 * #H#, 'CONFIRMED', 9101, 9101, 4);
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, room_id, attendee_count)
        VALUES ('ROOM', #M# + 11 * #H#, #M# + 13 * #H#, 'CONFIRMED', 9103, 9101, 2); END;]');
    t('BR-5', 'back-to-back bookings 10-12 and 12-14', 0, q'[BEGIN
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, room_id, attendee_count)
        VALUES ('ROOM', #M# + 10 * #H#, #M# + 12 * #H#, 'CONFIRMED', 9101, 9101, 4);
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, room_id, attendee_count)
        VALUES ('ROOM', #M# + 12 * #H#, #M# + 14 * #H#, 'CONFIRMED', 9103, 9101, 2); END;]');
    t('BR-5', 'overlapping booking of the same machine', -20105, q'[BEGIN
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 10 * #H#, #M# + 12 * #H#, 'CONFIRMED', 9101, 9101);
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 11 * #H#, #M# + 12 * #H#, 'CONFIRMED', 9103, 9101); END;]');
    t('BR-5', 'a cancelled booking does not block the slot', 0, q'[BEGIN
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 12 * #H#, 'CONFIRMED', 9101, 9101);
        UPDATE reservation SET status = 'CANCELLED' WHERE reservation_id = 9101;
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 10 * #H#, #M# + 12 * #H#, 'CONFIRMED', 9103, 9101); END;]');
    t('BR-4', 'reservation that starts in the past', -20104, q'[
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #N# - 24 * #H#, #N# - 23 * #H#, 'CONFIRMED', 9101, 9101)]');
    t('BR-3', 'member without an ACTIVE membership', -20103, q'[
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9102, 9101)]');
    t('BR-3', 'reservation after the membership ends', -20103, q'[
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 400, #M# + 400 + #H#, 'CONFIRMED', 9101, 9101)]');
    t('BR-6', 'room that is not bookable', -20106, q'[
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, room_id, attendee_count)
        VALUES ('ROOM', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9102, 1)]');
    t('BR-6', 'machine that is OUT_OF_ORDER', -20106, q'[
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9103)]');
    t('BR-17', 'attendee_count above the room capacity (10)', -20117, q'[
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, room_id, attendee_count)
        VALUES ('ROOM', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101, 11)]');
    t('BR-17', 'room booking without attendee_count', -2290, q'[
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, room_id)
        VALUES ('ROOM', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101)]');
    t('BR-9', 'booking just within the weekly limit', 0, q'[
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 24 * #H#, #M# + (24 + #L#) * #H#, 'CONFIRMED', 9101, 9101)]');
    t('BR-9', 'bookings above the weekly limit', -20109, q'[BEGIN
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 24 * #H#, #M# + (24 + #L#) * #H#, 'CONFIRMED', 9101, 9101);
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, room_id, attendee_count)
        VALUES ('ROOM', #M# + 120 * #H#, #M# + 121 * #H#, 'CONFIRMED', 9101, 9101, 1); END;]');
    t('BR-7', 'hazardous machine without certification', -20107, q'[
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9102)]');
    t('BR-7', 'hazardous machine after certification', 0, q'[BEGIN
        INSERT INTO certification (issue_date, expiry_date, status, member_id, machine_type_id, issued_by)
        VALUES (TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, 'ACTIVE', 9101, 9101, 9104);
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9102); END;]');

    -- Status order -------------------------------------------------------------
    t('BR-24', 'new reservation that is not CONFIRMED', -20124, q'[
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'COMPLETED', 9101, 9101)]');
    t('BR-24', 'cancel a future reservation', 0, q'[BEGIN
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101);
        UPDATE reservation SET status = 'CANCELLED' WHERE reservation_id = 9101; END;]');
    t('BR-24', 'CANCELLED -> CONFIRMED (final status)', -20124, q'[BEGIN
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101);
        UPDATE reservation SET status = 'CANCELLED' WHERE reservation_id = 9101;
        UPDATE reservation SET status = 'CONFIRMED' WHERE reservation_id = 9101; END;]');
    t('BR-24', 'COMPLETED before the end time', -20124, q'[BEGIN
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101);
        UPDATE reservation SET status = 'COMPLETED' WHERE reservation_id = 9101; END;]');
    t('BR-24', 'COMPLETED -> CANCELLED (final status)', -20124, q'[
        UPDATE reservation SET status = 'CANCELLED'
         WHERE reservation_id = (SELECT MIN(reservation_id) FROM reservation
                                  WHERE status = 'COMPLETED')]');
    t('BR-24', 'workshop COMPLETED before its end time', -20124, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9103);
        INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9102, 9105, 'LEAD');
        UPDATE workshop SET status = 'COMPLETED' WHERE workshop_id = 9102; END;]');

    -- Workshops ----------------------------------------------------------------
    t('BR-10', 'workshop in a room that is reserved', -20110, q'[BEGIN
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, room_id, attendee_count)
        VALUES ('ROOM', #M# + 10 * #H#, #M# + 12 * #H#, 'CONFIRMED', 9101, 9101, 4);
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 11 * #H#, #M# + 13 * #H#, 5, 0, 'SCHEDULED', 9101); END;]');
    t('BR-10', 'room booking during a workshop', -20110, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, room_id, attendee_count)
        VALUES ('ROOM', #M# + 11 * #H#, #M# + 13 * #H#, 'CONFIRMED', 9101, 9101, 4); END;]');
    t('BR-10', 'two workshops in one room at the same time', -20110, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9103, 'Test', #M# + 11 * #H#, #M# + 13 * #H#, 5, 0, 'SCHEDULED', 9101); END;]');
    t('BR-18', 'machine booking during a workshop on its type', -20118, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id, machine_type_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101, 9102);
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 11 * #H#, #M# + 12 * #H#, 'CONFIRMED', 9101, 9101); END;]');
    t('BR-18', 'workshop over a booking of a covered machine', -20118, q'[BEGIN
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 11 * #H#, #M# + 12 * #H#, 'CONFIRMED', 9101, 9101);
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id, machine_type_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9103, 9102);
        UPDATE workshop SET room_id = 9101 WHERE workshop_id = 9102; END;]');
    t('BR-11', 'workshop capacity above the room capacity', -20111, q'[
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 11, 0, 'SCHEDULED', 9101)]');
    t('BR-11', 'more registrations than the capacity (1)', -20111, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 1, 0, 'SCHEDULED', 9101);
        INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9102, 9105, 'LEAD');
        INSERT INTO workshop_registration (workshop_id, member_id) VALUES (9102, 9101);
        INSERT INTO workshop_registration (workshop_id, member_id) VALUES (9102, 9103); END;]');
    t('BR-12', 'instructor in two overlapping workshops', -20112, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9103, 'Test', #M# + 11 * #H#, #M# + 13 * #H#, 5, 0, 'SCHEDULED', 9103);
        INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9102, 9105, 'LEAD');
        INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9103, 9105, 'LEAD'); END;]');
    t('BR-12', 'second LEAD in one workshop', -1, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9102, 9104, 'LEAD');
        INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9102, 9105, 'LEAD'); END;]');
    t('BR-22', 'registration for a completed workshop', -20122, q'[
        INSERT INTO workshop_registration (workshop_id, member_id)
        SELECT MIN(workshop_id), 9101 FROM workshop WHERE status = 'COMPLETED']');
    t('BR-22', 'attendance recorded before the start', -20122, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9102, 9105, 'LEAD');
        INSERT INTO workshop_registration (workshop_id, member_id) VALUES (9102, 9101);
        UPDATE workshop_registration SET attendance_status = 'ATTENDED' WHERE workshop_id = 9102; END;]');
    t('BR-3', 'workshop registration without membership', -20103, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9102, 9105, 'LEAD');
        INSERT INTO workshop_registration (workshop_id, member_id) VALUES (9102, 9102); END;]');
    t('BR-22', 'cancelled registration made active again', 0, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9102, 9105, 'LEAD');
        INSERT INTO workshop_registration (workshop_id, member_id) VALUES (9102, 9101);
        UPDATE workshop_registration SET attendance_status = 'CANCELLED' WHERE workshop_id = 9102;
        UPDATE workshop_registration SET attendance_status = 'REGISTERED' WHERE workshop_id = 9102; END;]');
    t('BR-22', 'active again in a cancelled workshop', -20122, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9102, 9105, 'LEAD');
        INSERT INTO workshop_registration (workshop_id, member_id) VALUES (9102, 9101);
        UPDATE workshop SET status = 'CANCELLED' WHERE workshop_id = 9102;
        UPDATE workshop_registration SET attendance_status = 'REGISTERED' WHERE workshop_id = 9102; END;]');
    t('BR-3', 'active again after the membership is cancelled', -20103, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9102, 9105, 'LEAD');
        INSERT INTO workshop_registration (workshop_id, member_id) VALUES (9102, 9101);
        UPDATE membership SET status = 'CANCELLED' WHERE member_id = 9101;
        UPDATE workshop_registration SET attendance_status = 'REGISTERED' WHERE workshop_id = 9102; END;]');
    t('BR-23', 'cancelled workshop cancels its registrations', 0, q'[DECLARE v_left PLS_INTEGER; BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9102, 9105, 'LEAD');
        INSERT INTO workshop_registration (workshop_id, member_id) VALUES (9102, 9101);
        INSERT INTO workshop_registration (workshop_id, member_id) VALUES (9102, 9103);
        UPDATE workshop SET status = 'CANCELLED' WHERE workshop_id = 9102;
        SELECT COUNT(*) INTO v_left FROM workshop_registration
         WHERE workshop_id = 9102 AND attendance_status <> 'CANCELLED';
        IF v_left > 0 THEN RAISE_APPLICATION_ERROR(-20999, v_left || ' registrations left'); END IF; END;]');

    -- Memberships --------------------------------------------------------------
    t('BR-2', 'second overlapping ACTIVE membership', -20102, q'[
        INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id)
        SELECT 9101, TRUNC(SYSDATE) + 30, TRUNC(SYSDATE) + 60, 0, 'ACTIVE', MIN(type_id) FROM membership_type]');
    t('BR-2', 'renewal that starts the day after the end', 0, q'[
        INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id)
        SELECT 9101, TRUNC(SYSDATE) + 366, TRUNC(SYSDATE) + 400, 0, 'ACTIVE', MIN(type_id) FROM membership_type]');
    t('BR-23', 'cancelled membership cancels future bookings', 0, q'[DECLARE v_status VARCHAR2(10); BEGIN
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101);
        UPDATE membership SET status = 'CANCELLED' WHERE member_id = 9101;
        SELECT status INTO v_status FROM reservation WHERE reservation_id = 9101;
        IF v_status <> 'CANCELLED' THEN RAISE_APPLICATION_ERROR(-20999, 'still ' || v_status); END IF; END;]');

    -- Certifications -----------------------------------------------------------
    t('BR-19', 'certification after the completed workshop', 0, q'[
        INSERT INTO certification (issue_date, expiry_date, status, member_id, machine_type_id, issued_by)
        VALUES (TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, 'ACTIVE', 9101, 9101, 9104)]');
    t('BR-8', 'expiry_date is set to issue_date + 12 months', 0, q'[DECLARE v_expiry DATE; BEGIN
        INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by)
        VALUES (9101, TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, 'ACTIVE', 9101, 9101, 9104);
        SELECT expiry_date INTO v_expiry FROM certification WHERE cert_id = 9101;
        IF v_expiry <> ADD_MONTHS(TRUNC(SYSDATE), 12) THEN
            RAISE_APPLICATION_ERROR(-20999, 'expiry_date ' || TO_CHAR(v_expiry, 'YYYY-MM-DD')); END IF; END;]');
    t('BR-8', 'second overlapping ACTIVE certification', -20108, q'[BEGIN
        INSERT INTO certification (issue_date, expiry_date, status, member_id, machine_type_id, issued_by)
        VALUES (TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, 'ACTIVE', 9101, 9101, 9104);
        INSERT INTO certification (issue_date, expiry_date, status, member_id, machine_type_id, issued_by)
        VALUES (TRUNC(SYSDATE) + 30, TRUNC(SYSDATE) + 31, 'ACTIVE', 9101, 9101, 9104); END;]');
    t('BR-19', 'issued by an instructor who did not teach it', -20119, q'[
        INSERT INTO certification (issue_date, expiry_date, status, member_id, machine_type_id, issued_by)
        VALUES (TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, 'ACTIVE', 9101, 9101, 9105)]');
    t('BR-19', 'member who did not attend a workshop', -20119, q'[BEGIN
        INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id)
        SELECT 9102, TRUNC(SYSDATE), TRUNC(SYSDATE) + 30, 0, 'ACTIVE', MIN(type_id) FROM membership_type;
        INSERT INTO certification (issue_date, expiry_date, status, member_id, machine_type_id, issued_by)
        VALUES (TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, 'ACTIVE', 9102, 9101, 9104); END;]');
    t('BR-21', 'member under 18 (attended the workshop)', -20121, q'[
        INSERT INTO certification (issue_date, expiry_date, status, member_id, machine_type_id, issued_by)
        VALUES (TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, 'ACTIVE', 9103, 9101, 9104)]');
    t('BR-20', 'instructor certifies themselves', -2290, q'[
        INSERT INTO certification (issue_date, expiry_date, status, member_id, machine_type_id, issued_by)
        VALUES (TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, 'ACTIVE', 9104, 9101, 9104)]');

    -- Constraints --------------------------------------------------------------
    t('BR-1', 'second person with the same e-mail', -1, q'[
        INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES
        (9107, 'Same', 'Email', 'test.member@test.example.com', DATE '1991-01-01')]');
    t('BR-15', 'delete a machine that has a reservation', -2292, q'[BEGIN
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101);
        DELETE FROM machine WHERE machine_id = 9101; END;]');
    t('BR-15', 'delete a workshop that has registrations', -2292, q'[
        DELETE FROM workshop WHERE workshop_id = 9101]');

    -- Cascades -----------------------------------------------------------------
    t('BR-16', 'machine to maintenance cancels its bookings', 0, q'[DECLARE v_status VARCHAR2(10); BEGIN
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101);
        UPDATE machine SET status = 'IN_MAINTENANCE' WHERE machine_id = 9101;
        SELECT status INTO v_status FROM reservation WHERE reservation_id = 9101;
        IF v_status <> 'CANCELLED' THEN RAISE_APPLICATION_ERROR(-20999, 'still ' || v_status); END IF; END;]');
    t('BR-16', 'room closed cancels its bookings', 0, q'[DECLARE v_status VARCHAR2(10); BEGIN
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, room_id, attendee_count)
        VALUES (9101, 'ROOM', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101, 2);
        UPDATE room SET status = 'CLOSED' WHERE room_id = 9101;
        SELECT status INTO v_status FROM reservation WHERE reservation_id = 9101;
        IF v_status <> 'CANCELLED' THEN RAISE_APPLICATION_ERROR(-20999, 'still ' || v_status); END IF; END;]');
    t('BR-16', 'revoked certification cancels bookings', 0, q'[DECLARE v_status VARCHAR2(10); BEGIN
        INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by)
        VALUES (9101, TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, 'ACTIVE', 9101, 9101, 9104);
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9102);
        UPDATE certification SET status = 'REVOKED' WHERE cert_id = 9101;
        SELECT status INTO v_status FROM reservation WHERE reservation_id = 9101;
        IF v_status <> 'CANCELLED' THEN RAISE_APPLICATION_ERROR(-20999, 'still ' || v_status); END IF; END;]');
    t('BR-14', 'HIGH incident sets the machine OUT_OF_ORDER', 0, q'[DECLARE v_machine VARCHAR2(20); v_res VARCHAR2(10); BEGIN
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101);
        INSERT INTO incident (incident_id, occurred_at, description, severity, status, reported_by)
        VALUES (9101, #N#, 'Test fire', 'HIGH', 'OPEN', 9106);
        INSERT INTO incident_machine (incident_id, machine_id) VALUES (9101, 9101);
        SELECT status INTO v_machine FROM machine WHERE machine_id = 9101;
        SELECT status INTO v_res FROM reservation WHERE reservation_id = 9101;
        IF v_machine <> 'OUT_OF_ORDER' OR v_res <> 'CANCELLED' THEN
            RAISE_APPLICATION_ERROR(-20999, 'machine ' || v_machine || ', booking ' || v_res); END IF; END;]');
    t('BR-14', 'severity raised to CRITICAL later', 0, q'[DECLARE v_machine VARCHAR2(20); BEGIN
        INSERT INTO incident (incident_id, occurred_at, description, severity, status, reported_by)
        VALUES (9101, #N#, 'Test smoke', 'LOW', 'OPEN', 9106);
        INSERT INTO incident_machine (incident_id, machine_id) VALUES (9101, 9101);
        UPDATE incident SET severity = 'CRITICAL' WHERE incident_id = 9101;
        SELECT status INTO v_machine FROM machine WHERE machine_id = 9101;
        IF v_machine <> 'OUT_OF_ORDER' THEN RAISE_APPLICATION_ERROR(-20999, 'machine ' || v_machine); END IF; END;]');

    -- Changes of existing rows -------------------------------------------------
    t('BR-9', 'bookings of 1 h 40 min up to the exact limit', 0, q'[BEGIN
        FOR k IN 0 .. #L# * 60 / 100 - 1 LOOP
            INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
            VALUES ('MACHINE', #M# + k * 2 * #H#, #M# + k * 2 * #H# + INTERVAL '100' MINUTE, 'CONFIRMED', 9101, 9101);
        END LOOP; END;]');
    t('BR-4', 'booking moved into the past', -20104, q'[BEGIN
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101);
        UPDATE reservation SET start_time = #N# - 3 * #H#, end_time = #N# - 2 * #H# WHERE reservation_id = 9101; END;]');
    t('BR-4', 'past booking from another session time zone', -20104, q'[BEGIN
        EXECUTE IMMEDIATE 'ALTER SESSION SET TIME_ZONE = ''-10:00''';
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES ('MACHINE', #N# - 1 * #H#, #N# + 1 * #H#, 'CONFIRMED', 9101, 9101); END;]');
    t('A1', 'default times from another session time zone', 0, q'[DECLARE v_created TIMESTAMP; v_day DATE; BEGIN
        EXECUTE IMMEDIATE 'ALTER SESSION SET TIME_ZONE = ''-12:00''';
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101);
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        INSERT INTO workshop_registration (workshop_id, member_id) VALUES (9102, 9101);
        SELECT created_at INTO v_created FROM reservation WHERE reservation_id = 9101;
        SELECT registration_date INTO v_day FROM workshop_registration WHERE workshop_id = 9102;
        IF v_created NOT BETWEEN #N# - INTERVAL '1' MINUTE AND #N# OR v_day <> TRUNC(#N#) THEN
            RAISE_APPLICATION_ERROR(-20999, 'created ' || v_created || ', registered ' || v_day); END IF; END;]');
    t('BR-24', 'booking moved and COMPLETED in one UPDATE', -20124, q'[BEGIN
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101);
        UPDATE reservation SET status = 'COMPLETED', start_time = #N# - 3 * #H#, end_time = #N# - 2 * #H#
         WHERE reservation_id = 9101; END;]');
    t('BR-24', 'new time slot for a COMPLETED booking', -20124, q'[
        UPDATE reservation SET start_time = #M# + 10 * #H#, end_time = #M# + 11 * #H#
         WHERE reservation_id = (SELECT MIN(reservation_id) FROM reservation
                                  WHERE status = 'COMPLETED')]');
    t('BR-24', 'workshop moved and COMPLETED in one UPDATE', -20124, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        UPDATE workshop SET status = 'COMPLETED', start_time = #N# - 3 * #H#, end_time = #N# - 2 * #H#
         WHERE workshop_id = 9102; END;]');
    t('BR-11', 'room capacity below a planned workshop', -20111, q'[BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        UPDATE room SET capacity = 4 WHERE room_id = 9101; END;]');
    t('BR-17', 'room capacity below a planned reservation', -20117, q'[BEGIN
        INSERT INTO reservation (reservation_type, start_time, end_time, status, member_id, room_id, attendee_count)
        VALUES ('ROOM', #M# + 10 * #H#, #M# + 12 * #H#, 'CONFIRMED', 9101, 9101, 4);
        UPDATE room SET capacity = 3 WHERE room_id = 9101; END;]');
    t('BR-18', 'booked machine moved to a workshop on its type', -20118, q'[BEGIN
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101);
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id, machine_type_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9103, 9102);
        UPDATE machine SET room_id = 9103 WHERE machine_id = 9101; END;]');
    t('BR-7', 'booked machine changed to a hazardous type', -20107, q'[BEGIN
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9101);
        UPDATE machine SET machine_type_id = 9101 WHERE machine_id = 9101; END;]');
    t('BR-3', 'moved workshop cancels uncovered registrations', 0, q'[DECLARE v_status VARCHAR2(10); BEGIN
        INSERT INTO workshop (workshop_id, title, start_time, end_time, capacity, fee, status, room_id)
        VALUES (9102, 'Test', #M# + 10 * #H#, #M# + 12 * #H#, 5, 0, 'SCHEDULED', 9101);
        INSERT INTO workshop_registration (workshop_id, member_id) VALUES (9102, 9101);
        UPDATE workshop SET start_time = #M# + 400, end_time = #M# + 400 + #H# WHERE workshop_id = 9102;
        SELECT attendance_status INTO v_status FROM workshop_registration WHERE workshop_id = 9102;
        IF v_status <> 'CANCELLED' THEN RAISE_APPLICATION_ERROR(-20999, 'still ' || v_status); END IF; END;]');
    t('BR-16', 'revocation, type needs no certification', 0, q'[DECLARE v_status VARCHAR2(10); BEGIN
        INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by)
        VALUES (9101, TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, 'ACTIVE', 9101, 9101, 9104);
        UPDATE machine_type SET requires_certification = FALSE WHERE machine_type_id = 9101;
        INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, member_id, machine_id)
        VALUES (9101, 'MACHINE', #M# + 10 * #H#, #M# + 11 * #H#, 'CONFIRMED', 9101, 9102);
        UPDATE certification SET status = 'REVOKED' WHERE cert_id = 9101;
        SELECT status INTO v_status FROM reservation WHERE reservation_id = 9101;
        IF v_status <> 'CONFIRMED' THEN RAISE_APPLICATION_ERROR(-20999, 'now ' || v_status); END IF; END;]');
    t('BR-14', 'RESOLVED incident leaves the machine AVAILABLE', 0, q'[DECLARE v_machine VARCHAR2(20); BEGIN
        INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by)
        VALUES (9101, #N# - 48 * #H#, 'Test, repaired', 'HIGH', 'RESOLVED', 'Fixed', #N# - 24 * #H#, 9106);
        INSERT INTO incident_machine (incident_id, machine_id) VALUES (9101, 9101);
        SELECT status INTO v_machine FROM machine WHERE machine_id = 9101;
        IF v_machine <> 'AVAILABLE' THEN RAISE_APPLICATION_ERROR(-20999, 'machine ' || v_machine); END IF; END;]');
    t('BR-14', 'reopened HIGH incident', 0, q'[DECLARE v_machine VARCHAR2(20); BEGIN
        INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by)
        VALUES (9101, #N# - 48 * #H#, 'Test, repaired', 'HIGH', 'RESOLVED', 'Fixed', #N# - 24 * #H#, 9106);
        INSERT INTO incident_machine (incident_id, machine_id) VALUES (9101, 9101);
        UPDATE incident SET status = 'OPEN', resolved_at = NULL WHERE incident_id = 9101;
        SELECT status INTO v_machine FROM machine WHERE machine_id = 9101;
        IF v_machine <> 'OUT_OF_ORDER' THEN RAISE_APPLICATION_ERROR(-20999, 'machine ' || v_machine); END IF; END;]');

    DBMS_OUTPUT.PUT_LINE(CHR(10) || g_pass || ' passed, ' || g_fail || ' failed');
    :g_failed := g_fail;
END;
/

ROLLBACK;

PROMPT
PROMPT == Rows left behind by the tests (expected: 0)
SELECT (SELECT COUNT(*) FROM person WHERE person_id BETWEEN 9100 AND 9199)
     + (SELECT COUNT(*) FROM room WHERE room_id BETWEEN 9100 AND 9199)
     + (SELECT COUNT(*) FROM workshop WHERE workshop_id BETWEEN 9100 AND 9199) AS test_rows
  FROM dual;

-- Tell the caller (scripts/rebuild_db.sh) when a test failed.
BEGIN
    IF :g_failed > 0 THEN
        RAISE_APPLICATION_ERROR(-20000, :g_failed || ' trigger test(s) failed');
    END IF;
END;
/
