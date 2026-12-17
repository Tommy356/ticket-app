-- ===========================================================================
-- index_demo.sql – Indizes und EXPLAIN an einer großen Ticket-Tabelle (Zusatz)
-- ===========================================================================
-- Worum es geht: Dieselbe Abfrage einmal ohne und einmal mit Index. EXPLAIN zeigt,
-- wie MariaDB die Daten sucht, und das Skript misst die Laufzeit jeder Abfrage.
--
-- Was Du beim Ausführen siehst: Jeder Abschnitt beginnt mit einer Überschrift
-- (TEIL 3 bis TEIL 6) und sagt, was Du im EXPLAIN erwarten kannst. Nach jeder Abfrage
-- steht eine Zeile "auswertung / variante / laufzeit_ms". Am Ende vergleicht die
-- ZUSAMMENFASSUNG die Laufzeiten ohne und mit Index.
--
-- WICHTIG: Diese Datei arbeitet in einer EIGENEN Datenbank "ticketsystem_indexdemo".
--          Die Datenbank "ticketsystem" der Ticket-App wird nicht verändert.
--          Wird die Datei erneut ausgeführt, baut sie nur "ticketsystem_indexdemo" neu auf.
--
-- So führst Du die Datei aus (Konsole, im Projektordner):
--   Windows: C:\xampp\mysql\bin\mysql.exe -u root
--   macOS:   /Applications/XAMPP/xamppfiles/bin/mysql -u root
--   SOURCE sql/index_demo.sql;
-- Nach jedem Teil hält das Skript an und wartet auf die Eingabetaste (macOS, Linux).
-- Unter Windows: siehe sql/pause.sql.
-- Bitte nicht in phpMyAdmin: Dort fehlen die Laufzeiten, und der Import kann bei
-- vielen Zeilen am Zeitlimit abbrechen.
--
-- Dauer: Das Erzeugen der 300.000 Tickets (TEIL 2) dauert je nach Rechner etwa
-- 10 bis 60 Sekunden. Danach laufen alle Abfragen in wenigen Sekunden.
--
-- Getestet mit MariaDB 10.11 und XAMPP-Speichereinstellungen
-- (innodb_buffer_pool_size = 16M). Verwendet nur Befehle, die es seit MariaDB 10.4 gibt.
-- Alle Daten sind erfunden und werden automatisch erzeugt.
-- ===========================================================================

SET NAMES utf8mb4;

DROP DATABASE IF EXISTS ticketsystem_indexdemo;
CREATE DATABASE ticketsystem_indexdemo CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE ticketsystem_indexdemo;

-- Anzahl der Tickets. Bei einem langsamen Rechner reichen auch 100000.
SET @anzahl := 300000;


-- ---------------------------------------------------------------------------
-- TEIL 1: Tabellen
-- benutzer, projekt und ticket haben dieselben Spalten wie in sql/reset.sql.
--
-- Ein Unterschied mit Absicht: Die Tabelle ticket hat hier KEINE Fremdschlüssel.
-- InnoDB legt für jeden Fremdschlüssel automatisch einen Index an. In der
-- Ticket-App gibt es den Index auf ersteller_id also schon. Für die Demo
-- brauchen wir eine Tabelle, die außer dem Primärschlüssel noch keinen Index hat.
-- Zum Nachsehen in der Ticket-App:  SHOW INDEX FROM ticketsystem.ticket;
-- ---------------------------------------------------------------------------

CREATE TABLE benutzer (
  id       INT AUTO_INCREMENT PRIMARY KEY,
  name     VARCHAR(100) NOT NULL,
  rolle    ENUM('Kunde','Support','Entwicklung','Admin') NOT NULL,
  db_konto VARCHAR(50) NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE projekt (
  id   INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE ticket (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  projekt_id    INT NOT NULL,
  ersteller_id  INT NOT NULL,
  bearbeiter_id INT NULL,
  titel         VARCHAR(200) NOT NULL,
  beschreibung  TEXT NULL,
  typ           ENUM('Fehler','Wunsch') NOT NULL DEFAULT 'Fehler',
  schweregrad   ENUM('niedrig','mittel','hoch','kritisch') NOT NULL DEFAULT 'mittel',
  status        VARCHAR(20) NOT NULL DEFAULT 'Neu',
  erstellt_am   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  geaendert_am  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Hilfstabelle mit den Ziffern 0 bis 9. Daraus entstehen per CROSS JOIN die Zahlen
-- 1 bis 1.000.000, aus denen wir die Testdaten erzeugen.
CREATE TABLE ziffer (z TINYINT NOT NULL PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO ziffer VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9);


-- ---------------------------------------------------------------------------
-- TEIL 2: Testdaten
-- Die Werte werden aus der laufenden Nummer n berechnet (Rest einer Division),
-- nicht mit RAND(). So hat jeder im Kurs dieselben Daten und dieselben Ergebnisse.
-- ---------------------------------------------------------------------------

-- Die neun Benutzer aus der Ticket-App ...
INSERT INTO benutzer (id, name, rolle, db_konto) VALUES
  (1, 'Lena Brandt', 'Kunde', 'u_kunde_1'),
  (2, 'Tobias Weiss', 'Kunde', 'u_kunde_2'),
  (3, 'Sofia Klein', 'Kunde', 'u_kunde_3'),
  (4, 'Jonas Maier', 'Support', 'u_support'),
  (5, 'Elif Demir', 'Support', 'u_support'),
  (6, 'Paul Schmitt', 'Entwicklung', 'u_entwicklung'),
  (7, 'Nina Roth', 'Entwicklung', 'u_entwicklung'),
  (8, 'Felix Braun', 'Entwicklung', 'u_entwicklung'),
  (9, 'Alex Sommer', 'Admin', 'u_admin');

-- ... und 1.999 weitere Kunden (id 10 bis 2008), damit jeder Kunde nur einen
-- kleinen Teil der Tickets hat (im Schnitt 150).
INSERT INTO benutzer (id, name, rolle, db_konto)
SELECT 10 + n, CONCAT('Kunde ', LPAD(10 + n, 4, '0')), 'Kunde', NULL
FROM (SELECT a.z + 10*b.z + 100*c.z + 1000*d.z AS n
      FROM ziffer a, ziffer b, ziffer c, ziffer d) zahlen
WHERE n < 1999;

INSERT INTO projekt (id, name) VALUES
  (1, 'Kundenportal'),
  (2, 'Termin-App');

-- Zeitraum der Tickets: 01.01.2022 bis 30.11.2026, gleichmäßig verteilt.
SET @start   := CAST('2022-01-01 08:00:00' AS DATETIME);
SET @spanne  := TIMESTAMPDIFF(SECOND, @start, '2026-11-30 18:00:00');

-- Statusverteilung wie in einem echten System: die meisten Tickets sind erledigt.
--   Neu 2 %, In Prüfung 2 %, Bestätigt 2 %, In Arbeit 3 %, Gefixt 2 %,
--   Verifiziert 3 %, Abgelehnt 4 %, Geschlossen 82 %
INSERT INTO ticket (id, projekt_id, ersteller_id, bearbeiter_id, titel, beschreibung,
                    typ, schweregrad, status, erstellt_am, geaendert_am)
SELECT
  n,
  1 + n % 2,
  10 + (n * 7919) % 1999,   -- 1999 ist eine Primzahl: so mischen sich Status, Projekt usw. je Kunde
  CASE WHEN status IN ('Neu', 'In Prüfung', 'Bestätigt', 'Abgelehnt') THEN NULL
       ELSE 6 + n % 3 END,
  CONCAT(ELT(1 + (n * 3) % 8, 'Login', 'Kalender', 'Rechnungen', 'Suche',
                              'Profilseite', 'Terminliste', 'Export', 'Registrierung'),
         ': ',
         ELT(1 + (n * 11) % 6, 'lädt nicht', 'reagiert sehr langsam', 'stürzt ab',
                               'zeigt Umlaute falsch an', 'speichert Änderungen nicht',
                               'zeigt eine unverständliche Fehlermeldung')),
  CONCAT('Automatisch erzeugtes Testticket Nr. ', n, '.'),
  IF((n * 31) % 5 = 0, 'Wunsch', 'Fehler'),
  CASE WHEN (n * 13) % 10 < 3 THEN 'niedrig'
       WHEN (n * 13) % 10 < 7 THEN 'mittel'
       WHEN (n * 13) % 10 < 9 THEN 'hoch'
       ELSE 'kritisch' END,
  status,
  erstellt,
  erstellt + INTERVAL ((n * 7) % 240) HOUR
FROM (
  SELECT n,
         @start + INTERVAL FLOOR((n - 1) * @spanne / @anzahl) SECOND AS erstellt,
         CASE WHEN (n * 17) % 100 <  2 THEN 'Neu'
              WHEN (n * 17) % 100 <  4 THEN 'In Prüfung'
              WHEN (n * 17) % 100 <  6 THEN 'Bestätigt'
              WHEN (n * 17) % 100 <  9 THEN 'In Arbeit'
              WHEN (n * 17) % 100 < 11 THEN 'Gefixt'
              WHEN (n * 17) % 100 < 14 THEN 'Verifiziert'
              WHEN (n * 17) % 100 < 18 THEN 'Abgelehnt'
              ELSE 'Geschlossen' END AS status
  FROM (SELECT 1 + a.z + 10*b.z + 100*c.z + 1000*d.z + 10000*e.z + 100000*f.z AS n
        FROM ziffer a, ziffer b, ziffer c, ziffer d, ziffer e, ziffer f) zahlen
  WHERE n <= @anzahl
) basis;

DROP TABLE ziffer;

-- Statistik aktualisieren, damit der Optimierer die neue Tabellengröße kennt.
ANALYZE TABLE benutzer, ticket;

-- Kontrolle: so viele Tickets je Status
SELECT status, COUNT(*) AS anzahl
FROM ticket
GROUP BY status
ORDER BY anzahl DESC;

-- Pause: weiter mit der Eingabetaste (siehe sql/pause.sql)
SOURCE sql/pause.sql;

-- ---------------------------------------------------------------------------
-- TEIL 3: Zwei Abfragen OHNE Index
-- Achte bei EXPLAIN auf diese Spalten:
--   type  ALL = die ganze Tabelle wird gelesen (Full Table Scan)
--   key   NULL = kein Index benutzt
--   rows  geschätzte Zahl der Zeilen, die MariaDB prüfen muss
--   Extra "Using filesort" = das Ergebnis muss nachträglich sortiert werden
-- Tipp: Mit \G statt ; am Ende erscheint EXPLAIN untereinander statt als breite Tabelle.
-- ---------------------------------------------------------------------------

-- Zum Messen: Hilfstabelle. Jede Messung trägt hier eine Zeile ein, die
-- Zusammenfassung am Ende liest sie wieder aus.
CREATE TABLE messung (
  id       INT AUTO_INCREMENT PRIMARY KEY,
  abfrage  VARCHAR(30) NOT NULL,
  variante VARCHAR(60) NOT NULL,
  ms       DECIMAL(10,3) NOT NULL
) ENGINE=InnoDB;

-- Wie die Laufzeit gemessen wird: NOW(6) liefert die Uhrzeit mit Mikrosekunden.
-- Vor der Abfrage wird die Zeit gemerkt (@t0), danach die Differenz in Millisekunden
-- berechnet (@ms). Die Messung enthält auch die Ausgabe des Ergebnisses in der Konsole.
-- Die erste Messung kann etwas länger dauern, weil die Daten erst in den Speicher
-- gelesen werden. Die Zahlen sind Anhaltswerte, entscheidend ist der Vergleich.

SELECT 'Erwartung im EXPLAIN: type = ALL, key = NULL, rows ca. 300.000 (die ganze Tabelle wird gelesen). Abfrage 1 zeigt zusätzlich Using filesort.' AS `TEIL 3: ABFRAGEN OHNE INDEX`;

-- Messung: Abfrage 1, ohne Index
SELECT 'Die zehn neuesten Tickets des Kunden 1042' AS `>>> ABFRAGE 1 OHNE INDEX`;
SET @t0 := NOW(6);
SELECT id, titel, status, erstellt_am
FROM ticket
WHERE ersteller_id = 1042
ORDER BY erstellt_am DESC
LIMIT 10;
SET @ms := TIMESTAMPDIFF(MICROSECOND, @t0, NOW(6)) / 1000;
INSERT INTO messung (abfrage, variante, ms) VALUES ('Abfrage 1', 'ohne Index', @ms);

EXPLAIN
SELECT id, titel, status, erstellt_am
FROM ticket
WHERE ersteller_id = 1042
ORDER BY erstellt_am DESC
LIMIT 10;
SELECT 'Abfrage 1' AS auswertung, 'ohne Index' AS variante, ROUND(@ms, 2) AS laufzeit_ms;

-- Messung: Abfrage 2, ohne Index
SELECT 'Neue Tickets seit dem 01.11.2026' AS `>>> ABFRAGE 2 OHNE INDEX`;
SET @t0 := NOW(6);
SELECT COUNT(*) AS neue_tickets
FROM ticket
WHERE status = 'Neu'
  AND erstellt_am >= '2026-11-01';
SET @ms := TIMESTAMPDIFF(MICROSECOND, @t0, NOW(6)) / 1000;
INSERT INTO messung (abfrage, variante, ms) VALUES ('Abfrage 2', 'ohne Index', @ms);

EXPLAIN
SELECT COUNT(*) AS neue_tickets
FROM ticket
WHERE status = 'Neu'
  AND erstellt_am >= '2026-11-01';
SELECT 'Abfrage 2' AS auswertung, 'ohne Index' AS variante, ROUND(@ms, 2) AS laufzeit_ms;

-- Pause: weiter mit der Eingabetaste (siehe sql/pause.sql)
SOURCE sql/pause.sql;

-- ---------------------------------------------------------------------------
-- TEIL 4: Indizes anlegen
-- Ein Index über zwei Spalten ist wie ein Telefonbuch, sortiert nach Nachname und
-- dann nach Vorname. Er hilft, wenn die Abfrage nach der ersten Spalte sucht.
-- ---------------------------------------------------------------------------

SELECT 'Es entstehen zwei Indizes. SHOW INDEX zeigt danach PRIMARY und die beiden neuen.' AS `TEIL 4: INDIZES ANLEGEN`;

-- Für Abfrage 1: erst nach Kunde, innerhalb eines Kunden nach Datum sortiert.
CREATE INDEX idx_ticket_kunde_datum ON ticket (ersteller_id, erstellt_am);

-- Für Abfrage 2: erst nach Status, innerhalb eines Status nach Datum sortiert.
CREATE INDEX idx_ticket_status_datum ON ticket (status, erstellt_am);

SHOW INDEX FROM ticket;

-- Pause: weiter mit der Eingabetaste (siehe sql/pause.sql)
SOURCE sql/pause.sql;

-- ---------------------------------------------------------------------------
-- TEIL 5: Dieselben Abfragen MIT Index
-- Vergleiche mit TEIL 3:
--   Abfrage 1: type ref, key idx_ticket_kunde_datum, rows etwa 150 statt 300.000,
--              kein "Using filesort" mehr (der Index liefert die Reihenfolge schon mit)
--   Abfrage 2: type range, key idx_ticket_status_datum, Extra "Using index":
--              MariaDB beantwortet die Abfrage allein aus dem Index, ohne die Tabelle zu lesen
-- ---------------------------------------------------------------------------

SELECT 'Erwartung im EXPLAIN: Abfrage 1 type = ref, rows ca. 150, kein Using filesort. Abfrage 2 type = range, Using index.' AS `TEIL 5: DIESELBEN ABFRAGEN MIT INDEX`;

-- Messung: Abfrage 1, mit Index
SELECT 'Die zehn neuesten Tickets des Kunden 1042' AS `>>> ABFRAGE 1 MIT INDEX`;
SET @t0 := NOW(6);
SELECT id, titel, status, erstellt_am
FROM ticket
WHERE ersteller_id = 1042
ORDER BY erstellt_am DESC
LIMIT 10;
SET @ms := TIMESTAMPDIFF(MICROSECOND, @t0, NOW(6)) / 1000;
INSERT INTO messung (abfrage, variante, ms) VALUES ('Abfrage 1', 'mit Index', @ms);

EXPLAIN
SELECT id, titel, status, erstellt_am
FROM ticket
WHERE ersteller_id = 1042
ORDER BY erstellt_am DESC
LIMIT 10;
SELECT 'Abfrage 1' AS auswertung, 'mit Index' AS variante, ROUND(@ms, 2) AS laufzeit_ms;

-- Messung: Abfrage 2, mit Index
SELECT 'Neue Tickets seit dem 01.11.2026' AS `>>> ABFRAGE 2 MIT INDEX`;
SET @t0 := NOW(6);
SELECT COUNT(*) AS neue_tickets
FROM ticket
WHERE status = 'Neu'
  AND erstellt_am >= '2026-11-01';
SET @ms := TIMESTAMPDIFF(MICROSECOND, @t0, NOW(6)) / 1000;
INSERT INTO messung (abfrage, variante, ms) VALUES ('Abfrage 2', 'mit Index', @ms);

EXPLAIN
SELECT COUNT(*) AS neue_tickets
FROM ticket
WHERE status = 'Neu'
  AND erstellt_am >= '2026-11-01';
SELECT 'Abfrage 2' AS auswertung, 'mit Index' AS variante, ROUND(@ms, 2) AS laufzeit_ms;

-- Pause: weiter mit der Eingabetaste (siehe sql/pause.sql)
SOURCE sql/pause.sql;

-- ---------------------------------------------------------------------------
-- TEIL 6: Gegenprobe – ein Index hilft nicht immer
-- 82 % aller Tickets haben den Status "Geschlossen". Der Index müsste also fast jede
-- Zeile liefern, und zu jeder Zeile müsste MariaDB zusätzlich in der Tabelle nachsehen.
-- Dann ist es schneller, gleich die ganze Tabelle zu lesen.
-- Je nach MariaDB-Version sieht EXPLAIN dazu verschieden aus: MariaDB 10.11 lässt den
-- Index weg (type ALL, obwohl possible_keys einen Index nennt). MariaDB 10.4 benutzt
-- ihn trotzdem (type ref, rows rund 149.000). Die Messung unten zeigt in beiden Fällen:
-- Mit Index ist diese Abfrage nicht schneller, bei 10.4 sogar deutlich langsamer.
-- ---------------------------------------------------------------------------

SELECT 'Status Geschlossen trifft 82 % der Zeilen. Im EXPLAIN steht je nach MariaDB-Version type = ALL oder type = ref mit sehr vielen rows. Entscheidend ist die Laufzeit unten.' AS `TEIL 6: GEGENPROBE`;

EXPLAIN
SELECT id, titel, erstellt_am
FROM ticket
WHERE status = 'Geschlossen';

-- Zum Messen wird das Ergebnis zusammengefasst, damit nicht 246.000 Zeilen ausgegeben werden.
-- Variante 1: MariaDB entscheidet selbst (Plan wie im EXPLAIN oben).
-- Variante 2: Der Index wird übergangen (IGNORE INDEX), MariaDB liest die ganze Tabelle.
-- Vergleiche die beiden Zeiten.
-- Messung: Gegenprobe, Plan des Optimizers
SELECT 'Status Geschlossen, Plan des Optimizers' AS `>>> GEGENPROBE PLAN DES OPTIMIZERS`;
SET @t0 := NOW(6);
SELECT COUNT(*) AS geschlossen, MAX(titel) AS letzter_titel_alphabetisch, MAX(erstellt_am) AS letztes_datum
FROM ticket
WHERE status = 'Geschlossen';
SET @ms := TIMESTAMPDIFF(MICROSECOND, @t0, NOW(6)) / 1000;
INSERT INTO messung (abfrage, variante, ms) VALUES ('Gegenprobe', 'Plan des Optimizers', @ms);
SELECT 'Gegenprobe' AS auswertung, 'Plan des Optimizers' AS variante, ROUND(@ms, 2) AS laufzeit_ms;

-- Messung: Gegenprobe, ohne Index (IGNORE INDEX)
SELECT 'Status Geschlossen, Index übergangen' AS `>>> GEGENPROBE OHNE INDEX (IGNORE INDEX)`;
SET @t0 := NOW(6);
SELECT COUNT(*) AS geschlossen, MAX(titel) AS letzter_titel_alphabetisch, MAX(erstellt_am) AS letztes_datum
FROM ticket IGNORE INDEX (idx_ticket_status_datum)
WHERE status = 'Geschlossen';
SET @ms := TIMESTAMPDIFF(MICROSECOND, @t0, NOW(6)) / 1000;
INSERT INTO messung (abfrage, variante, ms) VALUES ('Gegenprobe', 'ohne Index (IGNORE INDEX)', @ms);
SELECT 'Gegenprobe' AS auswertung, 'ohne Index (IGNORE INDEX)' AS variante, ROUND(@ms, 2) AS laufzeit_ms;

-- Pause: weiter mit der Eingabetaste (siehe sql/pause.sql)
SOURCE sql/pause.sql;

-- ---------------------------------------------------------------------------
-- ZUSAMMENFASSUNG: alle Messungen auf einen Blick
-- Die Zeiten enthalten auch die Wege zwischen Konsole und Server und sind daher Anhaltswerte.
-- ---------------------------------------------------------------------------

SELECT o.abfrage AS `ZUSAMMENFASSUNG`,
       ROUND(o.ms, 2) AS ohne_index_ms,
       ROUND(m.ms, 2) AS mit_index_ms,
       IF(m.ms = 0, 'mit Index nicht mehr messbar',
          CONCAT('ca. ', ROUND(o.ms / m.ms), '-mal schneller')) AS ergebnis
FROM messung o
JOIN messung m ON m.abfrage = o.abfrage AND m.variante = 'mit Index'
WHERE o.variante = 'ohne Index'
ORDER BY o.abfrage;

SELECT abfrage AS `GEGENPROBE`, variante, ROUND(ms, 2) AS laufzeit_ms
FROM messung
WHERE abfrage = 'Gegenprobe'
ORDER BY id;

-- Merke:
--  * Ein Index lohnt sich für Spalten, nach denen oft gesucht, verknüpft (JOIN) oder
--    sortiert wird, und wenn die Bedingung nur einen kleinen Teil der Zeilen trifft.
--  * Jeder Index kostet Speicher und macht INSERT, UPDATE und DELETE langsamer,
--    weil er bei jeder Änderung mitgepflegt werden muss.
--  * Fremdschlüssel bekommen in InnoDB automatisch einen Index.
--
-- Zum Weiterdenken (freiwillig):
--  1. Hilft idx_ticket_status_datum auch bei dieser Abfrage, die gar nicht nach status sucht?
--       EXPLAIN SELECT id, titel FROM ticket WHERE erstellt_am >= '2026-11-01';
--     Erkläre das Ergebnis mit dem Telefonbuch-Vergleich aus TEIL 4.
--  2. Lege einen Index nur auf das Datum an:
--       CREATE INDEX idx_ticket_datum ON ticket (erstellt_am);
--     und vergleiche dann mit EXPLAIN:
--       SELECT id, titel FROM ticket WHERE YEAR(erstellt_am) = 2026 AND MONTH(erstellt_am) = 11;
--       SELECT id, titel FROM ticket WHERE erstellt_am >= '2026-11-01' AND erstellt_am < '2026-12-01';
--     Beide liefern dieselben Tickets. Warum nutzt MariaDB den Index nur bei der zweiten?


-- ---------------------------------------------------------------------------
-- TEIL 7: Aufräumen (wenn Du fertig bist, die Zeile ohne -- ausführen)
-- ---------------------------------------------------------------------------
-- DROP DATABASE ticketsystem_indexdemo;
