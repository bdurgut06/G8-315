-- =============================================================================
-- CENG315 G8 - Makerspace Management System
-- Business-rule triggers (design report, Section 6.2: every rule whose
-- "How it is enforced" column names a trigger).
--
-- Run as the application user (G8) AFTER db/populate.sql: the sample data
-- contains past rows (completed reservations, attended workshops) that BR-4,
-- BR-22 and BR-24 would reject if they were inserted today. db/rebuild.sql
-- runs this file in the right place.
--
-- Error numbers: a rule BR-n is reported as ORA-201nn (BR-5 -> ORA-20105), so
-- an error message names the rule it breaks. ORA-20001..20003 are the counter
-- guards of create_tables.sql.
--
-- Rules that compare a row with other rows of the SAME table (overlaps,
-- weekly hours, capacity) cannot be checked in a row-level trigger, because
-- Oracle does not let a row trigger read its own table while it changes
-- (ORA-04091). They are COMPOUND triggers: each row is remembered in the
-- "AFTER EACH ROW" part and checked in the "AFTER STATEMENT" part, when the
-- table may be read. Changes that cascade to other tables (BR-16, BR-23) are
-- made there as well. BR-14 only changes MACHINE, a different table, so plain
-- row triggers are enough for it.
--
-- "Now" is g8_rules.local_now, the time at the makerspace (A1). LOCALTIMESTAMP
-- is not used, because it depends on the time zone of the client session. The
-- TIMESTAMP columns store local makerspace time. Date periods are compared as
-- calendar days, both days included (A9).
--
-- Sessions that work at the same time: a session does not see the uncommitted
-- rows of another one, so two overlapping bookings could both pass a check that
-- only counts rows. Every check therefore first locks the parent rows it
-- depends on (member, room, machine, workshop, instructor; in this order where
-- possible). A second session waits for the first COMMIT or ROLLBACK and then
-- sees its rows.
--
-- Not done by triggers, as stated in the report: BR-1, BR-20 (constraints),
-- BR-13 (create_tables.sql, deferred CHECK), BR-14 "only a technician sets the
-- machine back to AVAILABLE", BR-15 and BR-22 "only the instructor of the
-- workshop records attendance" (privileges and views of the application users).
-- =============================================================================

SET DEFINE OFF

-- -----------------------------------------------------------------------------
-- Helpers
-- -----------------------------------------------------------------------------

CREATE OR REPLACE PACKAGE g8_rules AS
    -- Raises ORA-201nn with the message "BR-n: ...".
    PROCEDURE fail(p_rule IN PLS_INTEGER, p_message IN VARCHAR2);

    -- Current local time at the makerspace, whatever the session time zone is.
    FUNCTION local_now RETURN TIMESTAMP;

    -- Length of a time slot in seconds. Hours are not used, because a value
    -- such as 1 h 40 min = 1.666...67 h is rounded and a sum can end up above
    -- a limit that it reaches exactly.
    FUNCTION seconds_between(p_start IN TIMESTAMP, p_end IN TIMESTAMP) RETURN NUMBER;

    -- Lock a parent row until the end of the transaction (no error if it does
    -- not exist: the foreign key reports that).
    PROCEDURE lock_member(p_member_id IN INTEGER);
    PROCEDURE lock_room(p_room_id IN INTEGER);
    PROCEDURE lock_workshop(p_workshop_id IN INTEGER);
    PROCEDURE lock_instructor(p_instructor_id IN INTEGER);

    -- TRUE if the member holds an ACTIVE membership whose period contains
    -- both days (BR-3).
    FUNCTION has_membership(p_member_id IN INTEGER, p_first_day IN DATE,
                            p_last_day IN DATE) RETURN BOOLEAN;

    -- TRUE if the member may book the machine type for these days: the type
    -- needs no certification, or the member holds an ACTIVE certification for
    -- it whose period contains both days (BR-7).
    FUNCTION is_certified(p_member_id IN INTEGER, p_machine_type_id IN INTEGER,
                          p_first_day IN DATE, p_last_day IN DATE) RETURN BOOLEAN;
END g8_rules;
/

CREATE OR REPLACE PACKAGE BODY g8_rules AS
    PROCEDURE fail(p_rule IN PLS_INTEGER, p_message IN VARCHAR2) IS
    BEGIN
        RAISE_APPLICATION_ERROR(-20100 - p_rule, 'BR-' || p_rule || ': ' || p_message);
    END fail;

    FUNCTION local_now RETURN TIMESTAMP IS
    BEGIN
        RETURN CAST(SYSTIMESTAMP AT TIME ZONE 'Europe/Istanbul' AS TIMESTAMP);
    END local_now;

    FUNCTION seconds_between(p_start IN TIMESTAMP, p_end IN TIMESTAMP) RETURN NUMBER IS
        v_length INTERVAL DAY(9) TO SECOND := p_end - p_start;
    BEGIN
        RETURN EXTRACT(DAY FROM v_length) * 86400 + EXTRACT(HOUR FROM v_length) * 3600
             + EXTRACT(MINUTE FROM v_length) * 60 + EXTRACT(SECOND FROM v_length);
    END seconds_between;

    PROCEDURE lock_member(p_member_id IN INTEGER) IS
        v_id INTEGER;
    BEGIN
        SELECT person_id INTO v_id FROM member WHERE person_id = p_member_id FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN NULL;
    END lock_member;

    PROCEDURE lock_room(p_room_id IN INTEGER) IS
        v_id INTEGER;
    BEGIN
        SELECT room_id INTO v_id FROM room WHERE room_id = p_room_id FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN NULL;
    END lock_room;

    PROCEDURE lock_workshop(p_workshop_id IN INTEGER) IS
        v_id INTEGER;
    BEGIN
        SELECT workshop_id INTO v_id FROM workshop WHERE workshop_id = p_workshop_id FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN NULL;
    END lock_workshop;

    PROCEDURE lock_instructor(p_instructor_id IN INTEGER) IS
        v_id INTEGER;
    BEGIN
        SELECT person_id INTO v_id FROM instructor WHERE person_id = p_instructor_id FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN NULL;
    END lock_instructor;

    FUNCTION has_membership(p_member_id IN INTEGER, p_first_day IN DATE,
                            p_last_day IN DATE) RETURN BOOLEAN IS
        v_count PLS_INTEGER;
    BEGIN
        SELECT COUNT(*) INTO v_count
          FROM membership
         WHERE member_id = p_member_id
           AND status = 'ACTIVE'
           AND p_first_day BETWEEN start_date AND end_date
           AND p_last_day BETWEEN start_date AND end_date;
        RETURN v_count > 0;
    END has_membership;

    FUNCTION is_certified(p_member_id IN INTEGER, p_machine_type_id IN INTEGER,
                          p_first_day IN DATE, p_last_day IN DATE) RETURN BOOLEAN IS
        v_required BOOLEAN;
        v_count    PLS_INTEGER;
    BEGIN
        SELECT requires_certification INTO v_required
          FROM machine_type
         WHERE machine_type_id = p_machine_type_id;
        IF NOT v_required THEN
            RETURN TRUE;
        END IF;
        SELECT COUNT(*) INTO v_count
          FROM certification
         WHERE member_id = p_member_id
           AND machine_type_id = p_machine_type_id
           AND status = 'ACTIVE'
           AND p_first_day BETWEEN issue_date AND expiry_date
           AND p_last_day BETWEEN issue_date AND expiry_date;
        RETURN v_count > 0;
    END is_certified;
END g8_rules;
/

-- -----------------------------------------------------------------------------
-- MEMBERSHIP: BR-2 (no overlapping memberships), BR-23 (cancelling a membership)
-- -----------------------------------------------------------------------------

CREATE OR REPLACE TRIGGER trg_membership_rules
FOR INSERT OR UPDATE ON membership
COMPOUND TRIGGER
    TYPE t_ids IS TABLE OF INTEGER INDEX BY PLS_INTEGER;
    g_check     t_ids;    -- members whose memberships must not overlap
    g_cancelled t_ids;    -- members with a membership that was just cancelled

    AFTER EACH ROW IS
    BEGIN
        g8_rules.lock_member(:NEW.member_id);
        IF :NEW.status = 'ACTIVE' THEN
            g_check(g_check.COUNT + 1) := :NEW.member_id;
        END IF;
        IF UPDATING AND :OLD.status = 'ACTIVE' AND :NEW.status = 'CANCELLED' THEN
            g_cancelled(g_cancelled.COUNT + 1) := :NEW.member_id;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_count PLS_INTEGER;
    BEGIN
        -- BR-2: two ACTIVE memberships of a member may not share a day
        FOR i IN 1 .. g_check.COUNT LOOP
            SELECT COUNT(*) INTO v_count
              FROM membership a
              JOIN membership b
                ON b.member_id = a.member_id
               AND b.start_date > a.start_date
               AND b.start_date <= a.end_date
             WHERE a.member_id = g_check(i)
               AND a.status = 'ACTIVE'
               AND b.status = 'ACTIVE';
            IF v_count > 0 THEN
                g8_rules.fail(2, 'member ' || g_check(i)
                    || ' would hold two overlapping ACTIVE memberships');
            END IF;
        END LOOP;

        -- BR-23: future bookings and registrations that no other ACTIVE
        -- membership covers are cancelled
        FOR i IN 1 .. g_cancelled.COUNT LOOP
            UPDATE reservation r
               SET r.status = 'CANCELLED'
             WHERE r.member_id = g_cancelled(i)
               AND r.status = 'CONFIRMED'
               AND r.start_time > g8_rules.local_now
               AND NOT EXISTS (
                   SELECT 1 FROM membership m
                    WHERE m.member_id = r.member_id
                      AND m.status = 'ACTIVE'
                      AND TRUNC(r.start_time) BETWEEN m.start_date AND m.end_date
                      AND TRUNC(r.end_time) BETWEEN m.start_date AND m.end_date);

            UPDATE workshop_registration wr
               SET wr.attendance_status = 'CANCELLED'
             WHERE wr.member_id = g_cancelled(i)
               AND wr.attendance_status = 'REGISTERED'
               AND EXISTS (
                   SELECT 1 FROM workshop w
                    WHERE w.workshop_id = wr.workshop_id
                      AND w.start_time > g8_rules.local_now
                      AND NOT EXISTS (
                          SELECT 1 FROM membership m
                           WHERE m.member_id = wr.member_id
                             AND m.status = 'ACTIVE'
                             AND TRUNC(w.start_time) BETWEEN m.start_date AND m.end_date));
        END LOOP;
    END AFTER STATEMENT;
END trg_membership_rules;
/

-- -----------------------------------------------------------------------------
-- RESERVATION: BR-3, BR-4, BR-5, BR-6, BR-7, BR-9, BR-10, BR-17, BR-18, BR-24
-- -----------------------------------------------------------------------------

CREATE OR REPLACE TRIGGER trg_reservation_rules
FOR INSERT OR UPDATE ON reservation
COMPOUND TRIGGER
    TYPE t_ids IS TABLE OF INTEGER INDEX BY PLS_INTEGER;
    g_check t_ids;       -- bookings to check against other bookings
    v_booking_changed BOOLEAN;

    BEFORE EACH ROW IS
        v_now       TIMESTAMP := g8_rules.local_now;
        v_first_day DATE := TRUNC(:NEW.start_time);
        v_last_day  DATE := TRUNC(:NEW.end_time);
        v_count     PLS_INTEGER;
        v_bookable  BOOLEAN;
        v_status    VARCHAR2(20);
        v_capacity  INTEGER;
        v_room_id   INTEGER;
        v_type_id   INTEGER;
        v_changed   BOOLEAN;
    BEGIN
        -- BR-24: fixed order of statuses
        IF INSERTING AND :NEW.status <> 'CONFIRMED' THEN
            g8_rules.fail(24, 'a new reservation must be CONFIRMED');
        END IF;
        IF UPDATING AND :NEW.status <> :OLD.status THEN
            IF :OLD.status IN ('CANCELLED', 'COMPLETED', 'NO_SHOW') THEN
                g8_rules.fail(24, 'status ' || :OLD.status || ' is final');
            ELSIF :NEW.status = 'CANCELLED' AND v_now >= :OLD.start_time THEN
                g8_rules.fail(24, 'a reservation can be cancelled only before it starts');
            ELSIF :NEW.status = 'NO_SHOW' AND v_now < :NEW.start_time THEN
                g8_rules.fail(24, 'NO_SHOW can be recorded only after the start time');
            ELSIF :NEW.status = 'COMPLETED' AND v_now < :NEW.end_time THEN
                g8_rules.fail(24, 'COMPLETED can be recorded only after the end time');
            END IF;
        END IF;

        -- BR-24: what was booked can change only while the reservation is and
        -- stays CONFIRMED. Otherwise a final reservation could be moved, or one
        -- UPDATE could move a booking into the past and mark it COMPLETED.
        v_changed := UPDATING AND (:NEW.start_time <> :OLD.start_time
            OR :NEW.end_time <> :OLD.end_time
            OR :NEW.member_id <> :OLD.member_id
            OR :NEW.reservation_type <> :OLD.reservation_type
            OR NVL(:NEW.room_id, -1) <> NVL(:OLD.room_id, -1)
            OR NVL(:NEW.machine_id, -1) <> NVL(:OLD.machine_id, -1)
            OR NVL(:NEW.attendee_count, -1) <> NVL(:OLD.attendee_count, -1));
        IF v_changed AND (:OLD.status <> 'CONFIRMED' OR :NEW.status <> 'CONFIRMED') THEN
            g8_rules.fail(24, 'the booking can be changed only while it is CONFIRMED');
        END IF;

        -- BR-4: not in the past, checked when the booking is created or moved
        IF (INSERTING OR :NEW.start_time <> :OLD.start_time) AND :NEW.start_time < v_now THEN
            g8_rules.fail(4, 'a reservation cannot start in the past');
        END IF;

        -- The booking checks run when a booking is made or changed.
        v_booking_changed := INSERTING OR v_changed;
        IF v_booking_changed THEN
            g8_rules.lock_member(:NEW.member_id);

            -- BR-3: an ACTIVE membership covers the first and the last day
            IF NOT g8_rules.has_membership(:NEW.member_id, v_first_day, v_last_day) THEN
                g8_rules.fail(3, 'member ' || :NEW.member_id
                    || ' has no ACTIVE membership for the whole booking');
            END IF;

            IF :NEW.reservation_type = 'ROOM' THEN
                SELECT is_bookable, status, capacity
                  INTO v_bookable, v_status, v_capacity
                  FROM room WHERE room_id = :NEW.room_id
                   FOR UPDATE;
                -- BR-6
                IF NOT v_bookable OR v_status <> 'AVAILABLE' THEN
                    g8_rules.fail(6, 'room ' || :NEW.room_id || ' cannot be booked (status '
                        || v_status || ', bookable ' || CASE WHEN v_bookable THEN 'TRUE' ELSE 'FALSE' END || ')');
                END IF;
                -- BR-17: at most the capacity of the room
                IF :NEW.attendee_count > v_capacity THEN
                    g8_rules.fail(17, 'attendee_count ' || :NEW.attendee_count
                        || ' exceeds the room capacity ' || v_capacity);
                END IF;
                -- BR-10: no workshop in the room at the same time
                SELECT COUNT(*) INTO v_count
                  FROM workshop
                 WHERE room_id = :NEW.room_id
                   AND status <> 'CANCELLED'
                   AND start_time < :NEW.end_time
                   AND end_time > :NEW.start_time;
                IF v_count > 0 THEN
                    g8_rules.fail(10, 'room ' || :NEW.room_id || ' hosts a workshop at that time');
                END IF;
            ELSE
                -- lock the room (BR-18) before the machine, then read the machine
                SELECT room_id INTO v_room_id
                  FROM machine WHERE machine_id = :NEW.machine_id;
                g8_rules.lock_room(v_room_id);
                SELECT status, room_id, machine_type_id
                  INTO v_status, v_room_id, v_type_id
                  FROM machine WHERE machine_id = :NEW.machine_id
                   FOR UPDATE;
                g8_rules.lock_room(v_room_id);   -- if it was moved meanwhile
                -- BR-6
                IF v_status <> 'AVAILABLE' THEN
                    g8_rules.fail(6, 'machine ' || :NEW.machine_id || ' is ' || v_status);
                END IF;
                -- BR-7: valid certification for the whole reservation
                IF NOT g8_rules.is_certified(:NEW.member_id, v_type_id, v_first_day, v_last_day) THEN
                    g8_rules.fail(7, 'member ' || :NEW.member_id
                        || ' has no valid certification for machine type ' || v_type_id);
                END IF;
                -- BR-18: no workshop on this machine type in the machine's room
                SELECT COUNT(*) INTO v_count
                  FROM workshop
                 WHERE room_id = v_room_id
                   AND machine_type_id = v_type_id
                   AND status <> 'CANCELLED'
                   AND start_time < :NEW.end_time
                   AND end_time > :NEW.start_time;
                IF v_count > 0 THEN
                    g8_rules.fail(18, 'a workshop on this machine type is held in room '
                        || v_room_id || ' at that time');
                END IF;
            END IF;
        END IF;
    END BEFORE EACH ROW;

    AFTER EACH ROW IS
    BEGIN
        IF v_booking_changed THEN
            g_check(g_check.COUNT + 1) := :NEW.reservation_id;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_res     reservation%ROWTYPE;
        v_count   PLS_INTEGER;
        v_limit   INTEGER;
        v_seconds NUMBER;
        v_week    DATE;
    BEGIN
        FOR i IN 1 .. g_check.COUNT LOOP
            SELECT * INTO v_res FROM reservation WHERE reservation_id = g_check(i);

            -- BR-5: no other non-cancelled booking of the same room / machine
            -- overlaps the slot [start, end)
            SELECT COUNT(*) INTO v_count
              FROM reservation o
             WHERE o.reservation_id <> v_res.reservation_id
               AND o.status <> 'CANCELLED'
               AND (o.room_id = v_res.room_id OR o.machine_id = v_res.machine_id)
               AND o.start_time < v_res.end_time
               AND o.end_time > v_res.start_time;
            IF v_count > 0 THEN
                g8_rules.fail(5, CASE v_res.reservation_type
                    WHEN 'ROOM' THEN 'room ' || v_res.room_id
                    ELSE 'machine ' || v_res.machine_id END
                    || ' is already booked at that time');
            END IF;

            -- BR-9: weekly hours of the membership type active at the start;
            -- each booking counts toward the week (Monday-Sunday) it starts in
            SELECT MAX(mt.max_weekly_hours) INTO v_limit
              FROM membership m
              JOIN membership_type mt ON mt.type_id = m.type_id
             WHERE m.member_id = v_res.member_id
               AND m.status = 'ACTIVE'
               AND TRUNC(v_res.start_time) BETWEEN m.start_date AND m.end_date;
            v_week := TRUNC(v_res.start_time, 'IW');
            SELECT NVL(SUM(g8_rules.seconds_between(start_time, end_time)), 0) INTO v_seconds
              FROM reservation
             WHERE member_id = v_res.member_id
               AND status <> 'CANCELLED'
               AND start_time >= v_week
               AND start_time < v_week + 7;
            IF v_seconds > v_limit * 3600 THEN
                g8_rules.fail(9, 'member ' || v_res.member_id || ' would have '
                    || ROUND(v_seconds / 3600, 2) || ' reserved hours in the week of '
                    || TO_CHAR(v_week, 'YYYY-MM-DD') || ' (limit ' || v_limit || ')');
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_reservation_rules;
/

-- -----------------------------------------------------------------------------
-- WORKSHOP: BR-10, BR-11, BR-12, BR-18, BR-23, BR-24
-- -----------------------------------------------------------------------------

CREATE OR REPLACE TRIGGER trg_workshop_rules
FOR INSERT OR UPDATE ON workshop
COMPOUND TRIGGER
    TYPE t_ids IS TABLE OF INTEGER INDEX BY PLS_INTEGER;
    g_check     t_ids;    -- workshops to check against other workshops
    g_cancelled t_ids;    -- workshops that were just cancelled
    g_moved     t_ids;    -- workshops with a new start time
    v_slot_changed BOOLEAN;

    BEFORE EACH ROW IS
        v_now      TIMESTAMP := g8_rules.local_now;
        v_capacity INTEGER;
        v_count    PLS_INTEGER;
        v_changed  BOOLEAN;
    BEGIN
        -- BR-24: COMPLETED only after the end; CANCELLED and COMPLETED are final
        IF UPDATING AND :NEW.status <> :OLD.status
           AND :OLD.status IN ('CANCELLED', 'COMPLETED') THEN
            g8_rules.fail(24, 'workshop status ' || :OLD.status || ' is final');
        END IF;
        IF :NEW.status = 'COMPLETED' AND (INSERTING OR :OLD.status <> 'COMPLETED')
           AND v_now < :NEW.end_time THEN
            g8_rules.fail(24, 'a workshop can be COMPLETED only after its end time');
        END IF;

        -- BR-24: the slot can change only while the workshop is and stays
        -- SCHEDULED (as for reservations)
        v_changed := UPDATING AND (:NEW.start_time <> :OLD.start_time
            OR :NEW.end_time <> :OLD.end_time
            OR :NEW.room_id <> :OLD.room_id
            OR NVL(:NEW.machine_type_id, -1) <> NVL(:OLD.machine_type_id, -1)
            OR :NEW.capacity <> :OLD.capacity);
        IF v_changed AND (:OLD.status <> 'SCHEDULED' OR :NEW.status <> 'SCHEDULED') THEN
            g8_rules.fail(24, 'the workshop can be changed only while it is SCHEDULED');
        END IF;

        v_slot_changed := v_changed OR (INSERTING AND :NEW.status <> 'CANCELLED');
        IF v_slot_changed THEN

            -- BR-11: capacity <= room capacity (the registrations are counted
            -- in the AFTER STATEMENT part)
            SELECT capacity INTO v_capacity FROM room WHERE room_id = :NEW.room_id
               FOR UPDATE;
            IF :NEW.capacity > v_capacity THEN
                g8_rules.fail(11, 'workshop capacity ' || :NEW.capacity
                    || ' exceeds the room capacity ' || v_capacity);
            END IF;

            -- BR-10: no room reservation in the room at the same time
            SELECT COUNT(*) INTO v_count
              FROM reservation
             WHERE room_id = :NEW.room_id
               AND status <> 'CANCELLED'
               AND start_time < :NEW.end_time
               AND end_time > :NEW.start_time;
            IF v_count > 0 THEN
                g8_rules.fail(10, 'room ' || :NEW.room_id || ' is reserved at that time');
            END IF;

            -- BR-18: no booking of a machine of the covered type in the room
            IF :NEW.machine_type_id IS NOT NULL THEN
                SELECT COUNT(*) INTO v_count
                  FROM reservation r
                  JOIN machine m ON m.machine_id = r.machine_id
                 WHERE m.room_id = :NEW.room_id
                   AND m.machine_type_id = :NEW.machine_type_id
                   AND r.status <> 'CANCELLED'
                   AND r.start_time < :NEW.end_time
                   AND r.end_time > :NEW.start_time;
                IF v_count > 0 THEN
                    g8_rules.fail(18, 'machines of this type in room ' || :NEW.room_id
                        || ' are reserved at that time');
                END IF;
            END IF;
        END IF;
    END BEFORE EACH ROW;

    AFTER EACH ROW IS
    BEGIN
        IF v_slot_changed THEN
            g_check(g_check.COUNT + 1) := :NEW.workshop_id;
        END IF;
        IF UPDATING AND :NEW.status = 'CANCELLED' AND :OLD.status <> 'CANCELLED' THEN
            g_cancelled(g_cancelled.COUNT + 1) := :NEW.workshop_id;
        END IF;
        IF UPDATING AND :NEW.start_time <> :OLD.start_time THEN
            g_moved(g_moved.COUNT + 1) := :NEW.workshop_id;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_count    PLS_INTEGER;
        v_capacity INTEGER;
    BEGIN
        FOR i IN 1 .. g_check.COUNT LOOP
            -- BR-11: the capacity is not below the number of registrations
            SELECT capacity INTO v_capacity FROM workshop WHERE workshop_id = g_check(i);
            SELECT COUNT(*) INTO v_count
              FROM workshop_registration
             WHERE workshop_id = g_check(i)
               AND attendance_status <> 'CANCELLED';
            IF v_count > v_capacity THEN
                g8_rules.fail(11, 'the workshop already has ' || v_count || ' registrations');
            END IF;

            -- BR-10: no other workshop in the same room at the same time
            SELECT COUNT(*) INTO v_count
              FROM workshop a
              JOIN workshop b
                ON b.room_id = a.room_id
               AND b.workshop_id <> a.workshop_id
               AND b.status <> 'CANCELLED'
               AND b.start_time < a.end_time
               AND b.end_time > a.start_time
             WHERE a.workshop_id = g_check(i);
            IF v_count > 0 THEN
                g8_rules.fail(10, 'another workshop is held in the same room at that time');
            END IF;

            -- BR-12: none of its instructors conducts another workshop then
            FOR ins IN (SELECT instructor_id FROM workshop_instructor
                         WHERE workshop_id = g_check(i) ORDER BY instructor_id) LOOP
                g8_rules.lock_instructor(ins.instructor_id);
            END LOOP;
            SELECT COUNT(*) INTO v_count
              FROM workshop a
              JOIN workshop_instructor ia ON ia.workshop_id = a.workshop_id
              JOIN workshop_instructor ib ON ib.instructor_id = ia.instructor_id
                                         AND ib.workshop_id <> a.workshop_id
              JOIN workshop b ON b.workshop_id = ib.workshop_id
             WHERE a.workshop_id = g_check(i)
               AND b.status <> 'CANCELLED'
               AND b.start_time < a.end_time
               AND b.end_time > a.start_time;
            IF v_count > 0 THEN
                g8_rules.fail(12, 'an instructor of workshop ' || g_check(i)
                    || ' conducts another workshop at that time');
            END IF;
        END LOOP;

        -- BR-23: the registrations of a cancelled workshop are cancelled
        FOR i IN 1 .. g_cancelled.COUNT LOOP
            UPDATE workshop_registration
               SET attendance_status = 'CANCELLED'
             WHERE workshop_id = g_cancelled(i)
               AND attendance_status <> 'CANCELLED';
        END LOOP;

        -- BR-3 / BR-23: a registration whose member has no ACTIVE membership on
        -- the new day of a moved workshop is cancelled
        FOR i IN 1 .. g_moved.COUNT LOOP
            UPDATE workshop_registration wr
               SET wr.attendance_status = 'CANCELLED'
             WHERE wr.workshop_id = g_moved(i)
               AND wr.attendance_status = 'REGISTERED'
               AND NOT EXISTS (
                   SELECT 1 FROM workshop w
                     JOIN membership m ON m.member_id = wr.member_id
                                      AND m.status = 'ACTIVE'
                                      AND TRUNC(w.start_time) BETWEEN m.start_date AND m.end_date
                    WHERE w.workshop_id = wr.workshop_id);
        END LOOP;
    END AFTER STATEMENT;
END trg_workshop_rules;
/

-- -----------------------------------------------------------------------------
-- WORKSHOP_INSTRUCTOR: BR-12 (no instructor in two overlapping workshops)
-- -----------------------------------------------------------------------------

CREATE OR REPLACE TRIGGER trg_workshop_instructor_rules
FOR INSERT OR UPDATE OF workshop_id, instructor_id ON workshop_instructor
COMPOUND TRIGGER
    TYPE t_ids IS TABLE OF INTEGER INDEX BY PLS_INTEGER;
    g_instructors t_ids;

    AFTER EACH ROW IS
    BEGIN
        g8_rules.lock_instructor(:NEW.instructor_id);
        g_instructors(g_instructors.COUNT + 1) := :NEW.instructor_id;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_count PLS_INTEGER;
    BEGIN
        FOR i IN 1 .. g_instructors.COUNT LOOP
            SELECT COUNT(*) INTO v_count
              FROM workshop_instructor ia
              JOIN workshop a ON a.workshop_id = ia.workshop_id
              JOIN workshop_instructor ib ON ib.instructor_id = ia.instructor_id
                                         AND ib.workshop_id > ia.workshop_id
              JOIN workshop b ON b.workshop_id = ib.workshop_id
             WHERE ia.instructor_id = g_instructors(i)
               AND a.status <> 'CANCELLED'
               AND b.status <> 'CANCELLED'
               AND b.start_time < a.end_time
               AND b.end_time > a.start_time;
            IF v_count > 0 THEN
                g8_rules.fail(12, 'instructor ' || g_instructors(i)
                    || ' would conduct two overlapping workshops');
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_workshop_instructor_rules;
/

-- -----------------------------------------------------------------------------
-- WORKSHOP_REGISTRATION: BR-3, BR-11, BR-22
-- -----------------------------------------------------------------------------

CREATE OR REPLACE TRIGGER trg_registration_rules
FOR INSERT OR UPDATE ON workshop_registration
COMPOUND TRIGGER
    TYPE t_ids IS TABLE OF INTEGER INDEX BY PLS_INTEGER;
    g_workshops t_ids;    -- workshops whose number of registrations grew

    BEFORE EACH ROW IS
        v_status  VARCHAR2(10);
        v_start   TIMESTAMP;
        v_opening BOOLEAN;
    BEGIN
        -- A cancelled registration that becomes active again counts as a new one.
        v_opening := INSERTING OR UPDATING('workshop_id') OR UPDATING('member_id')
            OR (:OLD.attendance_status = 'CANCELLED' AND :NEW.attendance_status <> 'CANCELLED');
        IF v_opening THEN
            g8_rules.lock_member(:NEW.member_id);
            g8_rules.lock_workshop(:NEW.workshop_id);
        END IF;
        SELECT status, start_time INTO v_status, v_start
          FROM workshop WHERE workshop_id = :NEW.workshop_id;

        IF v_opening THEN
            -- BR-22: only while SCHEDULED and before the start
            IF v_status <> 'SCHEDULED' OR g8_rules.local_now >= v_start THEN
                g8_rules.fail(22, 'workshop ' || :NEW.workshop_id
                    || ' is not open for registration');
            END IF;
            -- BR-3: an ACTIVE membership covers the workshop's day
            IF NOT g8_rules.has_membership(:NEW.member_id, TRUNC(v_start), TRUNC(v_start)) THEN
                g8_rules.fail(3, 'member ' || :NEW.member_id
                    || ' has no ACTIVE membership on the workshop day');
            END IF;
        END IF;

        -- BR-22: attendance only after the workshop has started
        IF :NEW.attendance_status IN ('ATTENDED', 'NO_SHOW')
           AND (INSERTING OR :OLD.attendance_status <> :NEW.attendance_status)
           AND g8_rules.local_now < v_start THEN
            g8_rules.fail(22, 'attendance can be recorded only after the workshop has started');
        END IF;
    END BEFORE EACH ROW;

    AFTER EACH ROW IS
    BEGIN
        IF :NEW.attendance_status <> 'CANCELLED'
           AND (INSERTING OR :OLD.attendance_status = 'CANCELLED'
                OR :OLD.workshop_id <> :NEW.workshop_id) THEN
            g_workshops(g_workshops.COUNT + 1) := :NEW.workshop_id;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_count    PLS_INTEGER;
        v_capacity INTEGER;
    BEGIN
        -- BR-11: non-cancelled registrations <= workshop capacity
        FOR i IN 1 .. g_workshops.COUNT LOOP
            SELECT capacity INTO v_capacity FROM workshop WHERE workshop_id = g_workshops(i);
            SELECT COUNT(*) INTO v_count
              FROM workshop_registration
             WHERE workshop_id = g_workshops(i)
               AND attendance_status <> 'CANCELLED';
            IF v_count > v_capacity THEN
                g8_rules.fail(11, 'workshop ' || g_workshops(i) || ' is full (capacity '
                    || v_capacity || ')');
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_registration_rules;
/

-- -----------------------------------------------------------------------------
-- CERTIFICATION: BR-8, BR-16 (revocation), BR-19, BR-21
-- -----------------------------------------------------------------------------

CREATE OR REPLACE TRIGGER trg_certification_rules
FOR INSERT OR UPDATE ON certification
COMPOUND TRIGGER
    TYPE t_ids IS TABLE OF INTEGER INDEX BY PLS_INTEGER;
    g_members t_ids;      -- (member, machine type) pairs to check for overlaps
    g_types   t_ids;
    g_rev_members t_ids;  -- revoked (member, machine type) pairs
    g_rev_types   t_ids;

    BEFORE EACH ROW IS
        v_months   INTEGER;
        v_required BOOLEAN;
        v_dob      DATE;
        v_count    PLS_INTEGER;
    BEGIN
        g8_rules.lock_member(:NEW.member_id);
        SELECT cert_validity_months, requires_certification INTO v_months, v_required
          FROM machine_type WHERE machine_type_id = :NEW.machine_type_id;

        -- BR-8: expiry_date = issue_date + cert_validity_months (set, not entered)
        IF INSERTING OR UPDATING('issue_date') OR UPDATING('machine_type_id')
           OR UPDATING('expiry_date') THEN
            :NEW.expiry_date := ADD_MONTHS(:NEW.issue_date, v_months);
        END IF;

        -- A self-certification is left to the CHECK constraint of BR-20.
        IF (INSERTING OR UPDATING('member_id') OR UPDATING('machine_type_id')
            OR UPDATING('issued_by') OR UPDATING('issue_date'))
           AND :NEW.issued_by <> :NEW.member_id THEN
            -- BR-21: at least 18 years old on the issue date
            IF v_required THEN
                SELECT date_of_birth INTO v_dob FROM person WHERE person_id = :NEW.member_id;
                IF v_dob IS NULL THEN
                    g8_rules.fail(21, 'member ' || :NEW.member_id || ' has no recorded date of birth');
                ELSIF MONTHS_BETWEEN(:NEW.issue_date, v_dob) < 18 * 12 THEN
                    g8_rules.fail(21, 'member ' || :NEW.member_id
                        || ' is under 18 on the issue date');
                END IF;
            END IF;

            -- BR-19: the member ATTENDED a COMPLETED workshop on this machine
            -- type, and the issuing instructor conducted that workshop
            SELECT COUNT(*) INTO v_count
              FROM workshop w
              JOIN workshop_registration wr ON wr.workshop_id = w.workshop_id
              JOIN workshop_instructor wi ON wi.workshop_id = w.workshop_id
             WHERE w.machine_type_id = :NEW.machine_type_id
               AND w.status = 'COMPLETED'
               AND wr.member_id = :NEW.member_id
               AND wr.attendance_status = 'ATTENDED'
               AND wi.instructor_id = :NEW.issued_by;
            IF v_count = 0 THEN
                g8_rules.fail(19, 'member ' || :NEW.member_id || ' attended no completed '
                    || 'workshop of type ' || :NEW.machine_type_id || ' run by instructor '
                    || :NEW.issued_by);
            END IF;
        END IF;
    END BEFORE EACH ROW;

    AFTER EACH ROW IS
    BEGIN
        IF :NEW.status = 'ACTIVE' THEN
            g_members(g_members.COUNT + 1) := :NEW.member_id;
            g_types(g_types.COUNT + 1) := :NEW.machine_type_id;
        END IF;
        IF UPDATING AND :OLD.status = 'ACTIVE' AND :NEW.status = 'REVOKED' THEN
            g_rev_members(g_rev_members.COUNT + 1) := :NEW.member_id;
            g_rev_types(g_rev_types.COUNT + 1) := :NEW.machine_type_id;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_count PLS_INTEGER;
    BEGIN
        -- BR-8: at most one ACTIVE certification per member and machine type
        -- at any moment
        FOR i IN 1 .. g_members.COUNT LOOP
            SELECT COUNT(*) INTO v_count
              FROM certification a
              JOIN certification b
                ON b.member_id = a.member_id
               AND b.machine_type_id = a.machine_type_id
               AND b.cert_id > a.cert_id
               AND b.issue_date <= a.expiry_date
               AND b.expiry_date >= a.issue_date
             WHERE a.member_id = g_members(i)
               AND a.machine_type_id = g_types(i)
               AND a.status = 'ACTIVE'
               AND b.status = 'ACTIVE';
            IF v_count > 0 THEN
                g8_rules.fail(8, 'member ' || g_members(i)
                    || ' would hold two overlapping ACTIVE certifications of type '
                    || g_types(i));
            END IF;
        END LOOP;

        -- BR-16: future machine bookings that lose their certification are cancelled
        FOR i IN 1 .. g_rev_members.COUNT LOOP
            UPDATE reservation r
               SET r.status = 'CANCELLED'
             WHERE r.member_id = g_rev_members(i)
               AND r.status = 'CONFIRMED'
               AND r.start_time > g8_rules.local_now
               AND r.machine_id IN (SELECT m.machine_id FROM machine m
                                      JOIN machine_type mt ON mt.machine_type_id = m.machine_type_id
                                     WHERE m.machine_type_id = g_rev_types(i)
                                       AND mt.requires_certification)
               AND NOT EXISTS (
                   SELECT 1 FROM certification c
                    WHERE c.member_id = r.member_id
                      AND c.machine_type_id = g_rev_types(i)
                      AND c.status = 'ACTIVE'
                      AND TRUNC(r.start_time) BETWEEN c.issue_date AND c.expiry_date
                      AND TRUNC(r.end_time) BETWEEN c.issue_date AND c.expiry_date);
        END LOOP;
    END AFTER STATEMENT;
END trg_certification_rules;
/

-- -----------------------------------------------------------------------------
-- MACHINE and ROOM: BR-16 (bookings that become invalid are cancelled); BR-7,
-- BR-11, BR-17, BR-18 (a change that conflicts with planned bookings is rejected)
-- -----------------------------------------------------------------------------

CREATE OR REPLACE TRIGGER trg_machine_rules
FOR UPDATE OF status, room_id, machine_type_id ON machine
COMPOUND TRIGGER
    TYPE t_ids IS TABLE OF INTEGER INDEX BY PLS_INTEGER;
    g_machines t_ids;     -- machines that are no longer AVAILABLE
    g_moved    t_ids;     -- machines with another room or type
    g_retyped  t_ids;     -- machines with another type

    AFTER EACH ROW IS
    BEGIN
        IF :OLD.status = 'AVAILABLE' AND :NEW.status <> 'AVAILABLE' THEN
            g_machines(g_machines.COUNT + 1) := :NEW.machine_id;
        END IF;
        IF :OLD.room_id <> :NEW.room_id OR :OLD.machine_type_id <> :NEW.machine_type_id THEN
            g8_rules.lock_room(:NEW.room_id);
            g_moved(g_moved.COUNT + 1) := :NEW.machine_id;
        END IF;
        IF :OLD.machine_type_id <> :NEW.machine_type_id THEN
            g_retyped(g_retyped.COUNT + 1) := :NEW.machine_id;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_count PLS_INTEGER;
    BEGIN
        FOR i IN 1 .. g_machines.COUNT LOOP
            UPDATE reservation
               SET status = 'CANCELLED'
             WHERE machine_id = g_machines(i)
               AND status = 'CONFIRMED'
               AND start_time > g8_rules.local_now;
        END LOOP;

        -- BR-18: no planned booking of the machine during a workshop on its
        -- type in its (new) room
        FOR i IN 1 .. g_moved.COUNT LOOP
            SELECT COUNT(*) INTO v_count
              FROM machine m
              JOIN reservation r ON r.machine_id = m.machine_id
              JOIN workshop w ON w.room_id = m.room_id
                             AND w.machine_type_id = m.machine_type_id
             WHERE m.machine_id = g_moved(i)
               AND r.status = 'CONFIRMED'
               AND r.end_time > g8_rules.local_now
               AND w.status <> 'CANCELLED'
               AND w.start_time < r.end_time
               AND w.end_time > r.start_time;
            IF v_count > 0 THEN
                g8_rules.fail(18, 'machine ' || g_moved(i)
                    || ' is reserved during a workshop on its type in that room');
            END IF;
        END LOOP;

        -- BR-7: the members with a planned booking of the machine are certified
        -- for its new type
        FOR i IN 1 .. g_retyped.COUNT LOOP
            FOR b IN (SELECT r.member_id, m.machine_type_id,
                             TRUNC(r.start_time) AS first_day, TRUNC(r.end_time) AS last_day
                        FROM reservation r
                        JOIN machine m ON m.machine_id = r.machine_id
                       WHERE r.machine_id = g_retyped(i)
                         AND r.status = 'CONFIRMED'
                         AND r.start_time > g8_rules.local_now) LOOP
                IF NOT g8_rules.is_certified(b.member_id, b.machine_type_id,
                                             b.first_day, b.last_day) THEN
                    g8_rules.fail(7, 'machine ' || g_retyped(i) || ' is reserved by member '
                        || b.member_id || ', who has no valid certification for machine type '
                        || b.machine_type_id);
                END IF;
            END LOOP;
        END LOOP;
    END AFTER STATEMENT;
END trg_machine_rules;
/

CREATE OR REPLACE TRIGGER trg_room_rules
FOR UPDATE OF status, is_bookable, capacity ON room
COMPOUND TRIGGER
    TYPE t_ids IS TABLE OF INTEGER INDEX BY PLS_INTEGER;
    g_rooms   t_ids;      -- rooms that can no longer be booked
    g_smaller t_ids;      -- rooms with a lower capacity

    AFTER EACH ROW IS
    BEGIN
        IF (:OLD.status = 'AVAILABLE' AND :NEW.status <> 'AVAILABLE')
           OR (:OLD.is_bookable AND NOT :NEW.is_bookable) THEN
            g_rooms(g_rooms.COUNT + 1) := :NEW.room_id;
        END IF;
        IF :NEW.capacity < :OLD.capacity THEN
            g_smaller(g_smaller.COUNT + 1) := :NEW.room_id;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_capacity INTEGER;
        v_count    PLS_INTEGER;
    BEGIN
        FOR i IN 1 .. g_rooms.COUNT LOOP
            UPDATE reservation
               SET status = 'CANCELLED'
             WHERE room_id = g_rooms(i)
               AND status = 'CONFIRMED'
               AND start_time > g8_rules.local_now;
        END LOOP;

        FOR i IN 1 .. g_smaller.COUNT LOOP
            SELECT capacity INTO v_capacity FROM room WHERE room_id = g_smaller(i);
            -- BR-11: planned workshops still fit into the room
            SELECT COUNT(*) INTO v_count
              FROM workshop
             WHERE room_id = g_smaller(i)
               AND status = 'SCHEDULED'
               AND end_time > g8_rules.local_now
               AND capacity > v_capacity;
            IF v_count > 0 THEN
                g8_rules.fail(11, 'room ' || g_smaller(i)
                    || ' has a planned workshop with a capacity above ' || v_capacity);
            END IF;
            -- BR-17: so do planned room reservations
            SELECT COUNT(*) INTO v_count
              FROM reservation
             WHERE room_id = g_smaller(i)
               AND status = 'CONFIRMED'
               AND end_time > g8_rules.local_now
               AND attendee_count > v_capacity;
            IF v_count > 0 THEN
                g8_rules.fail(17, 'room ' || g_smaller(i)
                    || ' has a reservation for more than ' || v_capacity || ' attendees');
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_room_rules;
/

-- -----------------------------------------------------------------------------
-- INCIDENT: BR-14 (an OPEN incident that is HIGH or CRITICAL puts its machines
-- out of order; recording an incident that is already RESOLVED does not)
-- -----------------------------------------------------------------------------

CREATE OR REPLACE TRIGGER trg_incident_machine_rules
AFTER INSERT OR UPDATE OF incident_id, machine_id ON incident_machine
FOR EACH ROW
DECLARE
    v_severity VARCHAR2(10);
    v_status   VARCHAR2(10);
BEGIN
    SELECT severity, status INTO v_severity, v_status
      FROM incident WHERE incident_id = :NEW.incident_id;
    IF v_severity IN ('HIGH', 'CRITICAL') AND v_status = 'OPEN' THEN
        UPDATE machine
           SET status = 'OUT_OF_ORDER'
         WHERE machine_id = :NEW.machine_id
           AND status NOT IN ('OUT_OF_ORDER', 'RETIRED');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_incident_severity_rules
AFTER UPDATE OF severity, status ON incident
FOR EACH ROW
WHEN (NEW.severity IN ('HIGH', 'CRITICAL') AND NEW.status = 'OPEN'
      AND (OLD.severity NOT IN ('HIGH', 'CRITICAL') OR OLD.status <> 'OPEN'))
BEGIN
    UPDATE machine
       SET status = 'OUT_OF_ORDER'
     WHERE machine_id IN (SELECT machine_id FROM incident_machine
                           WHERE incident_id = :NEW.incident_id)
       AND status NOT IN ('OUT_OF_ORDER', 'RETIRED');
END;
/

-- Creating triggers on a table invalidates the PL/SQL that uses it (here the
-- g8_counters body); recompile what is invalid, then stop if anything still
-- does not compile (SQL*Plus only warns about compilation errors).
DECLARE
    v_invalid PLS_INTEGER;
BEGIN
    DBMS_UTILITY.COMPILE_SCHEMA(schema => USER, compile_all => FALSE);
    SELECT COUNT(*) INTO v_invalid FROM user_objects
     WHERE status = 'INVALID'
       AND object_type IN ('TRIGGER', 'PACKAGE', 'PACKAGE BODY');
    IF v_invalid > 0 THEN
        RAISE_APPLICATION_ERROR(-20000, v_invalid
            || ' trigger(s) or package(s) are invalid; see USER_ERRORS');
    END IF;
END;
/
