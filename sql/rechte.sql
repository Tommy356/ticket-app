-- rechte.sql: Datenbankkonten und Rechte (Kennwort kurs_pw, nur für den lokalen Kurs).
-- Voraussetzung: reset.sql und views.sql sind gelaufen.  Ausführen: SOURCE sql/rechte.sql;

-- Konten (Tag 3)
DROP USER IF EXISTS 'u_kunde_1'@'localhost';
DROP USER IF EXISTS 'u_kunde_2'@'localhost';
DROP USER IF EXISTS 'u_kunde_3'@'localhost';
DROP USER IF EXISTS 'u_support'@'localhost';
DROP USER IF EXISTS 'u_entwicklung'@'localhost';
DROP USER IF EXISTS 'u_admin'@'localhost';

CREATE USER 'u_kunde_1'@'localhost' IDENTIFIED BY 'kurs_pw';
CREATE USER 'u_kunde_2'@'localhost' IDENTIFIED BY 'kurs_pw';
CREATE USER 'u_kunde_3'@'localhost' IDENTIFIED BY 'kurs_pw';
CREATE USER 'u_support'@'localhost' IDENTIFIED BY 'kurs_pw';
CREATE USER 'u_entwicklung'@'localhost' IDENTIFIED BY 'kurs_pw';
CREATE USER 'u_admin'@'localhost' IDENTIFIED BY 'kurs_pw';

-- Rechte (Tag 3)
GRANT SELECT ON ticketsystem.v_kunde_tickets TO 'u_kunde_1'@'localhost';
GRANT SELECT ON ticketsystem.v_kunde_tickets TO 'u_kunde_2'@'localhost';
GRANT SELECT ON ticketsystem.v_kunde_tickets TO 'u_kunde_3'@'localhost';
GRANT SELECT ON ticketsystem.v_support_tickets TO 'u_support'@'localhost';
GRANT SELECT ON ticketsystem.v_entwicklung_tickets TO 'u_entwicklung'@'localhost';
GRANT ALL PRIVILEGES ON ticketsystem.* TO 'u_admin'@'localhost';

-- Leserecht auf v_verlauf (Tag 5)
GRANT SELECT ON ticketsystem.v_verlauf TO 'u_kunde_1'@'localhost';
GRANT SELECT ON ticketsystem.v_verlauf TO 'u_kunde_2'@'localhost';
GRANT SELECT ON ticketsystem.v_verlauf TO 'u_kunde_3'@'localhost';
GRANT SELECT ON ticketsystem.v_verlauf TO 'u_support'@'localhost';
GRANT SELECT ON ticketsystem.v_verlauf TO 'u_entwicklung'@'localhost';

-- AUFGABE 1c (Tag 7): Konto u_api mit vier GRANT SELECT (siehe Arbeitsauftrag)

-- AUFGABE 1c: Rechte für u_api

DROP USER IF EXISTS 'u_api'@'localhost';

CREATE USER 'u_api'@'localhost'
IDENTIFIED BY 'kurs_pw';

GRANT SELECT ON ticketsystem.v_kunde_tickets
TO 'u_api'@'localhost';

GRANT SELECT ON ticketsystem.v_kunde_ticket_detail
TO 'u_api'@'localhost';

GRANT SELECT ON ticketsystem.v_kunde_kommentare
TO 'u_api'@'localhost';

GRANT SELECT ON ticketsystem.v_verlauf
TO 'u_api'@'localhost';

-- (Deine Lösung: DROP USER, CREATE USER und vier GRANT SELECT)
