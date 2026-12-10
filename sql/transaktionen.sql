-- ===========================================================================
-- transaktionen.sql – Transaktionen und Sperren (Tag 4)
-- ===========================================================================
-- Eine Transaktion fasst mehrere Änderungen zusammen: Sie gelten entweder alle (COMMIT)
-- oder gar nicht (ROLLBACK).
--
-- WICHTIG: Diese Datei führst Du nicht auf einmal aus. Außer TEIL 1 tippst Du die Befehle
-- Schritt für Schritt in der mysql-Konsole (nicht in phpMyAdmin) und beobachtest, was passiert.
-- Starte die Konsole im Projektordner:
--   Windows: C:\xampp\mysql\bin\mysql.exe -u root ticketsystem
--   macOS:   /Applications/XAMPP/xamppfiles/bin/mysql -u root ticketsystem
-- Ab TEIL 3 brauchst Du zwei Konsolenfenster (A und B), beide mit derselben Anmeldung.
--
-- Voraussetzung: reset.sql, views.sql und rechte.sql sind gelaufen (SOURCE sql/alles.sql;).
-- Nach den Experimenten mit Ticket 6, 7 und 9 führst Du SOURCE sql/alles.sql; erneut aus,
-- damit die Daten wieder dem Ausgangsstand entsprechen.
-- ===========================================================================

USE ticketsystem;

-- ---------------------------------------------------------------------------
-- TEIL 1: Übungstabelle (fertig, nur ausführen: SOURCE sql/transaktionen.sql;)
-- Zwei Konten mit einem Kontostand. Daran üben wir, ohne die Tickets zu ändern.
-- ---------------------------------------------------------------------------

DROP TABLE IF EXISTS uebung_konto;
CREATE TABLE uebung_konto (
  id      INT AUTO_INCREMENT PRIMARY KEY,
  inhaber VARCHAR(50)   NOT NULL,
  stand   DECIMAL(10,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO uebung_konto (inhaber, stand) VALUES ('Anna', 500.00), ('Ben', 200.00);

-- Zeigt, ob jede einzelne Änderung sofort gespeichert wird (1 = ja, das ist der Standard).
SELECT @@autocommit AS autocommit;

-- ---------------------------------------------------------------------------
-- TEIL 2: Transaktionen von Hand (ab hier in der Konsole, Zeile für Zeile)
-- ---------------------------------------------------------------------------

-- AUFGABE 2a: Anna überweist Ben 100 Euro, aber die Überweisung wird abgebrochen.
-- Öffne eine Transaktion mit START TRANSACTION, buche 100 von Anna ab (UPDATE ... stand - 100)
-- und 100 auf Ben (UPDATE ... stand + 100). Zeige mit SELECT inhaber, stand FROM uebung_konto;
-- den Zwischenstand und mache dann alles mit ROLLBACK rückgängig.
-- Erwartet: Im Zwischenstand Anna 400 und Ben 300, nach ROLLBACK wieder Anna 500 und Ben 200.

START TRANSACTION;
UPDATE uebung_konto 
SET stand = stand -100 
WHERE inhaber = 'Anna';
UPDATE uebung_konto 
SET stand = stand +100 
WHERE inhaber = 'Ben';
SELECT inhaber, stand 
FROM uebung_konto;
ROLLBACK;
SELECT inhaber, stand 
FROM uebung_konto;


-- AUFGABE 2b: Dieselbe Überweisung, diesmal mit COMMIT.
-- Erwartet: Anna 400 und Ben 300, dauerhaft gespeichert.

START TRANSACTION;
UPDATE uebung_konto 
SET stand = stand -100 
WHERE inhaber = 'Anna';
UPDATE uebung_konto 
SET stand = stand +100
WHERE inhaber = 'Ben';
SELECT inhaber, stand 
FROM uebung_konto;
COMMIT;
SELECT inhaber, stand 
FROM uebung_konto;

-- AUFGABE 2c: Ohne START TRANSACTION. Ziehe Anna mit einem einzelnen UPDATE 50 Euro ab und
-- versuche danach ein ROLLBACK. Was steht danach bei Anna? Schreibe die Antwort als Kommentar darunter.
-- Erwartet: Anna 350. Das ROLLBACK bewirkt nichts, weil autocommit jede einzelne Änderung sofort speichert.

UPDATE uebung_konto 
SET stand = stand -50 
WHERE inhaber = 'Anna';
ROLLBACK;
-- Anna hat noch 350. 


-- AUFGABE 2d: Die Falle mit CREATE TABLE. Öffne eine Transaktion, erhöhe Bens Stand um 1000,
-- lege dann eine beliebige Tabelle an (CREATE TABLE uebung_tmp (x INT);) und mache ein ROLLBACK.
-- Was steht danach bei Ben? Lösche danach die Tabelle uebung_tmp wieder.
-- Erwartet: Ben 1300. Befehle, die Tabellen anlegen oder ändern (DDL), beenden eine offene
-- Transaktion automatisch mit COMMIT (impliziter Commit).

START TRANSACTION;
UPDATE uebung_konto
SET stand = stand +1000
WHERE inhaber = 'Ben';
CREATE TABLE uebung_tmp (x INT);
ROLLBACK;
DROP TABLE uebung_tmp;

-- AUFGABE 2e: SAVEPOINT. Öffne eine Transaktion, setze Annas Stand auf 0, lege einen Haltepunkt
-- an (SAVEPOINT nach_anna;), setze dann Bens Stand auf 0 und gehe mit ROLLBACK TO SAVEPOINT nach_anna;
-- zum Haltepunkt zurück. Zeige den Stand. Beende die Transaktion mit ROLLBACK.
-- Erwartet: nach ROLLBACK TO: Anna 0 und Ben 1300. Nach dem abschließenden ROLLBACK: Anna 350 und Ben 1300.

START TRANSACTION;
UPDATE uebung_konto 
SET stand = 0 
WHERE inhaber = 'Anna';
SAVEPOINT nach_anna;
UPDATE uebung_konto 
SET stand = 0 
WHERE inhaber = 'Ben';
SELECT inhaber, stand 
FROM uebung_konto;
ROLLBACK TO SAVEPOINT nach_anna;
SELECT inhaber, stand 
FROM uebung_konto;
ROLLBACK;
SELECT inhaber, stand 
FROM uebung_konto;

-- ---------------------------------------------------------------------------
-- TEIL 3: Atomarer Statuswechsel (Anforderung F-06)
-- ---------------------------------------------------------------------------
-- Ticket 9 hat den Status 'In Arbeit', Bearbeiter ist Paul Schmitt (Benutzer 6).
-- Wenn Paul es auf 'Gefixt' setzt, soll zugleich ein interner Kommentar entstehen. Beides gehört
-- zusammen: Gibt es den Kommentar nicht, darf auch der Status nicht wechseln.

-- AUFGABE 3a: Der Fehlerfall. Öffne eine Transaktion und setze Ticket 9 auf 'Gefixt'.
-- Schreibe dann einen Kommentar zu Ticket 9 mit benutzer_id 999 (diese Person gibt es nicht),
-- intern = 1, Text 'Fehler behoben, bitte prüfen.'. Es kommt ein Fremdschlüsselfehler.
-- Zeige danach den Status von Ticket 9. Gehe dann mit ROLLBACK zurück und zeige den Status noch einmal.
-- Erwartet: Fehler 1452. Im ersten SELECT steht (nur in Deiner Sitzung!) noch 'Gefixt', nach ROLLBACK wieder 'In Arbeit'.
-- Merke: MariaDB rollt bei einem Fehler nur den fehlgeschlagenen Befehl zurück, nicht die ganze Transaktion.

START TRANSACTION;
UPDATE ticket 
SET status = 'Gefixt' 
WHERE id = 9;
INSERT INTO kommentar (ticket_id, benutzer_id, text, intern)
VALUES (9,999,'Fehler behoben, Status auf Gefixt gesetzt.',1);
ROLLBACK;
SELECT id, status FROM ticket WHERE id =9;

-- AUFGABE 3b: Der Erfolgsfall. Dieselben Schritte, aber mit benutzer_id 6 und mit COMMIT.
-- Prüfe danach Status und Kommentare von Ticket 9.
-- Erwartet: Ticket 9 hat den Status 'Gefixt', die Zahl der Kommentare insgesamt steigt von 337 auf 338.

START TRANSACTION;
UPDATE ticket 
SET status = 'Gefixt' 
WHERE id = 9;
INSERT INTO kommentar (ticket_id, benutzer_id, text, intern)
VALUES (9,6,'Fehler behoben, Status auf Gefixt gesetzt.',1);
COMMIT;
SELECT id, status FROM ticket WHERE id =9;
SELECT COUNT(*) FROM kommentar;
-- ---------------------------------------------------------------------------
-- TEIL 4: Zwei Sitzungen gleichzeitig (Anforderung F-05)
-- ---------------------------------------------------------------------------
-- Öffne zwei Konsolenfenster A und B. Beide: mysql -u root ticketsystem (volle Pfade siehe oben).
-- Ticket 6 hat den Status 'Bestätigt' und keinen Bearbeiter. Paul Schmitt (Benutzer 6, Fenster A)
-- und Nina Roth (Benutzer 7, Fenster B) wollen es gleichzeitig übernehmen.
-- Vor jedem Szenario stellst Du Ticket 6 zurück (in einem der Fenster):
--   UPDATE ticket SET bearbeiter_id = NULL, status = 'Bestätigt' WHERE id = 6;
-- Das Übernehmen bedeutet: bearbeiter_id setzen und Status 'In Arbeit'.

-- AUFGABE 4a: Szenario 1, ohne Sperre. Arbeite in dieser Reihenfolge:
--   A: START TRANSACTION;  A: SELECT id, status, bearbeiter_id FROM ticket WHERE id = 6;
--   B: START TRANSACTION;  B: SELECT id, status, bearbeiter_id FROM ticket WHERE id = 6;
--   A: UPDATE ticket SET bearbeiter_id = 6, status = 'In Arbeit' WHERE id = 6;  A: COMMIT;
--   B: UPDATE ticket SET bearbeiter_id = 7, status = 'In Arbeit' WHERE id = 6;  B: COMMIT;
-- Wer ist am Ende Bearbeiter? Schreibe die Antwort als Kommentar darunter und erkläre sie.
-- Erwartet: Beide SELECTs zeigen 'Bestätigt' ohne Bearbeiter. Bei B kommt keine Fehlermeldung.
-- Am Ende ist Nina (7) Bearbeiterin, Pauls Übernahme ist still verloren gegangen (lost update).

--A:
START TRANSACTION;  
SELECT id, status, bearbeiter_id FROM ticket WHERE id = 6;
 
--B:
START TRANSACTION;
SELECT id, status, bearbeiter_id FROM ticket WHERE id = 6;
 
--A:
UPDATE ticket SET bearbeiter_id = 6, status = 'In Arbeit' WHERE id = 6;  
COMMIT;
 
--B:
UPDATE ticket SET bearbeiter_id = 7, status = 'In Arbeit' WHERE id = 6;  
COMMIT;
 
--> Ticket Nr 6 wird bearbeitet von: BenutzerID 7
--> Der letzte Commit hat den ersten commit überschrieben.
 
 
--> reset
UPDATE ticket SET bearbeiter_id = NULL, status = 'Bestätigt' WHERE id = 6;

-- AUFGABE 4b: Szenario 2, mit Sperre (SELECT ... FOR UPDATE). Zuerst Ticket 6 zurückstellen. Dann:
--   A: START TRANSACTION;  A: SELECT id, status, bearbeiter_id FROM ticket WHERE id = 6 FOR UPDATE;
--   B: START TRANSACTION;  B: SELECT id, status, bearbeiter_id FROM ticket WHERE id = 6 FOR UPDATE;
--      (Was passiert in Fenster B? Warte ein paar Sekunden.)
--   A: UPDATE ticket SET bearbeiter_id = 6, status = 'In Arbeit' WHERE id = 6;  A: COMMIT;
--      (Was passiert jetzt in Fenster B? Was zeigt das SELECT dort?)
--   B: ROLLBACK;
-- Erwartet: Das SELECT in B hängt, bis A das COMMIT ausführt. Dann zeigt B 'In Arbeit' mit Bearbeiter 6
-- und weiß: Das Ticket ist weg. B beendet seine Transaktion mit ROLLBACK, ohne etwas zu ändern.
-- Wartet B länger als 50 Sekunden, kommt ERROR 1205 (Lock wait timeout exceeded).

--> A:
 START TRANSACTION;  
 SELECT id, status, bearbeiter_id FROM ticket WHERE id = 6 FOR UPDATE;
 
 
--> B:
START TRANSACTION;
SELECT id, status, bearbeiter_id FROM ticket WHERE id = 6 FOR UPDATE;
--      (Was passiert in Fenster B? Warte ein paar Sekunden.)
--->   Transaktion B wartet auf Transaktopn A (durch das FOR UPDATE)
--->   ich warte ...
--->   Ich erwarte einen timeout... aber ich warte noch ...
--->   Fertig gewartet:
--->   ERROR 1205 (HY000): Lock wait timeout exceeded; try restarting transaction
-->A:
UPDATE ticket SET bearbeiter_id = 6, status = 'In Arbeit' WHERE id = 6;
COMMIT;
--      (Was passiert jetzt in Fenster B? Was zeigt das SELECT dort?)
-->     Die Aufgabe hat imo nicht davon gesprochen dass ich die Transaktion in A erneut ausführen soll
-->        Damit B auf Ende von A wartet und dann die Transaktion durchführt,
-->        aber SELECT bearbeiter_id from ticket where id=6;  resultiert in: bearbeiter_id -> 6
--B:
ROLLBACK;
--> Auch nach dem Rollback bearbeiter_id 6

-- AUFGABE 4c: Szenario 3, bedingtes UPDATE ohne eigene Sperre. Zuerst Ticket 6 zurückstellen. Dann in
-- Fenster A und B nacheinander (ohne START TRANSACTION, jeder Befehl ist ein einzelnes UPDATE):
--   UPDATE ticket SET bearbeiter_id = 6, status = 'In Arbeit'
--    WHERE id = 6 AND bearbeiter_id IS NULL AND status = 'Bestätigt';
--   SELECT ROW_COUNT();
-- (in B mit bearbeiter_id = 7). Wie viele Zeilen werden geändert? Was heißt das für B?
-- Erwartet: A ändert 1 Zeile, B ändert 0 Zeilen. 0 bedeutet: Das Ticket war schon vergeben.

--> reset command?  ??? UPDATE ticket SET bearbeiter_id = NULL, status = 'Bestätigt' WHERE id = 6;
UPDATE ticket
SET bearbeiter_id = 6, status = 'In Arbeit'
WHERE id = 6 AND bearbeiter_id IS NULL AND status = 'Bestätigt';
SELECT ROW_COUNT();
 
UPDATE ticket SET bearbeiter_id = 7, status = 'In Arbeit'
WHERE id = 6 AND bearbeiter_id IS NULL AND status = 'Bestätigt';
SELECT ROW_COUNT();
 
---> Erster durchlauf:  0 rows effected...
---> nach reset command
--> A:
--> rows matched: 1
--> ROW_COUNT: 1
--> B:
--> rows matched: 0
--> ROW_COUNT 1

-- ---------------------------------------------------------------------------
-- ZUSATZ (für Schnelle)
-- ---------------------------------------------------------------------------

-- ZUSATZ A: Deadlock. Zwei Sitzungen sperren zwei Tickets in umgekehrter Reihenfolge:
--   A: START TRANSACTION;  A: UPDATE ticket SET titel = titel WHERE id = 6;
--   B: START TRANSACTION;  B: UPDATE ticket SET titel = titel WHERE id = 7;
--   A: UPDATE ticket SET titel = titel WHERE id = 7;   (A wartet)
--   B: UPDATE ticket SET titel = titel WHERE id = 6;   (jetzt wartet jeder auf den anderen)
-- Erwartet: Eine Sitzung bekommt sofort ERROR 1213 (Deadlock found when trying to get lock) und ihre
-- Transaktion wird zurückgerollt. Die andere läuft weiter. Beende sie mit COMMIT.
--
-- ZUSATZ B: Isolationsstufe. Fenster A: SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
-- START TRANSACTION; SELECT status FROM ticket WHERE id = 9;
-- Fenster B (ohne Transaktion): UPDATE ticket SET status = 'Verifiziert' WHERE id = 9;
-- Fenster A: SELECT status FROM ticket WHERE id = 9; Was ändert sich im Vergleich zur Standardstufe
-- REPEATABLE READ? (Prüfe mit SELECT @@tx_isolation;)
--
-- ZUSATZ C: Das nächste freie Ticket (ab MariaDB 10.6, prüfe mit SELECT VERSION();):
--   START TRANSACTION;
--   SELECT id FROM ticket WHERE status = 'Bestätigt' AND bearbeiter_id IS NULL ORDER BY id LIMIT 1 FOR UPDATE SKIP LOCKED;
-- Probiere es in A und in B nacheinander, ohne COMMIT in A. Welche Tickets bekommen A und B?
-- Erwartet: A bekommt das kleinste freie Ticket, B das nächste. SKIP LOCKED überspringt gesperrte Zeilen.
