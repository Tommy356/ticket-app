-- ===========================================================================
-- rechte.sql – Datenbankkonten und Rechte der Ticket-App (Tag 3)
-- ===========================================================================
-- Jedes Konto bekommt nur die Rechte, die es für seine Aufgabe braucht (Minimalprinzip).
-- Voraussetzung: sql/reset.sql und sql/views.sql sind gelaufen (die Views müssen existieren).
-- Starte mysql als root:  SOURCE sql/rechte.sql;
--
-- Konten gehören dem ganzen Datenbankserver und bleiben nach reset.sql bestehen. Damit die Datei
-- beliebig oft läuft, löschen wir jedes Konto zuerst (DROP USER IF EXISTS) und legen es neu an.
-- Das Kennwort kurs_pw ist ein Testwert nur für den lokalen Kurs.
-- ===========================================================================

-- AUFGABE 1: Lege sechs Konten an, jeweils mit @'localhost' und dem Kennwort 'kurs_pw':
--   u_kunde_1, u_kunde_2, u_kunde_3, u_support, u_entwicklung, u_admin
-- Tipp: zuerst DROP USER IF EXISTS ..., dann CREATE USER ... IDENTIFIED BY '...';
-- Die Konten stehen auch in der Spalte benutzer.db_konto (siehe docs/ER-Modell.md).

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


-- AUFGABE 2: Vergib die Rechte.
--   u_kunde_1, u_kunde_2, u_kunde_3 : nur SELECT auf v_kunde_tickets
--   u_support                       : nur SELECT auf v_support_tickets
--   u_entwicklung                   : nur SELECT auf v_entwicklung_tickets
--   u_admin                         : alle Rechte auf alle Objekte der Datenbank ticketsystem
-- Tipp: GRANT SELECT ON ticketsystem.v_kunde_tickets TO 'u_kunde_1'@'localhost';
--       GRANT ALL PRIVILEGES ON ticketsystem.* TO 'u_admin'@'localhost';

GRANT SELECT ON ticketsystem.v_kunde_tickets TO 'u_kunde_1'@'localhost';
GRANT SELECT ON ticketsystem.v_kunde_tickets TO 'u_kunde_2'@'localhost';
GRANT SELECT ON ticketsystem.v_kunde_tickets TO 'u_kunde_3'@'localhost';
GRANT SELECT ON ticketsystem.v_support_tickets TO 'u_support'@'localhost';
GRANT SELECT ON ticketsystem.v_entwicklung_tickets TO 'u_entwicklung'@'localhost';
GRANT ALL PRIVILEGES ON ticketsystem.* TO 'u_admin'@'localhost';


-- AUFGABE 3: Prüfe mit SHOW GRANTS FOR 'u_kunde_1'@'localhost'; was das Konto darf.
-- Melde Dich danach im Terminal als dieses Konto an (siehe Arbeitsauftrag) und probiere:
--   SELECT COUNT(*) FROM v_kunde_tickets;   -- 64
--   SELECT * FROM ticket LIMIT 1;           -- Fehler 1142, das Konto darf die Tabelle nicht lesen
--   SELECT * FROM v_support_tickets;        -- Fehler 1142, auch diese View ist tabu


-- ---------------------------------------------------------------------------
-- AUFGABE 7 (Tag 5, zweiter Teil): Vergib das Leserecht auf die View v_verlauf.
-- ---------------------------------------------------------------------------
-- Wer die View lesen darf, sagt dieser Teil. Welche Zeilen jemand sieht, entscheidet die View selbst (sql/views.sql).
--   u_kunde_1, u_kunde_2, u_kunde_3, u_support, u_entwicklung : SELECT auf v_verlauf
--   u_admin hat schon alle Rechte auf die Datenbank.
-- Schreibe die GRANT-Befehle wie weiter oben (GRANT SELECT ON ticketsystem.v_... TO 'konto'@'localhost';).
-- Kein Recht auf die Tabelle statushistorie vergeben: Die Konten sollen nur über die View lesen.
-- Prüfen: Ausführen mit SOURCE sql/alles.sql; und dann SHOW GRANTS FOR 'u_kunde_1'@'localhost';
--   zeigt SELECT auf v_verlauf. Ein Test mit dem Konto selbst folgt im Browser (verlauf.php, Aufgabe 8):
--   Als Verwaltungskonto root liefert die View keine Zeilen, weil root kein Rollenkonto ist.
-- Typischer Fehler: ERROR 1142 in verlauf.php  Das Recht fehlt für dieses Konto, oder die Datei rechte.sql wurde
--   nach dem Ändern nicht neu ausgeführt.

GRANT SELECT ON ticketsystem.v_verlauf TO 'u_kunde_1'@'localhost';
GRANT SELECT ON ticketsystem.v_verlauf TO 'u_kunde_2'@'localhost';
GRANT SELECT ON ticketsystem.v_verlauf TO 'u_kunde_3'@'localhost';
GRANT SELECT ON ticketsystem.v_verlauf TO 'u_support'@'localhost';
GRANT SELECT ON ticketsystem.v_verlauf TO 'u_entwicklung'@'localhost';
