-- =============================================================================
-- CENG315 G8 - Makerspace Management System
-- Analysis queries: the questions of Section 1 of the design report.
-- Every query joins at least three tables (Step 5 asks for two such queries).
--   SQL*Plus / SQLcl : @db/queries.sql
--   Container        : scripts/rebuild_db.sh queries
-- =============================================================================

SET FEEDBACK OFF
SET PAGESIZE 200
SET LINESIZE 200
SET TAB OFF
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';
SET FEEDBACK ON

COLUMN month FORMAT A7
COLUMN booked FORMAT A34
COLUMN status FORMAT A10
COLUMN machine_type FORMAT A22
COLUMN membership_type FORMAT A24
COLUMN member_name FORMAT A24
COLUMN workshop FORMAT A36
COLUMN room FORMAT A18
COLUMN instructor FORMAT A22
COLUMN hours FORMAT 990.0
COLUMN cancel_rate FORMAT A11
COLUMN no_show_rate FORMAT A12
COLUMN fill_rate FORMAT A9
COLUMN attendance_rate FORMAT A15

PROMPT
PROMPT ==== Q1. Hours each room and machine was reserved per month
PROMPT ====     (RESERVATION, ROOM, MACHINE, MACHINE_TYPE; cancelled bookings excluded)
SELECT TO_CHAR(r.start_time, 'YYYY-MM') AS month,
       CASE r.reservation_type
           WHEN 'ROOM' THEN 'Room: ' || rm.room_name
           ELSE 'Machine: ' || mt.type_name || ' #' || m.machine_id
       END AS booked,
       COUNT(*) AS bookings,
       SUM((CAST(r.end_time AS DATE) - CAST(r.start_time AS DATE)) * 24) AS hours
  FROM reservation r
  LEFT JOIN room rm ON rm.room_id = r.room_id
  LEFT JOIN machine m ON m.machine_id = r.machine_id
  LEFT JOIN machine_type mt ON mt.machine_type_id = m.machine_type_id
 WHERE r.status <> 'CANCELLED'
 GROUP BY TO_CHAR(r.start_time, 'YYYY-MM'), r.reservation_type, rm.room_name,
          mt.type_name, m.machine_id
 ORDER BY month, hours DESC;

PROMPT
PROMPT ==== Q2. Most booked machine types and their busiest hour of the day
PROMPT ====     (RESERVATION, MACHINE, MACHINE_TYPE)
SELECT mt.type_name AS machine_type,
       COUNT(*) AS bookings,
       SUM((CAST(r.end_time AS DATE) - CAST(r.start_time AS DATE)) * 24) AS hours,
       STATS_MODE(EXTRACT(HOUR FROM r.start_time)) AS busiest_start_hour
  FROM reservation r
  JOIN machine m ON m.machine_id = r.machine_id
  JOIN machine_type mt ON mt.machine_type_id = m.machine_type_id
 WHERE r.status <> 'CANCELLED'
 GROUP BY mt.type_name
 ORDER BY bookings DESC, hours DESC;

PROMPT
PROMPT ==== Q3. Cancellation and no-show rates per membership type
PROMPT ====     (RESERVATION, MEMBERSHIP, MEMBERSHIP_TYPE; the membership that covers
PROMPT ====     the start of each booking, also if it was cancelled later)
SELECT mt.type_name AS membership_type,
       COUNT(*) AS bookings,
       SUM(CASE WHEN r.status = 'CANCELLED' THEN 1 ELSE 0 END) AS cancelled,
       SUM(CASE WHEN r.status = 'NO_SHOW' THEN 1 ELSE 0 END) AS no_show,
       TO_CHAR(100 * AVG(CASE WHEN r.status = 'CANCELLED' THEN 1 ELSE 0 END), 'FM990.0') || ' %' AS cancel_rate,
       TO_CHAR(100 * AVG(CASE WHEN r.status = 'NO_SHOW' THEN 1 ELSE 0 END), 'FM990.0') || ' %' AS no_show_rate
  FROM reservation r
       -- one membership per booking: a cancelled one can overlap its successor
 CROSS JOIN LATERAL (
       SELECT m.type_id
         FROM membership m
        WHERE m.member_id = r.member_id
          AND TRUNC(r.start_time) BETWEEN m.start_date AND m.end_date
        ORDER BY CASE m.status WHEN 'ACTIVE' THEN 0 ELSE 1 END, m.start_date DESC
        FETCH FIRST 1 ROW ONLY) ms
  JOIN membership_type mt ON mt.type_id = ms.type_id
 GROUP BY mt.type_name
 ORDER BY bookings DESC;

PROMPT
PROMPT ==== Q3b. Cancellation and no-show rates per member
PROMPT ====      (RESERVATION, MEMBER, PERSON)
SELECT p.first_name || ' ' || p.last_name AS member_name,
       COUNT(*) AS bookings,
       SUM(CASE WHEN r.status = 'CANCELLED' THEN 1 ELSE 0 END) AS cancelled,
       SUM(CASE WHEN r.status = 'NO_SHOW' THEN 1 ELSE 0 END) AS no_show,
       TO_CHAR(100 * AVG(CASE WHEN r.status = 'CANCELLED' THEN 1 ELSE 0 END), 'FM990.0') || ' %' AS cancel_rate,
       TO_CHAR(100 * AVG(CASE WHEN r.status = 'NO_SHOW' THEN 1 ELSE 0 END), 'FM990.0') || ' %' AS no_show_rate
  FROM reservation r
  JOIN member mb ON mb.person_id = r.member_id
  JOIN person p ON p.person_id = mb.person_id
 GROUP BY p.person_id, p.first_name, p.last_name
 ORDER BY bookings DESC, member_name;

PROMPT
PROMPT ==== Q4. Fill rate and attendance rate of every workshop
PROMPT ====     (WORKSHOP, ROOM, WORKSHOP_REGISTRATION)
SELECT w.title AS workshop,
       r.room_name AS room,
       w.status,
       w.capacity,
       COUNT(CASE WHEN wr.attendance_status <> 'CANCELLED' THEN 1 END) AS registered,
       COUNT(CASE WHEN wr.attendance_status = 'ATTENDED' THEN 1 END) AS attended,
       TO_CHAR(100 * COUNT(CASE WHEN wr.attendance_status <> 'CANCELLED' THEN 1 END)
               / w.capacity, 'FM990') || ' %' AS fill_rate,
       CASE WHEN w.status = 'COMPLETED'
                 AND COUNT(CASE WHEN wr.attendance_status <> 'CANCELLED' THEN 1 END) > 0
            THEN TO_CHAR(100 * COUNT(CASE WHEN wr.attendance_status = 'ATTENDED' THEN 1 END)
                         / COUNT(CASE WHEN wr.attendance_status <> 'CANCELLED' THEN 1 END), 'FM990') || ' %'
            ELSE '-' END AS attendance_rate
  FROM workshop w
  JOIN room r ON r.room_id = w.room_id
  LEFT JOIN workshop_registration wr ON wr.workshop_id = w.workshop_id
 GROUP BY w.workshop_id, w.title, r.room_name, w.status, w.capacity, w.start_time
 ORDER BY w.start_time;

PROMPT
PROMPT ==== Q5. Instructors: workshops conducted and certifications issued
PROMPT ====     (PERSON, INSTRUCTOR, WORKSHOP_INSTRUCTOR, WORKSHOP, CERTIFICATION)
SELECT p.first_name || ' ' || p.last_name AS instructor,
       (SELECT COUNT(*) FROM workshop_instructor wi
          JOIN workshop w ON w.workshop_id = wi.workshop_id
         WHERE wi.instructor_id = i.person_id AND w.status <> 'CANCELLED') AS workshops,
       (SELECT COUNT(*) FROM workshop_instructor wi
          JOIN workshop w ON w.workshop_id = wi.workshop_id
         WHERE wi.instructor_id = i.person_id AND wi.role = 'LEAD'
           AND w.status <> 'CANCELLED') AS as_lead,
       (SELECT COUNT(*) FROM certification c WHERE c.issued_by = i.person_id) AS certifications
  FROM instructor i
  JOIN person p ON p.person_id = i.person_id
 ORDER BY workshops DESC, certifications DESC, instructor
 FETCH FIRST 10 ROWS ONLY;
