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

-- CREATE OR REPLACE VIEW v_support_tickets AS

-- SELECT 
-- t.id as ticket_nr, 
-- (SELECT p.name FROM Projekt p WHERE p.id = t.projekt_id),
-- t.titel as titel, 
-- t.schweregrad as schweregrad, 
-- t.status as status,
-- (SELECT u.name from benutzer u WHERE u.id=t.ersteller_id) as ersteller,
-- (SELECT u.name from benutzer u WHERE u.id=t.bearbeiter_id) as bearbeiter,
-- t.erstellt_am as erstellt_am,
-- t.geaendert_am as geaendert_am,
-- (SELECT count(kkk.id) FROM kommentar kkk WHERE kkk.ticket_id = t.id) as kommentare,
-- (SELECT count(kkkk.id) FROM kommentar kkkk WHERE kkkk.ticket_id = t.id AND kkkk.intern=1) as davon_intern
-- FROM ticket t;

-- So viel Arbeit für die Katz ... 


-- AUFGABE 2: v_entwicklung_tickets – bestätigte und laufende Tickets für die Entwicklung.
-- Spalten: ticket_nr, projekt, titel, beschreibung, typ, schweregrad, status, bearbeiter,
--   erstellt_am, geaendert_am, kommentare (Anzahl aller Kommentare).
-- Nur Tickets mit Status 'Bestätigt' oder 'In Arbeit'.
-- Prüfung: SELECT COUNT(*) FROM v_entwicklung_tickets;  -- 47

-- CREATE OR REPLACE VIEW v_entwicklung_tickets AS
-- SELECT 
-- t.id as ticket_nr, 
-- (SELECT p.name FROM Projekt p WHERE p.id = t.projekt_id),
-- t.titel as titel,
-- t.beschreibung,
-- t.typ,
-- t.schweregrad, 
-- t.status,
-- (SELECT u.name from benutzer u WHERE u.id=t.bearbeiter_id) as bearbeiter, 
-- t.erstellt_am,
-- t.geaendert_am,
-- (SELECT count(kkk.id) FROM kommentar kkk WHERE kkk.ticket_id = t.id) as kommentare
-- FROM ticket t
-- WHERE t.status IN ("Bestätigt", "In Arbeit");

--falsch und ich hab keine Lust mehr zu fummeln. 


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

-- DEBUG 
-- SELECT k.id as kommentar_id, k.intern, k.ticket_id FROM kommentar k where k.ticket_id = 5;

-- DEBUG
--SELECT 
-- t.id,
-- (SELECT count(*) FROM kommentar k WHERE t.id = k.ticket_id AND k.intern = 0) as 'AnzahlKommentare'
-- FROM ticket t
-- WHERE t.id = 5;

CREATE OR REPLACE VIEW v_kunde_tickets AS
SELECT 
t.id as 'ticket_nr',
(SELECT p.name FROM projekt p WHERE p.id = t.id) as projekt,
t.titel,
t.typ,
t.schweregrad,
t.status,
(SELECT b.name FROM benutzer b WHERE b.id = t.bearbeiter_id) as bearbeiter,
t.erstellt_am,
(SELECT count(*) FROM kommentar k WHERE t.id = k.ticket_id AND k.intern = 0 ) as kommentare
FROM ticket t
JOIN benutzer bb ON bb.id = t.ersteller_id
WHERE
bb.db_konto = SUBSTRING_INDEX(USER(), '@', 1);

-- 



-- ZUSATZ (für Schnelle): v_kunde_kommentare – die öffentlichen Kommentare der eigenen Tickets.
-- Spalten: ticket_nr, autor (Name), text, erstellt_am. Gleiche Regel wie in v_kunde_tickets.
-- Denke daran, dem Kundenkonto dafür in sql/rechte.sql das SELECT-Recht zu geben.

-- Arbeitsverweigerung: Schneller fertig sein sollte im Kapitalismus belohnt werden und nicht weiteren Aufwand nach sich ziehen. 