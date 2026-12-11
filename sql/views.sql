-- ===========================================================================
-- views.sql – Views der Ticket-App (Tag 3)
-- ===========================================================================
-- Eine View ist eine gespeicherte Abfrage, die man wie eine Tabelle abfragen kann.
-- Voraussetzung: sql/reset.sql ist gelaufen. Danach diese Datei ausführen:
--   SOURCE sql/views.sql;
-- Weil reset.sql die ganze Datenbank löscht, verschwinden dabei auch die Views.
-- Führe diese Datei nach jedem Reset erneut aus (oder nutze sql/alles.sql).
-- Mit CREATE OR REPLACE VIEW darfst Du die Datei beliebig oft ausführen.
-- ===========================================================================

USE ticketsystem;

-- AUFGABE 1: v_support_tickets – alle Tickets für den Support.
-- Spalten (in dieser Reihenfolge): ticket_nr (= ticket.id), projekt (Name), titel, typ, schweregrad,
--   status, ersteller (Name), bearbeiter (Name, auch wenn leer), erstellt_am, geaendert_am,
--   kommentare (Anzahl aller Kommentare), davon_intern (Anzahl der internen Kommentare).
-- Tipp: Die Anzahlen gehen mit einem Subselect in der SELECT-Liste (siehe Folie 14 und sql/subselects.sql).
-- Prüfung: SELECT COUNT(*) FROM v_support_tickets;  -- 240
--          SELECT SUM(kommentare), SUM(davon_intern) FROM v_support_tickets;  -- 337 und 118

CREATE OR REPLACE VIEW v_support_tickets AS
SELECT t.id AS ticket_nr, p.name AS projekt, t.titel, t.typ, t.schweregrad, t.status,
       ersteller.name AS ersteller, bearb.name AS bearbeiter, t.erstellt_am, t.geaendert_am,
       (SELECT COUNT(*) FROM kommentar k WHERE k.ticket_id = t.id) AS kommentare,
       (SELECT COUNT(*) FROM kommentar k WHERE k.ticket_id = t.id AND k.intern = 1) AS davon_intern
FROM ticket t
JOIN projekt p ON p.id = t.projekt_id
JOIN benutzer ersteller ON ersteller.id = t.ersteller_id
LEFT JOIN benutzer bearb ON bearb.id = t.bearbeiter_id;


-- AUFGABE 2: v_entwicklung_tickets – bestätigte und laufende Tickets für die Entwicklung.
-- Spalten: ticket_nr, projekt, titel, beschreibung, typ, schweregrad, status, bearbeiter,
--   erstellt_am, geaendert_am, kommentare (Anzahl aller Kommentare).
-- Nur Tickets mit Status 'Bestätigt' oder 'In Arbeit'.
-- Prüfung: SELECT COUNT(*) FROM v_entwicklung_tickets;  -- 47

CREATE OR REPLACE VIEW v_entwicklung_tickets AS
SELECT t.id AS ticket_nr, p.name AS projekt, t.titel, t.beschreibung, t.typ, t.schweregrad, t.status,
       bearb.name AS bearbeiter, t.erstellt_am, t.geaendert_am,
       (SELECT COUNT(*) FROM kommentar k WHERE k.ticket_id = t.id) AS kommentare
FROM ticket t
JOIN projekt p ON p.id = t.projekt_id
LEFT JOIN benutzer bearb ON bearb.id = t.bearbeiter_id
WHERE t.status IN ('Bestätigt', 'In Arbeit');


-- AUFGABE 3: v_kunde_tickets – die eigenen Tickets eines Kunden, ohne interne Kommentare.
-- Spalten: ticket_nr, projekt, titel, typ, schweregrad, status, bearbeiter, erstellt_am,
--   kommentare (Anzahl der ÖFFENTLICHEN Kommentare, also intern = 0).
-- Nur die Tickets, deren Ersteller zum angemeldeten Datenbankkonto passt:
--   benutzer.db_konto muss gleich SUBSTRING_INDEX(USER(), '@', 1) sein.
--   USER() liefert z. B. u_kunde_1@localhost, SUBSTRING_INDEX(..., '@', 1) davon den Teil vor dem @.
-- Dafür brauchst Du in der View den Ersteller als eigenen Join auf benutzer (zweiter Alias neben dem Bearbeiter).
-- Prüfung erst nach sql/rechte.sql, mit dem Konto des Kunden (siehe Arbeitsauftrag):
--   als u_kunde_1: 64 Zeilen, als u_kunde_2: 67, als u_kunde_3: 94.
--   Als root siehst Du in dieser View 0 Zeilen, weil root zu keinem Kunden gehört. Das ist richtig.

CREATE OR REPLACE VIEW v_kunde_tickets AS
SELECT t.id AS ticket_nr, p.name AS projekt, t.titel, t.typ, t.schweregrad, t.status,
       bearb.name AS bearbeiter, t.erstellt_am,
       (SELECT COUNT(*) FROM kommentar k WHERE k.ticket_id = t.id AND k.intern = 0) AS kommentare
FROM ticket t
JOIN projekt p ON p.id = t.projekt_id
JOIN benutzer ersteller ON ersteller.id = t.ersteller_id
LEFT JOIN benutzer bearb ON bearb.id = t.bearbeiter_id
WHERE ersteller.db_konto = SUBSTRING_INDEX(USER(), '@', 1);


-- ZUSATZ (für Schnelle): v_kunde_kommentare – die öffentlichen Kommentare der eigenen Tickets.
-- Spalten: ticket_nr, autor (Name), text, erstellt_am. Gleiche Regel wie in v_kunde_tickets.
-- Denke daran, dem Kundenkonto dafür in sql/rechte.sql das SELECT-Recht zu geben.


-- ---------------------------------------------------------------------------
-- AUFGABE 7 (Tag 5, erster Teil): v_verlauf – der Verlauf der Statuswechsel eines Tickets.   Richtzeit: 15 Minuten
-- ---------------------------------------------------------------------------
-- Warum eine View? Der Verlauf soll nicht jeder sehen. Du löst das wie an Tag 3 (v_kunde_tickets): Die View
-- filtert nach dem Datenbankkonto, mit dem sich die Anwendung verbindet. Im zweiten Teil (sql/rechte.sql) geben wir
-- den Konten das Leserecht auf die View, aber nicht auf die Tabelle statushistorie.
-- Aufbau: CREATE OR REPLACE VIEW v_verlauf AS SELECT ... FROM statushistorie sh JOIN ticket t ... LEFT JOIN benutzer ...
--   Warum LEFT JOIN auf benutzer? statushistorie.benutzer_id darf leer sein. Ein normaler JOIN würde
--   diese Zeilen verlieren. Beim Ersteller des Tickets (für den Kunden-Filter) genügt ein normaler JOIN.
-- Spalten (in dieser Reihenfolge): eintrag_nr (= statushistorie.id), ticket_nr (= ticket.id), titel,
--   zeitpunkt, alter_status, neuer_status, person (Name der Person, auch wenn leer, siehe LEFT JOIN).
-- Wer was sehen darf (wie bei den anderen Views, Tag 3):
--   - Support, Entwicklung und Administrator (Konten u_support, u_entwicklung, u_admin) sehen den Verlauf aller Tickets.
--   - Ein Kunde sieht nur den Verlauf seiner eigenen Tickets: benutzer.db_konto des Erstellers muss gleich
--     SUBSTRING_INDEX(USER(), '@', 1) sein.
-- Tipp: Beide Bedingungen stehen in einer WHERE-Klausel mit OR.
--       SUBSTRING_INDEX(USER(), '@', 1) IN ('u_support', 'u_entwicklung', 'u_admin')
-- Prüfung erst nach sql/trigger.sql und einem Statuswechsel (siehe Arbeitsauftrag). Als root siehst Du 0 Zeilen.

CREATE OR REPLACE VIEW v_verlauf AS
SELECT
    sh.id AS eintrag_nr,
    t.id AS ticket_nr,
    t.titel,
    sh.zeitpunkt,
    sh.alter_status,
    sh.neuer_status,
    b_akteur.name AS person
FROM statushistorie sh
JOIN ticket t ON sh.ticket_id = t.id
JOIN benutzer b_ersteller ON t.ersteller_id = b_ersteller.id
LEFT JOIN benutzer b_akteur ON sh.benutzer_id = b_akteur.id
WHERE SUBSTRING_INDEX(USER(), '@', 1) IN ('u_support', 'u_entwicklung', 'u_admin')
   OR b_ersteller.db_konto = SUBSTRING_INDEX(USER(), '@', 1);

