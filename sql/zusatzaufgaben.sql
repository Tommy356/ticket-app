-- ===========================================================================
-- zusatzaufgaben.sql – Zusatzaufgaben A bis D von Tag 2
-- ===========================================================================
-- Voraussetzung: reset.sql und import.sql sind gelaufen (240 Tickets, 25 Testfälle).
-- mysql im Projektordner starten, wegen LOAD DATA mit --local-infile=1:
--   C:\xampp\mysql\bin\mysql.exe -u root --local-infile=1
--   SOURCE sql/zusatzaufgaben.sql;
-- Die Datei ändert die Tabelle ticket NICHT und kann beliebig oft laufen.
-- ===========================================================================

SET NAMES utf8mb4;
USE ticketsystem;

-- ---------------------------------------------------------------------------
-- ZUSATZ A: Der Import prüft mit
-- Ein Melder-Name wird absichtlich falsch geschrieben ('Lena Brand' statt 'Lena Brandt').
-- ---------------------------------------------------------------------------

-- Zwischentabelle wie in import.sql (B1 und B2) neu anlegen und laden
DROP TABLE IF EXISTS import_altfehler;
CREATE TABLE import_altfehler (
  projekt      VARCHAR(100),
  melder       VARCHAR(100),
  titel        VARCHAR(200),
  beschreibung TEXT,
  schweregrad  VARCHAR(20),
  gemeldet_am  VARCHAR(20)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

LOAD DATA LOCAL INFILE 'daten/altfehler.csv'
INTO TABLE import_altfehler
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ';' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- Absichtlicher Tippfehler im Namen
UPDATE import_altfehler SET melder = 'Lena Brand' WHERE titel LIKE 'Login schlägt%';

-- Zeile ohne Partner in benutzer finden
-- Ergebnis: 1 Zeile -> Lena Brand | Login schlägt nach Passwortwechsel fehl
SELECT i.melder, i.titel
FROM import_altfehler i
LEFT JOIN benutzer b ON b.name = i.melder
WHERE b.id IS NULL;

-- Wie viele Zeilen würde INSERT ... SELECT jetzt in ticket schreiben?
-- Hier nur gezählt (gleiche Joins wie in import.sql, B3), damit ticket unverändert bleibt.
-- Ergebnis: 39 statt 40. Der INNER JOIN auf benutzer findet für 'Lena Brand' keinen
-- Partner, die Zeile fällt still weg – ohne Fehlermeldung.
-- Getestet auch mit dem echten INSERT auf frischer Datenbank (reset.sql, dann Teil A und B1/B2,
-- UPDATE, INSERT): "Query OK, 39 rows affected", ticket hatte danach 239 statt 240 Zeilen.
SELECT COUNT(*) AS wuerde_eingefuegt
FROM import_altfehler i
JOIN projekt  p ON p.name = i.projekt
JOIN benutzer b ON b.name = i.melder;

DROP TABLE import_altfehler;

-- Lehre: Ein Import ohne Fehlermeldung ist nicht automatisch vollständig.
-- Vor dem INSERT mit LEFT JOIN ... IS NULL prüfen und danach die Zeilen zählen.


-- ---------------------------------------------------------------------------
-- ZUSATZ B: Tickets je Kunde und Projekt (Name des Kunden, Projektname, Anzahl)
-- Erwartung: höchstens 3 Kunden x 2 Projekte = 6 Zeilen. Genau 6, wenn jeder Kunde
-- in beiden Projekten Tickets hat.
-- Der Filter rolle = 'Kunde' ist nötig: Seit dem Altfehler-Import gibt es auch
-- 15 Tickets, die Support-Mitarbeiter (Jonas Maier, Elif Demir) gemeldet haben.
-- Ergebnis: 6 Zeilen
--   Lena Brandt  / Kundenportal 43, Termin-App 21
--   Sofia Klein  / Kundenportal 57, Termin-App 37
--   Tobias Weiss / Kundenportal 39, Termin-App 28
-- ---------------------------------------------------------------------------
SELECT b.name AS kunde, p.name AS projekt, COUNT(*) AS anzahl
FROM ticket t
JOIN benutzer b ON b.id = t.ersteller_id
JOIN projekt  p ON p.id = t.projekt_id
WHERE b.rolle = 'Kunde'
GROUP BY b.name, p.name
ORDER BY b.name, p.name;


-- ---------------------------------------------------------------------------
-- ZUSATZ C: Zweiter Report – Zeilenzahlen gegen die Datenbank prüfen
-- kundenreport.php?kunde=2 liefert 67 Datenzeilen, ?kunde=3 liefert 94.
-- Die Zählabfrage bestätigt das: 1 Lena Brandt 64, 2 Tobias Weiss 67, 3 Sofia Klein 94.
-- Der Report hat genau eine Zeile pro Ticket, weil GROUP BY t.id die Kommentare
-- zusammenfasst. Ohne GROUP BY gäbe es eine Zeile pro Kommentar.
-- ---------------------------------------------------------------------------
SELECT b.id, b.name AS kunde, COUNT(*) AS tickets
FROM ticket t
JOIN benutzer b ON b.id = t.ersteller_id
WHERE b.rolle = 'Kunde'
GROUP BY b.id, b.name
ORDER BY b.id;


-- ---------------------------------------------------------------------------
-- ZUSATZ D: ON oder WHERE
-- ---------------------------------------------------------------------------

-- Filter im ON: Ergebnis 240
SELECT COUNT(DISTINCT t.id) AS tickets_filter_im_on
FROM ticket t
LEFT JOIN kommentar k ON k.ticket_id = t.id AND k.intern = 0;

-- Filter im WHERE: Ergebnis 130
SELECT COUNT(DISTINCT t.id) AS tickets_filter_im_where
FROM ticket t
LEFT JOIN kommentar k ON k.ticket_id = t.id
WHERE k.intern = 0;

-- Erklärung in einem Satz:
-- Im ON entscheidet der Filter nur, welche Kommentare an ein Ticket angehängt werden,
-- alle 240 Tickets bleiben erhalten (ohne passenden Kommentar mit NULL); im WHERE wird
-- erst nach dem Join gefiltert, dabei fallen alle Tickets ohne öffentlichen Kommentar weg
-- (auch die NULL-Zeilen, denn NULL = 0 ist nicht wahr), und der LEFT JOIN wirkt wie ein INNER JOIN.
