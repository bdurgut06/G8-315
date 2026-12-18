-- =============================================================================
-- CENG315 G8 - Makerspace Management System
-- Sample data for every table of db/create_tables.sql (at least 20 rows each).
--
-- Run as the application user (G8) on empty tables, right after
-- db/create_tables.sql (run db/drop_tables.sql + db/create_tables.sql to
-- reload). Everything is inserted in one transaction and committed at the end;
-- in SQL*Plus any error rolls the whole load back.
--
-- The data describes the makerspace as of 14 December 2026: past rows have
-- final statuses (COMPLETED, NO_SHOW, CANCELLED, RESOLVED), future rows are
-- CONFIRMED / SCHEDULED / REGISTERED. Besides the table constraints it also
-- follows the business rules that the triggers will enforce (BR-2..BR-24):
-- every reservation and workshop registration is covered by an ACTIVE
-- membership, machine bookings by a valid certification, certifications come
-- from a COMPLETED workshop the member ATTENDED and are issued by an
-- instructor who conducted it, bookings and workshops do not overlap, and the
-- machine and room statuses match the open incidents. Load it BEFORE creating
-- the business-rule triggers: rows dated in the past would be rejected by
-- BR-4 / BR-22. The counter triggers of create_tables.sql must already exist:
-- they fill PERSON.role_count, WORKSHOP.lead_count and
-- INCIDENT.involvement_count, which the deferred CHECK constraints test when
-- the load is committed (every person has a role, every workshop exactly one
-- LEAD, every incident a member, room or machine).
--
-- Ids are given explicitly so the foreign keys are easy to follow; at the end
-- the identity columns are moved past the highest id.
-- =============================================================================

WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET DEFINE OFF
SET FEEDBACK OFF
ALTER SESSION SET NLS_LENGTH_SEMANTICS = CHAR;

-- -----------------------------------------------------------------------------
-- PERSON
-- Members 1-25, instructors 26-45, staff 41-60. Overlaps (S1): 26 and 27 are
-- instructors and members, 41-45 are instructors and staff, 46 is staff and member.
-- 20 is under 18 and 24/25 have no date of birth, so none of them can be certified (BR-21).
-- -----------------------------------------------------------------------------
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (1, 'Elif', 'Yılmaz', 'elif.yilmaz@mail.example.com', DATE '1995-04-12');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (2, 'Mehmet', 'Kaya', 'mehmet.kaya@mail.example.com', DATE '2003-09-30');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (3, 'Zeynep', 'Demir', 'zeynep.demir@mail.example.com', DATE '1988-01-22');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (4, 'Can', 'Şahin', 'can.sahin@mail.example.com', DATE '2001-07-05');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (5, 'Ayşe', 'Çelik', 'ayse.celik@mail.example.com', DATE '1979-11-03');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (6, 'Emre', 'Arslan', 'emre.arslan@mail.example.com', DATE '1992-06-18');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (7, 'Selin', 'Koç', 'selin.koc@mail.example.com', DATE '1998-02-27');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (8, 'Hüseyin', 'Öztürk', 'huseyin.ozturk@mail.example.com', DATE '1957-08-09');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (9, 'Deniz', 'Aydın', 'deniz.aydin@mail.example.com', DATE '1990-12-01');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (10, 'Burak', 'Polat', 'burak.polat@mail.example.com', DATE '1985-03-15');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (11, 'Ece', 'Kurt', 'ece.kurt@mail.example.com', DATE '2004-05-20');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (12, 'Oğuz', 'Erdoğan', 'oguz.erdogan@mail.example.com', DATE '1993-10-11');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (13, 'Melis', 'Aksoy', 'melis.aksoy@mail.example.com', DATE '1996-08-08');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (14, 'Kerem', 'Yıldız', 'kerem.yildiz@mail.example.com', DATE '1999-03-03');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (15, 'Gizem', 'Özdemir', 'gizem.ozdemir@mail.example.com', DATE '1987-07-14');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (16, 'Tolga', 'Çetin', 'tolga.cetin@mail.example.com', DATE '1994-12-24');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (17, 'İrem', 'Güneş', 'irem.gunes@mail.example.com', DATE '2000-01-30');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (18, 'Barış', 'Tekin', 'baris.tekin@mail.example.com', DATE '2005-02-14');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (19, 'Cansu', 'Bulut', 'cansu.bulut@mail.example.com', DATE '1991-09-09');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (20, 'Arda', 'Korkmaz', 'arda.korkmaz@mail.example.com', DATE '2010-05-14');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (21, 'Leyla', 'Uçar', 'leyla.ucar@mail.example.com', DATE '1989-04-04');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (22, 'Kaan', 'Doğan', 'kaan.dogan@mail.example.com', DATE '1997-11-19');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (23, 'Nazlı', 'Kılıç', 'nazli.kilic@mail.example.com', DATE '1993-06-06');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (24, 'Serkan', 'Avcı', 'serkan.avci@mail.example.com', NULL);
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (25, 'Pınar', 'Toprak', 'pinar.toprak@mail.example.com', NULL);
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (26, 'Sarah', 'Mitchell', 'sarah.mitchell@mail.example.com', DATE '1984-05-05');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (27, 'Murat', 'Keskin', 'murat.keskin@mail.example.com', DATE '1986-10-10');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (28, 'Ahmet', 'Yalçın', 'ahmet.yalcin@mail.example.com', DATE '1980-02-17');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (29, 'Fatma', 'Ateş', 'fatma.ates@mail.example.com', DATE '1975-06-23');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (30, 'Jonas', 'Weber', 'jonas.weber@mail.example.com', DATE '1983-09-12');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (31, 'Hakan', 'Bozkurt', 'hakan.bozkurt@mail.example.com', DATE '1978-04-29');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (32, 'Seda', 'Karaca', 'seda.karaca@mail.example.com', DATE '1991-01-08');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (33, 'Gülşen', 'Sarı', 'gulsen.sari@mail.example.com', DATE '1970-11-15');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (34, 'Nilay', 'Başaran', 'nilay.basaran@mail.example.com', DATE '1985-07-02');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (35, 'Volkan', 'Er', 'volkan.er@mail.example.com', DATE '1982-03-26');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (36, 'Recep', 'Tunç', 'recep.tunc@mail.example.com', DATE '1968-12-05');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (37, 'Ozan', 'Güler', 'ozan.guler@mail.example.com', DATE '1990-08-19');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (38, 'Defne', 'Uysal', 'defne.uysal@mail.example.com', DATE '1989-05-31');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (39, 'Kemal', 'Altun', 'kemal.altun@mail.example.com', DATE '1976-10-07');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (40, 'Esra', 'Duman', 'esra.duman@mail.example.com', DATE '1987-02-11');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (41, 'Serdar', 'Ekinci', 'serdar.ekinci@mail.example.com', DATE '1981-06-14');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (42, 'Cem', 'Özer', 'cem.ozer@mail.example.com', DATE '1979-09-21');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (43, 'Tarık', 'Akın', 'tarik.akin@mail.example.com', DATE '1977-12-30');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (44, 'Banu', 'Kaplan', 'banu.kaplan@mail.example.com', DATE '1984-04-16');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (45, 'Levent', 'Sezer', 'levent.sezer@mail.example.com', DATE '1988-08-25');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (46, 'Ebru', 'Yavuz', 'ebru.yavuz@mail.example.com', DATE '1995-10-03');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (47, 'Orhan', 'Demirtaş', 'orhan.demirtas@mail.example.com', DATE '1972-01-19');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (48, 'Aslı', 'Çiftçi', 'asli.ciftci@mail.example.com', DATE '1983-11-27');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (49, 'Gökhan', 'Aslan', 'gokhan.aslan@mail.example.com', DATE '1990-03-09');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (50, 'Merve', 'Taş', 'merve.tas@mail.example.com', DATE '1996-06-12');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (51, 'Yasin', 'Kara', 'yasin.kara@mail.example.com', DATE '1994-02-22');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (52, 'Derya', 'Önal', 'derya.onal@mail.example.com', DATE '1992-09-17');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (53, 'Sibel', 'Turan', 'sibel.turan@mail.example.com', DATE '1986-12-08');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (54, 'Uğur', 'Ekin', 'ugur.ekin@mail.example.com', DATE '1998-07-28');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (55, 'Erkan', 'Bayram', 'erkan.bayram@mail.example.com', DATE '1980-05-13');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (56, 'Hülya', 'Sönmez', 'hulya.sonmez@mail.example.com', DATE '1985-10-30');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (57, 'Alper', 'Coşkun', 'alper.coskun@mail.example.com', DATE '1993-04-01');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (58, 'Ferhat', 'Yurt', 'ferhat.yurt@mail.example.com', DATE '1987-01-24');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (59, 'İlker', 'Özkan', 'ilker.ozkan@mail.example.com', DATE '1991-08-15');
INSERT INTO person (person_id, first_name, last_name, email, date_of_birth) VALUES (60, 'Tuba', 'Erol', 'tuba.erol@mail.example.com', DATE '1989-03-18');

-- -----------------------------------------------------------------------------
-- PERSON_PHONE
-- -----------------------------------------------------------------------------
INSERT INTO person_phone (person_id, phone) VALUES (1, '+90 531 000 79 19');
INSERT INTO person_phone (person_id, phone) VALUES (2, '+90 532 001 58 38');
INSERT INTO person_phone (person_id, phone) VALUES (3, '+90 533 002 37 57');
INSERT INTO person_phone (person_id, phone) VALUES (3, '+90 534 012 84 86');
INSERT INTO person_phone (person_id, phone) VALUES (4, '+90 534 003 16 76');
INSERT INTO person_phone (person_id, phone) VALUES (5, '+90 535 003 95 95');
INSERT INTO person_phone (person_id, phone) VALUES (6, '+90 530 004 75 14');
INSERT INTO person_phone (person_id, phone) VALUES (6, '+90 531 015 22 43');
INSERT INTO person_phone (person_id, phone) VALUES (7, '+90 531 005 54 33');
INSERT INTO person_phone (person_id, phone) VALUES (8, '+90 532 006 33 52');
INSERT INTO person_phone (person_id, phone) VALUES (9, '+90 533 007 12 71');
INSERT INTO person_phone (person_id, phone) VALUES (9, '+90 534 017 60 00');
INSERT INTO person_phone (person_id, phone) VALUES (10, '+90 534 007 91 90');
INSERT INTO person_phone (person_id, phone) VALUES (11, '+90 535 008 71 09');
INSERT INTO person_phone (person_id, phone) VALUES (12, '+90 530 009 50 28');
INSERT INTO person_phone (person_id, phone) VALUES (12, '+90 531 019 97 57');
INSERT INTO person_phone (person_id, phone) VALUES (13, '+90 531 010 29 47');
INSERT INTO person_phone (person_id, phone) VALUES (14, '+90 532 011 08 66');
INSERT INTO person_phone (person_id, phone) VALUES (15, '+90 533 011 87 85');
INSERT INTO person_phone (person_id, phone) VALUES (15, '+90 534 022 35 14');
INSERT INTO person_phone (person_id, phone) VALUES (16, '+90 534 012 67 04');
INSERT INTO person_phone (person_id, phone) VALUES (17, '+90 535 013 46 23');
INSERT INTO person_phone (person_id, phone) VALUES (18, '+90 530 014 25 42');
INSERT INTO person_phone (person_id, phone) VALUES (18, '+90 531 024 72 71');
INSERT INTO person_phone (person_id, phone) VALUES (19, '+90 531 015 04 61');
INSERT INTO person_phone (person_id, phone) VALUES (20, '+90 532 015 83 80');
INSERT INTO person_phone (person_id, phone) VALUES (21, '+90 533 016 62 99');
INSERT INTO person_phone (person_id, phone) VALUES (21, '+90 534 027 10 28');
INSERT INTO person_phone (person_id, phone) VALUES (22, '+90 534 017 42 18');
INSERT INTO person_phone (person_id, phone) VALUES (23, '+90 535 018 21 37');
INSERT INTO person_phone (person_id, phone) VALUES (24, '+90 530 019 00 56');
INSERT INTO person_phone (person_id, phone) VALUES (24, '+90 531 029 47 85');
INSERT INTO person_phone (person_id, phone) VALUES (25, '+90 531 019 79 75');
INSERT INTO person_phone (person_id, phone) VALUES (26, '+90 532 020 58 94');
INSERT INTO person_phone (person_id, phone) VALUES (27, '+90 533 021 38 13');
INSERT INTO person_phone (person_id, phone) VALUES (27, '+90 534 031 85 42');
INSERT INTO person_phone (person_id, phone) VALUES (28, '+90 534 022 17 32');
INSERT INTO person_phone (person_id, phone) VALUES (29, '+90 535 022 96 51');
INSERT INTO person_phone (person_id, phone) VALUES (30, '+90 530 023 75 70');
INSERT INTO person_phone (person_id, phone) VALUES (30, '+90 531 034 22 99');
INSERT INTO person_phone (person_id, phone) VALUES (31, '+90 531 024 54 89');
INSERT INTO person_phone (person_id, phone) VALUES (32, '+90 532 025 34 08');
INSERT INTO person_phone (person_id, phone) VALUES (33, '+90 533 026 13 27');
INSERT INTO person_phone (person_id, phone) VALUES (33, '+90 534 036 60 56');
INSERT INTO person_phone (person_id, phone) VALUES (34, '+90 534 026 92 46');
INSERT INTO person_phone (person_id, phone) VALUES (35, '+90 535 027 71 65');
INSERT INTO person_phone (person_id, phone) VALUES (36, '+90 530 028 50 84');
INSERT INTO person_phone (person_id, phone) VALUES (36, '+90 531 038 98 13');
INSERT INTO person_phone (person_id, phone) VALUES (37, '+90 531 029 30 03');
INSERT INTO person_phone (person_id, phone) VALUES (38, '+90 532 030 09 22');
INSERT INTO person_phone (person_id, phone) VALUES (39, '+90 533 030 88 41');
INSERT INTO person_phone (person_id, phone) VALUES (39, '+90 534 041 35 70');
INSERT INTO person_phone (person_id, phone) VALUES (40, '+90 534 031 67 60');
INSERT INTO person_phone (person_id, phone) VALUES (41, '+90 535 032 46 79');
INSERT INTO person_phone (person_id, phone) VALUES (42, '+90 530 033 25 98');
INSERT INTO person_phone (person_id, phone) VALUES (42, '+90 531 043 73 27');
INSERT INTO person_phone (person_id, phone) VALUES (43, '+90 531 034 05 17');
INSERT INTO person_phone (person_id, phone) VALUES (44, '+90 532 034 84 36');
INSERT INTO person_phone (person_id, phone) VALUES (45, '+90 533 035 63 55');
INSERT INTO person_phone (person_id, phone) VALUES (45, '+90 534 046 10 84');
INSERT INTO person_phone (person_id, phone) VALUES (46, '+90 534 036 42 74');
INSERT INTO person_phone (person_id, phone) VALUES (47, '+90 535 037 21 93');
INSERT INTO person_phone (person_id, phone) VALUES (48, '+90 530 038 01 12');
INSERT INTO person_phone (person_id, phone) VALUES (48, '+90 531 048 48 41');
INSERT INTO person_phone (person_id, phone) VALUES (49, '+90 531 038 80 31');
INSERT INTO person_phone (person_id, phone) VALUES (50, '+90 532 039 59 50');
INSERT INTO person_phone (person_id, phone) VALUES (51, '+90 533 040 38 69');
INSERT INTO person_phone (person_id, phone) VALUES (51, '+90 534 050 85 98');
INSERT INTO person_phone (person_id, phone) VALUES (52, '+90 534 041 17 88');
INSERT INTO person_phone (person_id, phone) VALUES (53, '+90 535 041 97 07');
INSERT INTO person_phone (person_id, phone) VALUES (54, '+90 530 042 76 26');
INSERT INTO person_phone (person_id, phone) VALUES (54, '+90 531 053 23 55');
INSERT INTO person_phone (person_id, phone) VALUES (55, '+90 531 043 55 45');
INSERT INTO person_phone (person_id, phone) VALUES (56, '+90 532 044 34 64');
INSERT INTO person_phone (person_id, phone) VALUES (57, '+90 533 045 13 83');
INSERT INTO person_phone (person_id, phone) VALUES (57, '+90 534 055 61 12');
INSERT INTO person_phone (person_id, phone) VALUES (58, '+90 534 045 93 02');
INSERT INTO person_phone (person_id, phone) VALUES (59, '+90 535 046 72 21');
INSERT INTO person_phone (person_id, phone) VALUES (60, '+90 530 047 51 40');
INSERT INTO person_phone (person_id, phone) VALUES (60, '+90 531 057 98 69');

-- -----------------------------------------------------------------------------
-- MEMBER
-- -----------------------------------------------------------------------------
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (1, DATE '2025-02-26', '+90 531 100 92 77');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (2, DATE '2025-08-26', '+90 532 101 71 96');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (3, DATE '2026-01-15', '+90 533 102 51 15');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (4, DATE '2026-05-29', '+90 534 103 30 34');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (5, DATE '2026-06-25', '+90 535 104 09 53');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (6, DATE '2026-01-01', '+90 530 104 88 72');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (7, DATE '2026-09-28', '+90 531 105 67 91');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (8, DATE '2026-03-26', '+90 532 106 47 10');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (9, DATE '2026-05-01', '+90 533 107 26 29');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (10, DATE '2026-01-29', '+90 534 108 05 48');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (11, DATE '2026-07-26', '+90 535 108 84 67');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (12, DATE '2026-09-01', '+90 530 109 63 86');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (13, DATE '2026-02-26', '+90 531 110 43 05');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (14, DATE '2026-10-26', '+90 532 111 22 24');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (15, DATE '2026-01-01', '+90 533 112 01 43');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (16, DATE '2026-08-29', '+90 534 112 80 62');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (17, DATE '2026-09-25', '+90 535 113 59 81');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (18, DATE '2026-05-15', '+90 530 114 39 00');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (19, DATE '2026-06-28', '+90 531 115 18 19');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (20, DATE '2026-08-26', '+90 532 115 97 38');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (21, DATE '2025-01-01', '+90 533 116 76 57');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (22, DATE '2026-02-26', '+90 534 117 55 76');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (23, DATE '2026-05-26', '+90 535 118 34 95');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (24, DATE '2026-10-15', '+90 530 119 14 14');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (25, DATE '2026-10-29', '+90 531 119 93 33');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (26, DATE '2025-12-26', '+90 532 120 72 52');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (27, DATE '2026-04-01', '+90 533 121 51 71');
INSERT INTO member (person_id, registration_date, emergency_contact_phone) VALUES (46, DATE '2026-01-29', '+90 534 136 56 32');

-- -----------------------------------------------------------------------------
-- INSTRUCTOR
-- -----------------------------------------------------------------------------
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (26, 'Laser cutting and digital fabrication', 450);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (27, 'Electronics and embedded systems', 420);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (28, 'Laser cutting', 400);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (29, 'Woodworking', 380);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (30, 'CNC machining', 500);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (31, 'Metalworking and welding', 480);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (32, '3D printing', 350);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (33, 'Textiles and sewing', 300);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (34, 'Ceramics', 320);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (35, 'Electronics', 380);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (36, 'Woodturning', 360);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (37, 'Robotics', 450);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (38, 'Resin printing and prototyping', 370);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (39, 'Welding', 470);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (40, 'Thermoforming and plastics', 340);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (41, 'Machine maintenance', 300);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (42, 'Electrical safety', 310);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (43, 'CNC and metal lathe', 490);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (44, 'Workshop safety', 280);
INSERT INTO instructor (person_id, expertise_area, hourly_rate) VALUES (45, 'Photography and product design', 330);

-- -----------------------------------------------------------------------------
-- STAFF
-- -----------------------------------------------------------------------------
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (41, 'TECHNICIAN', DATE '2021-02-01');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (42, 'TECHNICIAN', DATE '2021-09-15');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (43, 'TECHNICIAN', DATE '2020-05-04');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (44, 'TECHNICIAN', DATE '2022-01-10');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (45, 'TECHNICIAN', DATE '2023-03-01');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (46, 'FRONT_DESK', DATE '2024-06-17');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (47, 'MANAGER', DATE '2019-09-01');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (48, 'MANAGER', DATE '2022-04-11');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (49, 'FRONT_DESK', DATE '2020-10-05');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (50, 'FRONT_DESK', DATE '2023-08-21');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (51, 'FRONT_DESK', DATE '2024-02-12');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (52, 'FRONT_DESK', DATE '2021-11-29');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (53, 'FRONT_DESK', DATE '2019-12-02');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (54, 'FRONT_DESK', DATE '2025-07-07');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (55, 'TECHNICIAN', DATE '2020-01-20');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (56, 'TECHNICIAN', DATE '2022-06-06');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (57, 'TECHNICIAN', DATE '2023-01-16');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (58, 'TECHNICIAN', DATE '2021-04-26');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (59, 'TECHNICIAN', DATE '2024-09-02');
INSERT INTO staff (person_id, staff_role, hire_date) VALUES (60, 'TECHNICIAN', DATE '2020-08-17');

-- -----------------------------------------------------------------------------
-- MEMBERSHIP_TYPE
-- -----------------------------------------------------------------------------
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (1, 'Student - Monthly', 1, 300, 10, 'Discounted plan for students with a valid student ID');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (2, 'Student - Quarterly', 3, 800, 10, 'Three-month student plan');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (3, 'Student - Annual', 12, 2800, 12, 'Twelve-month student plan');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (4, 'Standard - Monthly', 1, 600, 15, 'Regular access, billed monthly');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (5, 'Standard - Quarterly', 3, 1650, 15, 'Regular access for three months');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (6, 'Standard - Semiannual', 6, 3100, 15, 'Regular access for six months');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (7, 'Standard - Annual', 12, 5800, 15, 'Regular access for a full year');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (8, 'Premium - Monthly', 1, 1000, 30, 'Extended weekly hours, billed monthly');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (9, 'Premium - Quarterly', 3, 2800, 30, 'Extended weekly hours for three months');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (10, 'Premium - Annual', 12, 10000, 40, 'Extended weekly hours for a full year');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (11, 'Senior - Monthly', 1, 350, 10, 'For members aged 60 and over');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (12, 'Senior - Annual', 12, 3300, 10, 'Annual plan for members aged 60 and over');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (13, 'Educator - Annual', 12, 4000, 20, 'For teachers preparing class projects');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (14, 'Corporate - Monthly', 1, 2500, 40, 'Company-sponsored access, billed monthly');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (15, 'Corporate - Annual', 12, 25000, 40, 'Company-sponsored access for a full year');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (16, 'Weekend - Monthly', 1, 400, 8, 'Access on Saturdays and Sundays');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (17, 'Night Owl - Monthly', 1, 450, 12, 'Access on weekday evenings');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (18, 'Startup - Quarterly', 3, 4500, 25, 'For early-stage hardware startups');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (19, 'Family - Annual', 12, 8000, 25, 'One adult member with family workshop discounts');
INSERT INTO membership_type (type_id, type_name, duration_months, price, max_weekly_hours, description) VALUES (20, 'Trial - One Month', 1, 0, 4, 'Free first month for new members');

-- -----------------------------------------------------------------------------
-- MEMBERSHIP
-- end_date = start_date + duration - 1 day (both days valid); a renewal starts
-- the day after. Member 13 cancelled a plan, 21 has only an expired one, 25 only a
-- cancelled one; future renewals (e.g. member 3 from 2027-01-15) are already paid.
-- -----------------------------------------------------------------------------
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (1, DATE '2025-03-01', DATE '2026-02-28', 5800, 'ACTIVE', 7);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (1, DATE '2026-03-01', DATE '2027-02-28', 5500, 'ACTIVE', 7);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (2, DATE '2025-09-01', DATE '2026-08-31', 2800, 'ACTIVE', 3);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (2, DATE '2026-09-01', DATE '2027-08-31', 2520, 'ACTIVE', 3);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (3, DATE '2026-01-15', DATE '2027-01-14', 10000, 'ACTIVE', 10);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (3, DATE '2027-01-15', DATE '2028-01-14', 9500, 'ACTIVE', 10);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (4, DATE '2026-06-01', DATE '2026-11-30', 3100, 'ACTIVE', 6);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (4, DATE '2026-12-01', DATE '2027-02-28', 1650, 'ACTIVE', 5);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (5, DATE '2026-07-01', DATE '2027-06-30', 4000, 'ACTIVE', 13);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (6, DATE '2026-01-01', DATE '2026-12-31', 5800, 'ACTIVE', 7);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (6, DATE '2027-01-01', DATE '2027-12-31', 5800, 'ACTIVE', 7);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (7, DATE '2026-10-01', DATE '2026-10-31', 1000, 'ACTIVE', 8);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (7, DATE '2026-11-01', DATE '2027-01-31', 2800, 'ACTIVE', 9);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (8, DATE '2026-04-01', DATE '2027-03-31', 3300, 'ACTIVE', 12);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (9, DATE '2026-05-01', DATE '2027-04-30', 25000, 'ACTIVE', 15);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (10, DATE '2026-02-01', DATE '2027-01-31', 8000, 'ACTIVE', 19);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (10, DATE '2027-02-01', DATE '2028-01-31', 8000, 'ACTIVE', 19);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (11, DATE '2026-08-01', DATE '2027-07-31', 2800, 'ACTIVE', 3);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (12, DATE '2026-09-01', DATE '2026-11-30', 4500, 'ACTIVE', 18);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (12, DATE '2026-12-01', DATE '2027-02-28', 4500, 'ACTIVE', 18);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (13, DATE '2026-03-01', DATE '2027-02-28', 5800, 'CANCELLED', 7);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (13, DATE '2026-10-01', DATE '2027-03-31', 3100, 'ACTIVE', 6);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (14, DATE '2026-11-01', DATE '2026-11-30', 0, 'ACTIVE', 20);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (14, DATE '2026-12-01', DATE '2026-12-31', 600, 'ACTIVE', 4);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (14, DATE '2027-01-01', DATE '2027-03-31', 1650, 'ACTIVE', 5);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (15, DATE '2026-01-01', DATE '2026-12-31', 10000, 'ACTIVE', 10);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (15, DATE '2027-01-01', DATE '2027-12-31', 10000, 'ACTIVE', 10);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (16, DATE '2026-09-01', DATE '2026-09-30', 400, 'ACTIVE', 16);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (16, DATE '2026-10-01', DATE '2026-10-31', 400, 'ACTIVE', 16);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (16, DATE '2026-11-01', DATE '2026-11-30', 400, 'ACTIVE', 16);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (16, DATE '2026-12-01', DATE '2026-12-31', 400, 'ACTIVE', 16);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (17, DATE '2026-10-01', DATE '2026-10-31', 450, 'ACTIVE', 17);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (17, DATE '2026-12-01', DATE '2026-12-31', 450, 'ACTIVE', 17);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (18, DATE '2026-05-15', DATE '2026-08-14', 800, 'ACTIVE', 2);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (18, DATE '2026-08-15', DATE '2026-11-14', 800, 'ACTIVE', 2);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (18, DATE '2026-11-15', DATE '2027-02-14', 800, 'ACTIVE', 2);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (19, DATE '2026-07-01', DATE '2026-12-31', 3100, 'ACTIVE', 6);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (20, DATE '2026-09-01', DATE '2026-09-30', 300, 'ACTIVE', 1);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (20, DATE '2026-10-01', DATE '2026-10-31', 300, 'ACTIVE', 1);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (21, DATE '2025-01-01', DATE '2025-12-31', 5800, 'ACTIVE', 7);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (22, DATE '2026-03-01', DATE '2027-02-28', 9000, 'ACTIVE', 10);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (23, DATE '2026-06-01', DATE '2027-05-31', 5800, 'ACTIVE', 7);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (24, DATE '2026-10-15', DATE '2026-11-14', 600, 'ACTIVE', 4);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (25, DATE '2026-11-01', DATE '2026-11-30', 300, 'CANCELLED', 1);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (26, DATE '2026-01-01', DATE '2026-12-31', 4000, 'ACTIVE', 13);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (27, DATE '2026-04-01', DATE '2027-03-31', 4000, 'ACTIVE', 13);
INSERT INTO membership (member_id, start_date, end_date, amount_paid, status, type_id) VALUES (46, DATE '2026-02-01', DATE '2027-01-31', 5220, 'ACTIVE', 7);

-- -----------------------------------------------------------------------------
-- ROOM
-- Main Storage and Server Room are never bookable; Paint Booth is in maintenance
-- (open incident 11); Recording Booth is closed.
-- -----------------------------------------------------------------------------
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (1, 'Woodshop', 0, 12, 'WORKSHOP', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (2, 'Metal Shop', 0, 8, 'WORKSHOP', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (3, 'Electronics Lab', 1, 16, 'LAB', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (4, '3D Printing Room', 1, 10, 'LAB', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (5, 'Laser Room', 1, 6, 'LAB', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (6, 'Textile Studio', 2, 10, 'STUDIO', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (7, 'CNC Bay', 0, 6, 'WORKSHOP', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (8, 'Meeting Room A', 2, 8, 'MEETING', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (9, 'Meeting Room B', 2, 6, 'MEETING', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (10, 'Classroom 1', 1, 24, 'CLASSROOM', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (11, 'Classroom 2', 1, 20, 'CLASSROOM', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (12, 'Ceramics Studio', 0, 10, 'STUDIO', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (13, 'Welding Bay', -1, 4, 'WORKSHOP', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (14, 'Paint Booth', -1, 3, 'WORKSHOP', TRUE, 'IN_MAINTENANCE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (15, 'Photo Studio', 2, 6, 'STUDIO', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (16, 'Recording Booth', 2, 3, 'STUDIO', TRUE, 'CLOSED');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (17, 'Robotics Lab', 1, 14, 'LAB', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (18, 'Main Storage', -1, 2, 'STORAGE', FALSE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (19, 'Event Hall', 0, 60, 'HALL', TRUE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (20, 'Server Room', -1, 1, 'TECHNICAL', FALSE, 'AVAILABLE');
INSERT INTO room (room_id, room_name, floor, capacity, room_type, is_bookable, status) VALUES (21, 'Jewelry Bench Room', 2, 6, 'STUDIO', TRUE, 'AVAILABLE');

-- -----------------------------------------------------------------------------
-- MACHINE_TYPE
-- -----------------------------------------------------------------------------
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (1, 'Laser Cutter', 'CO2 laser cutters for wood, acrylic and leather', TRUE, 12);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (2, 'FDM 3D Printer', 'Filament 3D printers', FALSE, 24);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (3, 'Resin 3D Printer', 'SLA/MSLA printers using photopolymer resin', TRUE, 12);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (4, 'CNC Router', 'Large-format routers for sheet material', TRUE, 12);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (5, 'CNC Mill', 'Benchtop CNC milling machines for metal', TRUE, 12);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (6, 'Metal Lathe', 'Manual lathes for metal turning', TRUE, 12);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (7, 'Wood Lathe', 'Lathes for woodturning', TRUE, 12);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (8, 'Table Saw', 'Cabinet table saws', TRUE, 12);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (9, 'Band Saw', 'Vertical band saws', TRUE, 24);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (10, 'Drill Press', 'Floor-standing drill presses', FALSE, 24);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (11, 'Soldering Station', 'Temperature-controlled soldering stations', FALSE, 24);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (12, 'Oscilloscope', 'Digital storage oscilloscopes', FALSE, 36);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (13, 'Vinyl Cutter', 'Cutting plotters for vinyl and paper', FALSE, 24);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (14, 'Sewing Machine', 'Domestic and semi-industrial sewing machines', FALSE, 36);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (15, 'Embroidery Machine', 'Computerised embroidery machines', FALSE, 24);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (16, 'MIG Welder', 'Wire-feed MIG welders', TRUE, 12);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (17, 'TIG Welder', 'AC/DC TIG welders', TRUE, 12);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (18, 'Pottery Wheel', 'Electric pottery wheels', FALSE, 36);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (19, 'Ceramic Kiln', 'Electric kilns up to 1300 C', TRUE, 24);
INSERT INTO machine_type (machine_type_id, type_name, description, requires_certification, cert_validity_months) VALUES (20, 'Vacuum Former', 'Thermoforming machines for plastic sheet', TRUE, 12);

-- -----------------------------------------------------------------------------
-- MACHINE
-- Laser B (2) is OUT_OF_ORDER after the CRITICAL incident 17 (BR-14); the Bambu printer (5)
-- is IN_MAINTENANCE (incident 19); 19 and 25 are RETIRED, 25 was donated (no purchase date).
-- -----------------------------------------------------------------------------
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (1, 'EPL-FP32-10441', 'Epilog', 'Fusion Pro 32', DATE '2023-02-14', 'AVAILABLE', 1, 5);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (2, 'TRO-S300-77812', 'Trotec', 'Speedy 300', DATE '2021-06-03', 'OUT_OF_ORDER', 1, 5);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (3, 'PRU-MK4-30117', 'Prusa', 'MK4', DATE '2024-03-20', 'AVAILABLE', 2, 4);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (4, 'PRU-MK4-30118', 'Prusa', 'MK4', DATE '2024-03-20', 'AVAILABLE', 2, 4);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (5, 'BBL-X1C-55120', 'Bambu Lab', 'X1 Carbon', DATE '2025-01-09', 'IN_MAINTENANCE', 2, 4);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (6, 'FL-F3P-88305', 'Formlabs', 'Form 3+', DATE '2023-09-11', 'AVAILABLE', 3, 4);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (7, 'SB-DMX-24017', 'ShopBot', 'Desktop MAX', DATE '2022-05-16', 'AVAILABLE', 4, 7);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (8, 'TM-P440-61530', 'Tormach', 'PCNC 440', DATE '2022-11-28', 'AVAILABLE', 5, 7);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (9, 'OPT-D240-11962', 'Optimum', 'D 240x500', DATE '2021-03-08', 'AVAILABLE', 6, 2);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (10, 'RP-DML320-4410', 'Record Power', 'DML320', DATE '2020-10-19', 'AVAILABLE', 7, 1);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (11, 'SS-PCS3-90833', 'SawStop', 'PCS 3HP', DATE '2021-01-25', 'AVAILABLE', 8, 1);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (12, 'JET-JWBS14-2271', 'Jet', 'JWBS-14', DATE '2020-10-19', 'AVAILABLE', 9, 1);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (13, 'BSH-PBD40-6650', 'Bosch', 'PBD 40', DATE '2022-02-07', 'AVAILABLE', 10, 1);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (14, 'WEL-WE1010-0091', 'Weller', 'WE1010', DATE '2023-04-03', 'AVAILABLE', 11, 3);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (15, 'WEL-WE1010-0092', 'Weller', 'WE1010', DATE '2023-04-03', 'AVAILABLE', 11, 3);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (16, 'RIG-DS1054Z-773', 'Rigol', 'DS1054Z', DATE '2022-08-22', 'AVAILABLE', 12, 3);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (17, 'CRI-MK3-40552', 'Cricut', 'Maker 3', DATE '2024-05-13', 'AVAILABLE', 13, 6);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (18, 'BRO-INV-12007', 'Brother', 'Innov-is F580', DATE '2023-07-31', 'AVAILABLE', 14, 6);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (19, 'BRO-PR680W-338', 'Brother', 'PR680W', DATE '2019-11-04', 'RETIRED', 15, 6);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (20, 'LIN-210MP-5821', 'Lincoln Electric', 'POWER MIG 210 MP', DATE '2021-09-13', 'AVAILABLE', 16, 13);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (21, 'MIL-DYN210-1146', 'Miller', 'Dynasty 210', DATE '2022-03-21', 'AVAILABLE', 17, 13);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (22, 'SHI-VLW-70264', 'Shimpo', 'VL-Whisper', DATE '2023-10-02', 'AVAILABLE', 18, 12);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (23, 'SKU-KM1027-913', 'Skutt', 'KM-1027', DATE '2022-12-12', 'AVAILABLE', 19, 12);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (24, 'FMX-300XQ-2058', 'Formech', '300XQ', DATE '2024-01-29', 'AVAILABLE', 20, 17);
INSERT INTO machine (machine_id, serial_no, brand, model, purchase_date, status, machine_type_id, room_id) VALUES (25, 'PRU-MK3S-08871', 'Prusa', 'MK3S', NULL, 'RETIRED', 2, 4);

-- -----------------------------------------------------------------------------
-- WORKSHOP
-- Training workshops cover a machine type; 13, 14, 15 and 19 are general (no type).
-- -----------------------------------------------------------------------------
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (1, 'Laser Cutter Safety (Spring)', 'Safe operation, materials and fire prevention for laser cutters', TIMESTAMP '2026-03-10 18:00:00', TIMESTAMP '2026-03-10 21:00:00', 6, 250, 'COMPLETED', 5, 1);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (2, 'Laser Cutter Safety (Autumn)', 'Safe operation, materials and fire prevention for laser cutters', TIMESTAMP '2026-09-15 18:00:00', TIMESTAMP '2026-09-15 21:00:00', 6, 250, 'COMPLETED', 5, 1);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (3, 'Intro to CNC Routing', 'CAM basics, work holding and safe operation of the CNC router', TIMESTAMP '2026-04-18 10:00:00', TIMESTAMP '2026-04-18 16:00:00', 6, 400, 'COMPLETED', 7, 4);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (4, 'Table Saw Fundamentals', 'Rip and cross cuts, kickback prevention, push sticks', TIMESTAMP '2026-05-09 10:00:00', TIMESTAMP '2026-05-09 13:00:00', 8, 150, 'COMPLETED', 1, 8);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (5, 'Resin Printing Basics', 'Resin handling, curing and post-processing', TIMESTAMP '2026-06-06 13:00:00', TIMESTAMP '2026-06-06 16:00:00', 8, 200, 'COMPLETED', 4, 3);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (6, 'MIG Welding Safety', 'PPE, ventilation and basic MIG welding', TIMESTAMP '2026-07-11 09:00:00', TIMESTAMP '2026-07-11 13:00:00', 4, 350, 'COMPLETED', 13, 16);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (7, 'Woodturning Basics', 'Spindle and bowl turning on the wood lathe', TIMESTAMP '2026-08-22 10:00:00', TIMESTAMP '2026-08-22 14:00:00', 6, 180, 'COMPLETED', 1, 7);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (8, 'Kiln Firing Safety', 'Loading, firing schedules and safe use of the electric kiln', TIMESTAMP '2026-10-03 10:00:00', TIMESTAMP '2026-10-03 13:00:00', 8, 120, 'COMPLETED', 12, 19);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (9, 'Vacuum Forming Workshop', 'Making moulds and thermoforming plastic sheet', TIMESTAMP '2026-10-24 13:00:00', TIMESTAMP '2026-10-24 17:00:00', 10, 150, 'COMPLETED', 17, 20);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (10, 'Metal Lathe Fundamentals', 'Facing, turning and threading on the metal lathe', TIMESTAMP '2026-11-07 09:00:00', TIMESTAMP '2026-11-07 13:00:00', 6, 300, 'COMPLETED', 2, 6);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (11, 'Electronics Soldering 101', 'Through-hole and SMD soldering', TIMESTAMP '2026-09-26 10:00:00', TIMESTAMP '2026-09-26 13:00:00', 12, 0, 'COMPLETED', 3, 11);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (12, 'Sewing Machine Basics', 'Threading, stitches and a first tote bag', TIMESTAMP '2026-10-17 10:00:00', TIMESTAMP '2026-10-17 12:00:00', 8, 80, 'COMPLETED', 6, 14);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (13, 'Intro to Arduino', 'Microcontrollers, sensors and a first project', TIMESTAMP '2026-11-14 14:00:00', TIMESTAMP '2026-11-14 17:00:00', 20, 100, 'COMPLETED', 11, NULL);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (14, 'Workshop Safety Orientation', 'General safety rules for all makerspace areas', TIMESTAMP '2026-12-05 10:00:00', TIMESTAMP '2026-12-05 12:00:00', 24, 0, 'COMPLETED', 10, NULL);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (15, 'Photography for Makers', 'Lighting and photographing finished projects', TIMESTAMP '2026-11-28 13:00:00', TIMESTAMP '2026-11-28 16:00:00', 6, 90, 'CANCELLED', 15, NULL);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (16, 'Laser Cutter Safety (Winter)', 'Safe operation, materials and fire prevention for laser cutters', TIMESTAMP '2027-01-19 18:00:00', TIMESTAMP '2027-01-19 21:00:00', 6, 250, 'SCHEDULED', 5, 1);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (17, 'CNC Mill Introduction', 'Setting up and running a CNC mill job', TIMESTAMP '2027-01-23 09:00:00', TIMESTAMP '2027-01-23 14:00:00', 5, 450, 'SCHEDULED', 7, 5);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (18, 'TIG Welding Basics', 'Torch control and filler technique for TIG', TIMESTAMP '2027-02-06 09:00:00', TIMESTAMP '2027-02-06 13:00:00', 4, 380, 'SCHEDULED', 13, 17);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (19, 'Robotics Club Kickoff', 'Team formation and project planning for the robotics club', TIMESTAMP '2027-01-16 10:00:00', TIMESTAMP '2027-01-16 13:00:00', 14, 0, 'SCHEDULED', 17, NULL);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (20, 'Pottery Wheel Throwing', 'Centering, pulling and trimming on the wheel', TIMESTAMP '2027-01-30 10:00:00', TIMESTAMP '2027-01-30 13:00:00', 8, 160, 'SCHEDULED', 12, 18);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (21, '3D Printing for Beginners', 'Slicing, printing and finishing FDM parts', TIMESTAMP '2027-02-20 10:00:00', TIMESTAMP '2027-02-20 13:00:00', 8, 120, 'SCHEDULED', 4, 2);
INSERT INTO workshop (workshop_id, title, description, start_time, end_time, capacity, fee, status, room_id, machine_type_id) VALUES (22, 'Laser Cutter Safety (2025)', 'Safe operation, materials and fire prevention for laser cutters', TIMESTAMP '2025-03-18 18:00:00', TIMESTAMP '2025-03-18 21:00:00', 6, 220, 'COMPLETED', 5, 1);

-- -----------------------------------------------------------------------------
-- WORKSHOP_INSTRUCTOR
-- Exactly one LEAD per workshop (BR-12).
-- -----------------------------------------------------------------------------
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (1, 28, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (1, 26, 'ASSISTANT');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (2, 26, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (2, 28, 'ASSISTANT');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (3, 30, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (3, 43, 'ASSISTANT');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (4, 29, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (4, 44, 'ASSISTANT');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (5, 38, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (6, 31, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (6, 39, 'ASSISTANT');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (7, 36, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (8, 34, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9, 40, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (9, 37, 'ASSISTANT');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (10, 43, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (10, 31, 'ASSISTANT');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (11, 35, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (11, 27, 'ASSISTANT');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (12, 33, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (13, 27, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (13, 42, 'ASSISTANT');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (14, 44, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (15, 45, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (16, 28, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (17, 43, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (17, 30, 'ASSISTANT');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (18, 39, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (19, 37, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (19, 27, 'ASSISTANT');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (19, 35, 'ASSISTANT');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (20, 34, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (21, 32, 'LEAD');
INSERT INTO workshop_instructor (workshop_id, instructor_id, role) VALUES (22, 28, 'LEAD');

-- -----------------------------------------------------------------------------
-- WORKSHOP_REGISTRATION
-- Workshop 15 was cancelled, so its registrations are CANCELLED (BR-23).
-- -----------------------------------------------------------------------------
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (1, 1, DATE '2026-03-01', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (1, 3, DATE '2026-03-05', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (1, 6, DATE '2026-03-04', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (1, 15, DATE '2026-02-18', 'NO_SHOW');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (1, 22, DATE '2026-03-03', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (2, 9, DATE '2026-08-31', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (2, 11, DATE '2026-09-04', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (2, 12, DATE '2026-08-27', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (2, 2, DATE '2026-09-09', 'NO_SHOW');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (2, 19, DATE '2026-09-06', 'CANCELLED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (3, 1, DATE '2026-04-09', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (3, 15, DATE '2026-04-04', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (3, 22, DATE '2026-03-31', 'NO_SHOW');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (3, 6, DATE '2026-04-09', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (4, 1, DATE '2026-04-30', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (4, 2, DATE '2026-04-22', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (4, 6, DATE '2026-05-03', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (4, 8, DATE '2026-04-20', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (4, 10, DATE '2026-04-24', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (4, 3, DATE '2026-04-22', 'NO_SHOW');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (5, 3, DATE '2026-05-18', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (5, 10, DATE '2026-05-31', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (5, 23, DATE '2026-05-31', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (6, 5, DATE '2026-06-29', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (6, 9, DATE '2026-06-23', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (6, 15, DATE '2026-06-24', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (6, 19, DATE '2026-07-05', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (7, 8, DATE '2026-08-12', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (7, 19, DATE '2026-08-05', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (7, 23, DATE '2026-08-16', 'NO_SHOW');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (7, 18, DATE '2026-08-04', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (8, 12, DATE '2026-09-20', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (8, 7, DATE '2026-09-25', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (8, 16, DATE '2026-09-28', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (8, 20, DATE '2026-09-22', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (9, 22, DATE '2026-10-12', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (9, 11, DATE '2026-10-13', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (9, 24, DATE '2026-10-13', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (9, 17, DATE '2026-10-11', 'NO_SHOW');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (10, 9, DATE '2026-10-23', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (10, 5, DATE '2026-10-23', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (10, 1, DATE '2026-10-23', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (11, 20, DATE '2026-09-07', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (11, 2, DATE '2026-09-09', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (11, 4, DATE '2026-09-13', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (11, 16, DATE '2026-09-18', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (11, 12, DATE '2026-09-18', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (12, 4, DATE '2026-10-10', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (12, 17, DATE '2026-10-10', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (12, 7, DATE '2026-10-06', 'NO_SHOW');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (13, 14, DATE '2026-11-08', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (13, 2, DATE '2026-10-28', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (13, 3, DATE '2026-11-06', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (13, 11, DATE '2026-10-28', 'NO_SHOW');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (13, 18, DATE '2026-11-10', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (14, 14, DATE '2026-11-29', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (14, 16, DATE '2026-11-16', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (14, 17, DATE '2026-11-25', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (14, 1, DATE '2026-11-17', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (14, 13, DATE '2026-11-22', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (15, 5, DATE '2026-11-16', 'CANCELLED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (15, 8, DATE '2026-11-15', 'CANCELLED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (16, 2, DATE '2026-12-12', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (16, 4, DATE '2026-12-09', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (16, 13, DATE '2026-12-09', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (16, 14, DATE '2026-12-07', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (16, 7, DATE '2026-12-13', 'CANCELLED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (17, 1, DATE '2026-12-13', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (17, 9, DATE '2026-12-14', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (17, 15, DATE '2026-12-07', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (17, 22, DATE '2026-12-09', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (18, 5, DATE '2026-12-09', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (18, 11, DATE '2026-12-12', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (18, 15, DATE '2026-12-07', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (18, 3, DATE '2026-12-08', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (19, 6, DATE '2026-12-08', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (19, 10, DATE '2026-12-13', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (19, 12, DATE '2026-12-10', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (19, 22, DATE '2026-12-09', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (19, 23, DATE '2026-12-07', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (20, 8, DATE '2026-12-06', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (20, 23, DATE '2026-12-10', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (20, 6, DATE '2026-12-06', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (21, 10, DATE '2026-12-14', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (21, 1, DATE '2026-12-12', 'REGISTERED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (22, 1, DATE '2025-03-09', 'ATTENDED');
INSERT INTO workshop_registration (workshop_id, member_id, registration_date, attendance_status) VALUES (22, 21, DATE '2025-03-08', 'ATTENDED');

-- -----------------------------------------------------------------------------
-- CERTIFICATION
-- expiry_date = issue_date + cert_validity_months (BR-8). Each one follows a
-- COMPLETED workshop of that machine type that the member ATTENDED, issued by one of its
-- instructors (BR-19). Certs 1-2 (2025) have expired; cert 3 is member 1's renewal.
-- Cert 23 (member 19, MIG) was REVOKED after incident 16.
-- -----------------------------------------------------------------------------
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (1, DATE '2025-03-19', DATE '2026-03-19', 'ACTIVE', 1, 1, 28);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (2, DATE '2025-03-19', DATE '2026-03-19', 'ACTIVE', 21, 1, 28);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (3, DATE '2026-03-20', DATE '2027-03-20', 'ACTIVE', 1, 1, 28);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (4, DATE '2026-03-11', DATE '2027-03-11', 'ACTIVE', 3, 1, 28);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (5, DATE '2026-03-11', DATE '2027-03-11', 'ACTIVE', 6, 1, 26);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (6, DATE '2026-03-11', DATE '2027-03-11', 'ACTIVE', 22, 1, 26);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (7, DATE '2026-09-16', DATE '2027-09-16', 'ACTIVE', 9, 1, 26);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (8, DATE '2026-09-16', DATE '2027-09-16', 'ACTIVE', 11, 1, 26);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (9, DATE '2026-09-16', DATE '2027-09-16', 'ACTIVE', 12, 1, 28);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (10, DATE '2026-04-20', DATE '2027-04-20', 'ACTIVE', 1, 4, 30);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (11, DATE '2026-04-20', DATE '2027-04-20', 'ACTIVE', 15, 4, 43);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (12, DATE '2026-04-20', DATE '2027-04-20', 'ACTIVE', 6, 4, 30);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (13, DATE '2026-05-11', DATE '2027-05-11', 'ACTIVE', 2, 8, 29);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (14, DATE '2026-05-11', DATE '2027-05-11', 'ACTIVE', 6, 8, 29);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (15, DATE '2026-05-11', DATE '2027-05-11', 'ACTIVE', 8, 8, 44);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (16, DATE '2026-05-11', DATE '2027-05-11', 'ACTIVE', 10, 8, 44);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (17, DATE '2026-06-08', DATE '2027-06-08', 'ACTIVE', 3, 3, 38);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (18, DATE '2026-06-08', DATE '2027-06-08', 'ACTIVE', 10, 3, 38);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (19, DATE '2026-06-08', DATE '2027-06-08', 'ACTIVE', 23, 3, 38);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (20, DATE '2026-07-13', DATE '2027-07-13', 'ACTIVE', 5, 16, 31);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (21, DATE '2026-07-13', DATE '2027-07-13', 'ACTIVE', 9, 16, 39);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (22, DATE '2026-07-13', DATE '2027-07-13', 'ACTIVE', 15, 16, 31);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (23, DATE '2026-07-13', DATE '2027-07-13', 'REVOKED', 19, 16, 39);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (24, DATE '2026-08-24', DATE '2027-08-24', 'ACTIVE', 8, 7, 36);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (25, DATE '2026-08-24', DATE '2027-08-24', 'ACTIVE', 19, 7, 36);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (26, DATE '2026-08-24', DATE '2027-08-24', 'ACTIVE', 18, 7, 36);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (27, DATE '2026-10-05', DATE '2028-10-05', 'ACTIVE', 12, 19, 34);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (28, DATE '2026-10-05', DATE '2028-10-05', 'ACTIVE', 7, 19, 34);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (29, DATE '2026-10-05', DATE '2028-10-05', 'ACTIVE', 16, 19, 34);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (30, DATE '2026-10-26', DATE '2027-10-26', 'ACTIVE', 22, 20, 40);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (31, DATE '2026-10-26', DATE '2027-10-26', 'ACTIVE', 11, 20, 40);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (32, DATE '2026-11-09', DATE '2027-11-09', 'ACTIVE', 9, 6, 43);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (33, DATE '2026-11-09', DATE '2027-11-09', 'ACTIVE', 5, 6, 43);
INSERT INTO certification (cert_id, issue_date, expiry_date, status, member_id, machine_type_id, issued_by) VALUES (34, DATE '2026-11-09', DATE '2027-11-09', 'ACTIVE', 1, 6, 31);

-- -----------------------------------------------------------------------------
-- RESERVATION
-- Reservation 31 was cancelled by BR-16 when member 19's MIG certification was revoked.
-- -----------------------------------------------------------------------------
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (1, 'MACHINE', TIMESTAMP '2026-09-08 14:00:00', TIMESTAMP '2026-09-08 16:00:00', 'COMPLETED', TIMESTAMP '2026-09-04 11:47:00', 'Engraved wooden coasters', 1, NULL, NULL, 1);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (2, 'MACHINE', TIMESTAMP '2026-09-08 16:00:00', TIMESTAMP '2026-09-08 18:00:00', 'COMPLETED', TIMESTAMP '2026-09-03 13:34:00', 'Acrylic shop sign', 3, NULL, NULL, 1);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (3, 'MACHINE', TIMESTAMP '2026-09-08 14:00:00', TIMESTAMP '2026-09-08 16:00:00', 'COMPLETED', TIMESTAMP '2026-09-02 11:21:00', 'Plywood box joints', 6, NULL, NULL, 2);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (4, 'MACHINE', TIMESTAMP '2026-09-12 10:00:00', TIMESTAMP '2026-09-12 13:00:00', 'COMPLETED', TIMESTAMP '2026-09-05 07:08:00', 'Bookshelf side panels', 1, NULL, NULL, 7);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (5, 'MACHINE', TIMESTAMP '2026-09-19 10:00:00', TIMESTAMP '2026-09-19 12:00:00', 'NO_SHOW', TIMESTAMP '2026-09-11 07:55:00', 'Cutting stock for a desk', 2, NULL, NULL, 11);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (6, 'ROOM', TIMESTAMP '2026-09-22 09:00:00', TIMESTAMP '2026-09-22 11:00:00', 'COMPLETED', TIMESTAMP '2026-09-13 06:42:00', 'Startup team meeting', 9, 8, 6, NULL);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (7, 'MACHINE', TIMESTAMP '2026-10-02 10:00:00', TIMESTAMP '2026-10-02 13:00:00', 'COMPLETED', TIMESTAMP '2026-09-22 07:29:00', 'Drone frame parts', 4, NULL, NULL, 3);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (8, 'MACHINE', TIMESTAMP '2026-10-02 14:00:00', TIMESTAMP '2026-10-02 17:00:00', 'COMPLETED', TIMESTAMP '2026-09-21 11:16:00', 'School science project', 20, NULL, NULL, 3);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (9, 'MACHINE', TIMESTAMP '2026-10-10 13:00:00', TIMESTAMP '2026-10-10 15:00:00', 'COMPLETED', TIMESTAMP '2026-10-07 10:03:00', 'Miniature figures', 10, NULL, NULL, 6);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (10, 'MACHINE', TIMESTAMP '2026-10-17 09:00:00', TIMESTAMP '2026-10-17 11:00:00', 'COMPLETED', TIMESTAMP '2026-10-13 06:50:00', 'Garden gate repair', 5, NULL, NULL, 20);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (11, 'ROOM', TIMESTAMP '2026-10-20 18:00:00', TIMESTAMP '2026-10-20 20:00:00', 'COMPLETED', TIMESTAMP '2026-10-15 15:37:00', 'Book club maker night', 13, 10, 15, NULL);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (12, 'MACHINE', TIMESTAMP '2026-10-21 17:00:00', TIMESTAMP '2026-10-21 19:00:00', 'CANCELLED', TIMESTAMP '2026-10-15 14:24:00', 'Sensor board prototype', 12, NULL, NULL, 14);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (13, 'MACHINE', TIMESTAMP '2026-10-24 10:00:00', TIMESTAMP '2026-10-24 13:00:00', 'COMPLETED', TIMESTAMP '2026-10-17 07:11:00', 'Turned wooden bowls', 8, NULL, NULL, 10);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (14, 'MACHINE', TIMESTAMP '2026-11-03 18:00:00', TIMESTAMP '2026-11-03 20:00:00', 'COMPLETED', TIMESTAMP '2026-10-26 15:58:00', 'Product packaging inserts', 9, NULL, NULL, 2);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (15, 'MACHINE', TIMESTAMP '2026-11-06 09:00:00', TIMESTAMP '2026-11-06 13:00:00', 'COMPLETED', TIMESTAMP '2026-10-28 06:45:00', 'Bisque firing', 12, NULL, NULL, 23);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (16, 'MACHINE', TIMESTAMP '2026-11-10 14:00:00', TIMESTAMP '2026-11-10 16:00:00', 'NO_SHOW', TIMESTAMP '2026-10-31 11:32:00', 'Cosplay armour moulds', 22, NULL, NULL, 24);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (17, 'ROOM', TIMESTAMP '2026-11-12 18:00:00', TIMESTAMP '2026-11-12 19:30:00', 'COMPLETED', TIMESTAMP '2026-11-01 15:19:00', 'Student team project', 18, 9, 4, NULL);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (18, 'MACHINE', TIMESTAMP '2026-11-20 09:00:00', TIMESTAMP '2026-11-20 12:00:00', 'COMPLETED', TIMESTAMP '2026-11-17 06:06:00', 'Metal planter boxes', 19, NULL, NULL, 20);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (19, 'MACHINE', TIMESTAMP '2026-11-25 15:00:00', TIMESTAMP '2026-11-25 17:00:00', 'COMPLETED', TIMESTAMP '2026-11-21 12:53:00', 'Cosplay armour details', 22, NULL, NULL, 2);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (20, 'ROOM', TIMESTAMP '2026-11-28 10:00:00', TIMESTAMP '2026-11-28 16:00:00', 'COMPLETED', TIMESTAMP '2026-11-23 07:40:00', 'Monthly maker meetup', 15, 19, 45, NULL);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (21, 'MACHINE', TIMESTAMP '2026-11-30 10:00:00', TIMESTAMP '2026-11-30 12:00:00', 'COMPLETED', TIMESTAMP '2026-11-24 07:27:00', 'Shaft adapters', 9, NULL, NULL, 9);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (22, 'MACHINE', TIMESTAMP '2026-12-01 14:00:00', TIMESTAMP '2026-12-01 16:00:00', 'CANCELLED', TIMESTAMP '2026-11-24 11:14:00', 'Puzzle box', 6, NULL, NULL, 1);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (23, 'MACHINE', TIMESTAMP '2026-12-03 18:00:00', TIMESTAMP '2026-12-03 20:00:00', 'COMPLETED', TIMESTAMP '2026-11-25 15:01:00', 'Stickers for a bake sale', 17, NULL, NULL, 17);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (24, 'ROOM', TIMESTAMP '2026-12-06 10:00:00', TIMESTAMP '2026-12-06 14:00:00', 'COMPLETED', TIMESTAMP '2026-11-27 07:48:00', 'Glazing session with friends', 16, 12, 3, NULL);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (25, 'MACHINE', TIMESTAMP '2026-12-08 17:00:00', TIMESTAMP '2026-12-08 19:00:00', 'NO_SHOW', TIMESTAMP '2026-11-28 14:35:00', 'Debugging an audio amplifier', 14, NULL, NULL, 16);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (26, 'MACHINE', TIMESTAMP '2026-12-10 10:00:00', TIMESTAMP '2026-12-10 12:00:00', 'COMPLETED', TIMESTAMP '2026-11-29 07:22:00', 'Acrylic earrings', 3, NULL, NULL, 1);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (27, 'MACHINE', TIMESTAMP '2026-12-16 14:00:00', TIMESTAMP '2026-12-16 16:00:00', 'CONFIRMED', TIMESTAMP '2026-12-13 11:09:00', 'Christmas ornaments', 1, NULL, NULL, 1);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (28, 'MACHINE', TIMESTAMP '2026-12-16 16:00:00', TIMESTAMP '2026-12-16 18:00:00', 'CONFIRMED', TIMESTAMP '2026-12-12 13:56:00', 'Cosplay armour details', 22, NULL, NULL, 1);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (29, 'MACHINE', TIMESTAMP '2026-12-17 10:00:00', TIMESTAMP '2026-12-17 13:00:00', 'CONFIRMED', TIMESTAMP '2026-12-12 07:43:00', 'Sign blanks', 15, NULL, NULL, 7);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (30, 'ROOM', TIMESTAMP '2026-12-18 09:00:00', TIMESTAMP '2026-12-18 11:00:00', 'CONFIRMED', TIMESTAMP '2026-12-12 06:30:00', 'Investor demo rehearsal', 9, 8, 5, NULL);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (31, 'MACHINE', TIMESTAMP '2026-12-19 09:00:00', TIMESTAMP '2026-12-19 11:00:00', 'CANCELLED', TIMESTAMP '2026-11-15 10:40:00', 'Metal planter boxes', 19, NULL, NULL, 20);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (32, 'MACHINE', TIMESTAMP '2026-12-21 10:00:00', TIMESTAMP '2026-12-21 14:00:00', 'CONFIRMED', TIMESTAMP '2026-12-13 07:04:00', 'Enclosure for amplifier', 14, NULL, NULL, 3);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (33, 'MACHINE', TIMESTAMP '2027-01-05 10:00:00', TIMESTAMP '2027-01-05 12:00:00', 'CONFIRMED', TIMESTAMP '2026-12-13 18:21:00', 'Jewellery masters', 3, NULL, NULL, 6);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (34, 'MACHINE', TIMESTAMP '2027-01-07 10:00:00', TIMESTAMP '2027-01-07 12:00:00', 'CONFIRMED', TIMESTAMP '2026-12-13 18:38:00', 'Workbench top', 6, NULL, NULL, 11);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (35, 'MACHINE', TIMESTAMP '2027-01-08 17:00:00', TIMESTAMP '2027-01-08 19:00:00', 'CONFIRMED', TIMESTAMP '2026-12-13 18:55:00', 'Workshop kit preparation', 27, NULL, NULL, 14);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (36, 'MACHINE', TIMESTAMP '2027-01-09 10:00:00', TIMESTAMP '2027-01-09 12:00:00', 'CANCELLED', TIMESTAMP '2026-12-13 19:12:00', 'Pen blanks', 18, NULL, NULL, 10);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (37, 'ROOM', TIMESTAMP '2027-01-12 18:00:00', TIMESTAMP '2027-01-12 20:00:00', 'CONFIRMED', TIMESTAMP '2026-12-13 19:29:00', 'Book club maker night', 13, 10, 20, NULL);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (38, 'ROOM', TIMESTAMP '2027-01-13 12:00:00', TIMESTAMP '2027-01-13 13:00:00', 'CONFIRMED', TIMESTAMP '2026-12-13 19:46:00', 'Volunteer schedule planning', 46, 9, 2, NULL);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (39, 'MACHINE', TIMESTAMP '2027-01-14 09:00:00', TIMESTAMP '2027-01-14 13:00:00', 'CONFIRMED', TIMESTAMP '2026-12-13 20:03:00', 'Glaze firing', 7, NULL, NULL, 23);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (40, 'ROOM', TIMESTAMP '2027-01-16 14:00:00', TIMESTAMP '2027-01-16 17:00:00', 'CONFIRMED', TIMESTAMP '2026-12-13 20:20:00', 'Robotics team build session', 23, 17, 8, NULL);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (41, 'MACHINE', TIMESTAMP '2027-01-20 10:00:00', TIMESTAMP '2027-01-20 12:00:00', 'CONFIRMED', TIMESTAMP '2026-12-13 20:37:00', 'Bushings for a bicycle', 5, NULL, NULL, 9);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (42, 'MACHINE', TIMESTAMP '2027-01-21 14:00:00', TIMESTAMP '2027-01-21 16:00:00', 'CONFIRMED', TIMESTAMP '2026-12-13 20:54:00', 'Chocolate moulds', 11, NULL, NULL, 24);
INSERT INTO reservation (reservation_id, reservation_type, start_time, end_time, status, created_at, purpose, member_id, room_id, attendee_count, machine_id) VALUES (43, 'MACHINE', TIMESTAMP '2027-02-03 10:00:00', TIMESTAMP '2027-02-03 13:00:00', 'CONFIRMED', TIMESTAMP '2026-12-13 21:11:00', 'Phone stand prototypes', 2, NULL, NULL, 4);

-- -----------------------------------------------------------------------------
-- INCIDENT
-- Every incident involves a member, a room or a machine (BR-13).
-- -----------------------------------------------------------------------------
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (1, TIMESTAMP '2026-03-10 20:15:00', 'Small flare-up on the honeycomb bed during the laser safety workshop demo', 'LOW', 'RESOLVED', 'Bed cleaned and exhaust filter replaced', TIMESTAMP '2026-03-11 10:00:00', 41, 5);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (2, TIMESTAMP '2026-04-18 11:30:00', 'A chip thrown by the CNC router spindle hit a member on the arm', 'MEDIUM', 'RESOLVED', 'First aid applied; spindle guard reinstalled', TIMESTAMP '2026-04-18 15:00:00', 43, 7);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (3, TIMESTAMP '2026-05-09 12:10:00', 'Kickback on the table saw during training; no injury', 'HIGH', 'RESOLVED', 'Riving knife realigned and tested by technician', TIMESTAMP '2026-05-12 16:00:00', 44, 1);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (4, TIMESTAMP '2026-06-20 14:00:00', 'Resin spill on the floor of the 3D printing room', 'LOW', 'RESOLVED', 'Spill cleaned with IPA; nitrile gloves restocked', TIMESTAMP '2026-06-20 15:30:00', 49, 4);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (5, TIMESTAMP '2026-07-11 11:00:00', 'Welding spatter burned a member''s sleeve during training', 'MEDIUM', 'RESOLVED', 'Leather welding jackets made mandatory', TIMESTAMP '2026-07-11 12:00:00', 55, 13);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (6, TIMESTAMP '2026-08-02 16:45:00', 'Member slipped on the wet floor of the Event Hall', 'MEDIUM', 'RESOLVED', 'Wet-floor signs added to the cleaning checklist', TIMESTAMP '2026-08-03 09:00:00', 50, 19);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (7, TIMESTAMP '2026-08-22 12:30:00', 'Wood lathe tool rest came loose during turning', 'HIGH', 'RESOLVED', 'Tool rest clamp replaced', TIMESTAMP '2026-08-26 11:00:00', 56, 1);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (8, TIMESTAMP '2026-09-08 17:30:00', 'Laser cutter B produced poor cuts; dirty lens suspected', 'LOW', 'RESOLVED', 'Lens of laser B cleaned; laser A checked as well', TIMESTAMP '2026-09-09 10:00:00', 41, 5);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (9, TIMESTAMP '2026-09-15 19:40:00', 'Member felt dizzy from fumes in the Laser Room', 'MEDIUM', 'RESOLVED', 'Extraction fan belt replaced and fan speed increased', TIMESTAMP '2026-09-17 12:00:00', 42, 5);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (10, TIMESTAMP '2026-10-02 13:20:00', 'Nozzle clog on an FDM printer caused a filament jam', 'LOW', 'RESOLVED', 'Nozzle replaced', TIMESTAMP '2026-10-02 15:00:00', 57, 4);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (11, TIMESTAMP '2026-10-12 08:30:00', 'Water leaking from the ceiling of the Paint Booth', 'HIGH', 'OPEN', NULL, NULL, 58, 14);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (12, TIMESTAMP '2026-10-17 10:30:00', 'MIG welder wire feed jammed', 'MEDIUM', 'RESOLVED', 'Drive roll replaced', TIMESTAMP '2026-10-18 14:00:00', 55, 13);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (13, TIMESTAMP '2026-10-24 15:10:00', 'Vacuum former heater overheated during the workshop', 'HIGH', 'RESOLVED', 'Thermostat replaced and tested for three cycles', TIMESTAMP '2026-10-30 12:00:00', 59, 17);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (14, TIMESTAMP '2026-11-03 19:30:00', 'Air assist pump of laser cutter B very noisy', 'LOW', 'RESOLVED', 'Pump mounting screws tightened', TIMESTAMP '2026-11-04 10:00:00', 41, 5);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (15, TIMESTAMP '2026-11-06 12:00:00', 'Member touched the hot kiln exterior; minor burn', 'MEDIUM', 'RESOLVED', 'Guard rail installed around the kiln', TIMESTAMP '2026-11-08 10:00:00', 60, 12);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (16, TIMESTAMP '2026-11-20 10:15:00', 'Member welded without a face shield after a warning', 'HIGH', 'RESOLVED', 'MIG certification revoked; member must retake MIG Welding Safety', TIMESTAMP '2026-11-21 09:00:00', 47, 13);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (17, TIMESTAMP '2026-11-25 16:20:00', 'Fire inside laser cutter B during a job; extinguished with CO2', 'CRITICAL', 'OPEN', NULL, NULL, 52, 5);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (18, TIMESTAMP '2026-11-28 13:00:00', 'Visitor at the maker meetup tripped over a power cable', 'LOW', 'RESOLVED', 'Cables taped down and covered', TIMESTAMP '2026-11-28 13:30:00', 51, 19);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (19, TIMESTAMP '2026-12-01 09:00:00', 'Heated bed of the Bambu Lab printer does not heat', 'MEDIUM', 'OPEN', NULL, NULL, 57, 4);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (20, TIMESTAMP '2026-12-03 19:00:00', 'Vinyl cutter blade broke during a job', 'LOW', 'RESOLVED', 'Blade and blade holder replaced', TIMESTAMP '2026-12-04 10:00:00', 53, 6);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (21, TIMESTAMP '2026-12-06 13:30:00', 'Slip from the pottery wheel splashed into an outlet; breaker tripped', 'MEDIUM', 'RESOLVED', 'Splash-proof outlet cover installed', TIMESTAMP '2026-12-07 11:00:00', 60, 12);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (22, TIMESTAMP '2026-12-08 18:00:00', 'Oscilloscope probe tip broken', 'LOW', 'OPEN', NULL, NULL, 54, 3);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (23, TIMESTAMP '2026-12-11 11:00:00', 'Member cut a finger on a drill bit at the drill press', 'MEDIUM', 'RESOLVED', 'First aid applied; chuck guard adjusted', TIMESTAMP '2026-12-11 11:45:00', 56, 1);
INSERT INTO incident (incident_id, occurred_at, description, severity, status, resolution_notes, resolved_at, reported_by, room_id) VALUES (24, TIMESTAMP '2025-06-14 15:00:00', 'Sewing machine needle broke during use', 'LOW', 'RESOLVED', 'Needle replaced', TIMESTAMP '2025-06-14 16:00:00', 53, 6);

-- -----------------------------------------------------------------------------
-- INCIDENT_MEMBER
-- -----------------------------------------------------------------------------
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (1, 22, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (2, 15, 'INJURED');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (2, 1, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (3, 2, 'RESPONSIBLE');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (3, 6, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (4, 10, 'RESPONSIBLE');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (5, 15, 'INJURED');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (5, 5, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (6, 11, 'INJURED');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (7, 18, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (8, 3, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (9, 12, 'INJURED');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (9, 11, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (10, 4, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (12, 5, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (13, 22, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (13, 11, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (14, 9, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (15, 12, 'INJURED');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (16, 19, 'RESPONSIBLE');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (17, 22, 'RESPONSIBLE');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (18, 15, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (20, 17, 'RESPONSIBLE');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (21, 16, 'WITNESS');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (22, 27, 'RESPONSIBLE');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (23, 1, 'INJURED');
INSERT INTO incident_member (incident_id, member_id, involvement_role) VALUES (24, 21, 'RESPONSIBLE');

-- -----------------------------------------------------------------------------
-- INCIDENT_MACHINE
-- -----------------------------------------------------------------------------
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (1, 1, 'Soot on the honeycomb bed');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (2, 7, 'Spindle guard loose');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (3, 11, 'Riving knife misaligned');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (4, 6, 'Resin tank overflowed');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (5, 20, NULL);
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (7, 10, 'Tool rest clamp worn');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (8, 2, 'Focus lens contaminated');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (8, 1, NULL);
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (10, 3, 'Nozzle clogged');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (12, 20, 'Drive roll worn');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (13, 24, 'Thermostat failed');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (14, 2, 'Loose pump mounting');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (15, 23, NULL);
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (16, 20, 'Inspected, no damage');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (17, 2, 'Lens and gantry belt burnt; waiting for parts');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (19, 5, 'Heated bed fault');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (20, 17, 'Blade holder bent');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (21, 22, NULL);
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (22, 16, 'Probe tip broken');
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (23, 13, NULL);
INSERT INTO incident_machine (incident_id, machine_id, damage_note) VALUES (24, 18, 'Needle broken');

-- -----------------------------------------------------------------------------
-- Move the identity columns past the ids inserted above
-- -----------------------------------------------------------------------------
ALTER TABLE person MODIFY person_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE membership_type MODIFY type_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE room MODIFY room_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE machine_type MODIFY machine_type_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE machine MODIFY machine_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE certification MODIFY cert_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE reservation MODIFY reservation_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE workshop MODIFY workshop_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE incident MODIFY incident_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);

COMMIT;
