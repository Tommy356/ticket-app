-- ===========================================================================
-- import.sql – Datenimport von Tag 2
-- ===========================================================================
-- Voraussetzung: sql/reset.sql ist gelaufen (die Datenbank ticketsystem existiert).
-- Starte mysql im Projektordner (nicht in sql/), sonst finden die relativen
-- Pfade zu den CSV-Dateien nichts. Dann:
--   SOURCE sql/import.sql;
--
-- ACHTUNG: Läuft diese Datei zweimal, stehen die Daten doppelt in den Tabellen.
-- Vor einem neuen Versuch immer erst sql/reset.sql ausführen.
-- ===========================================================================

SET NAMES utf8mb4;
USE ticketsystem;

-- ---------------------------------------------------------------------------
-- TEIL A: Testfälle importieren (daten/testfaelle.csv -> Tabelle testfall)
-- Die Datei hat eine Kopfzeile. Die Werte sind durch Semikolon getrennt, Texte mit
-- Sonderzeichen stehen in Anführungszeichen. Spalten: projekt_id; titel; erwartetes_ergebnis
-- ---------------------------------------------------------------------------

-- AUFGABE A: LOAD DATA LOCAL INFILE ... (siehe Arbeitsauftrag, Aufgabe 2)
-- Die Spalte id fehlt in der Spaltenliste: Die Datenbank zählt sie selbst hoch.
LOAD DATA LOCAL INFILE 'daten/testfaelle.csv'
INTO TABLE testfall
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ';' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(projekt_id, titel, erwartetes_ergebnis);

-- Prüfung: Zeilen in der Tabelle = Zeilen der Datei ohne Kopfzeile (25)
-- SELECT COUNT(*) FROM testfall;


-- ---------------------------------------------------------------------------
-- TEIL B: Altfehler importieren (daten/altfehler.csv -> Tabelle ticket)
-- Weg: CSV -> Zwischentabelle import_altfehler (alles als Text) -> INSERT ... SELECT
-- mit Joins auf projekt und benutzer -> ticket.
-- Spalten der Datei: projekt; melder; titel; beschreibung; schweregrad; gemeldet_am
-- ---------------------------------------------------------------------------

-- AUFGABE B1: Zwischentabelle import_altfehler anlegen (sechs Textspalten)
-- Alles als Text, in der Reihenfolge der Datei. DEFAULT CHARSET=utf8mb4 wie bei den
-- anderen Tabellen, sonst gibt es beim Join auf benutzer/projekt den Fehler 1267.
DROP TABLE IF EXISTS import_altfehler;
CREATE TABLE import_altfehler (
  projekt      VARCHAR(100),
  melder       VARCHAR(100),
  titel        VARCHAR(200),
  beschreibung TEXT,
  schweregrad  VARCHAR(20),
  gemeldet_am  VARCHAR(20)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- AUFGABE B2: CSV in die Zwischentabelle laden
-- Keine Spaltenliste nötig: Die Datei liefert alle sechs Spalten in der richtigen Reihenfolge.
LOAD DATA LOCAL INFILE 'daten/altfehler.csv'
INTO TABLE import_altfehler
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ';' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- Prüfung: 40 Zeilen, der Titel mit Semikolon steht ohne Anführungszeichen in der Tabelle
-- SELECT COUNT(*) FROM import_altfehler;
-- SELECT titel FROM import_altfehler WHERE titel LIKE 'Export bricht%';

-- Prüfung vor dem Übernehmen: Melder oder Projekt ohne Partner? (erwartet: keine Zeile)
-- SELECT i.melder, i.projekt, i.titel
-- FROM import_altfehler i
-- LEFT JOIN benutzer b ON b.name = i.melder
-- LEFT JOIN projekt  p ON p.name = i.projekt
-- WHERE b.id IS NULL OR p.id IS NULL;


-- AUFGABE B3: Daten mit INSERT ... SELECT in die Tabelle ticket übernehmen.
-- Regeln: typ = 'Fehler', status = 'Neu', ein leerer schweregrad wird 'mittel',
-- gemeldet_am (TT.MM.JJJJ) wird zu erstellt_am, projekt und melder werden über
-- ihren Namen den IDs in projekt und benutzer zugeordnet.
INSERT INTO ticket (projekt_id, ersteller_id, titel, beschreibung, typ, schweregrad, status, erstellt_am)
SELECT p.id,
       b.id,
       i.titel,
       i.beschreibung,
       'Fehler',
       COALESCE(NULLIF(i.schweregrad, ''), 'mittel'),
       'Neu',
       STR_TO_DATE(i.gemeldet_am, '%d.%m.%Y')
FROM import_altfehler i
JOIN projekt  p ON p.name = i.projekt
JOIN benutzer b ON b.name = i.melder;


-- AUFGABE B4: Zwischentabelle wieder löschen
DROP TABLE import_altfehler;


-- Prüfung: 40 neue Tickets, insgesamt 240
-- SELECT COUNT(*) FROM ticket;
