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


-- Prüfung: Zeilen in der Tabelle = Zeilen der Datei ohne Kopfzeile (25)
-- SELECT COUNT(*) FROM testfall;


-- ---------------------------------------------------------------------------
-- TEIL B: Altfehler importieren (daten/altfehler.csv -> Tabelle ticket)
-- Weg: CSV -> Zwischentabelle import_altfehler (alles als Text) -> INSERT ... SELECT
-- mit Joins auf projekt und benutzer -> ticket.
-- Spalten der Datei: projekt; melder; titel; beschreibung; schweregrad; gemeldet_am
-- ---------------------------------------------------------------------------

-- AUFGABE B1: Zwischentabelle import_altfehler anlegen (sechs Textspalten)


-- AUFGABE B2: CSV in die Zwischentabelle laden


-- AUFGABE B3: Daten mit INSERT ... SELECT in die Tabelle ticket übernehmen.
-- Regeln: typ = 'Fehler', status = 'Neu', ein leerer schweregrad wird 'mittel',
-- gemeldet_am (TT.MM.JJJJ) wird zu erstellt_am, projekt und melder werden über
-- ihren Namen den IDs in projekt und benutzer zugeordnet.


-- AUFGABE B4: Zwischentabelle wieder löschen


-- Prüfung: 40 neue Tickets, insgesamt 240
-- SELECT COUNT(*) FROM ticket;
