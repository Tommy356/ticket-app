-- ===========================================================================
-- prozeduren.sql – Stored Procedures der Ticket-App (Tag 6)
-- ===========================================================================
-- Eine Stored Procedure (gespeicherte Prozedur) ist ein Programm, das in der Datenbank liegt und
-- mit CALL aufgerufen wird. Anders als ein Trigger läuft sie nicht von selbst, sondern nur auf Aufruf.
-- Sie bündelt Regeln und Schritte an einer Stelle. Dann gelten die Regeln für jede Anwendung,
-- ob PHP, die Konsole oder ein anderes Programm.
--
-- Voraussetzung: sql/reset.sql ist gelaufen (die Tabelle status_uebergang muss existieren) und sql/trigger.sql.
-- Starte mysql als root im Projektordner:  SOURCE sql/prozeduren.sql;
-- Weil reset.sql die ganze Datenbank löscht, verschwinden dabei auch die Procedures.
-- Führe diese Datei nach jedem Reset erneut aus (oder nutze sql/alles.sql).
-- Mit DROP PROCEDURE IF EXISTS vor jedem CREATE PROCEDURE darfst Du die Datei beliebig oft ausführen.
--
-- DELIMITER: wie bei den Triggern (Tag 5). Das ist ein Befehl der mysql-Konsole, nicht von SQL.
--
-- Parameter: IN = Wert geht hinein (Standard), OUT = Wert kommt heraus, INOUT = beides.
-- Fehler: Mit SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = ... melden wir einen Fehler mit eigenem Text.
--   MESSAGE_TEXT nimmt nur Text oder eine Variable, keinen Ausdruck wie CONCAT(). Baue den Text vorher in einer Variablen.
-- Aufräumen bei Fehlern: DECLARE EXIT HANDLER FOR SQLEXCEPTION nimmt die Transaktion zurück (ROLLBACK)
--   und gibt den Fehler mit RESIGNAL unverändert weiter.
--
-- Wer handelt? Wie bei den Triggern setzen wir @benutzer_id, damit statushistorie und audit_log die Person kennen.
--
-- Sicherheit: Eine Procedure läuft standardmäßig mit den Rechten ihres Erstellers (SQL SECURITY DEFINER),
-- hier also root. Das Konto u_support darf nicht direkt in ticket schreiben (Tag 3), darf aber
-- CALL sp_status_wechsel ausführen. Das Recht EXECUTE steht in sql/rechte.sql.
-- ===========================================================================

SET NAMES utf8mb4;
USE ticketsystem;

DELIMITER //

-- AUFGABE 2 (Tag 6): sp_status_wechsel – prüft einen Statuswechsel und führt ihn aus (F-09, F-06).
-- Parameter: p_ticket_id INT, p_neuer_status VARCHAR(20), p_benutzer_id INT, p_kommentar TEXT.
-- (Abweichung vom Anforderungsdokument: Der vierte Parameter p_kommentar ist neu. Der Kommentar gehört zum Wechsel,
--  F-06: Status und Kommentar gemeinsam oder gar nicht.)
-- Ablauf (jeder Verstoß ist ein SIGNAL mit eigener Meldung, danach passiert nichts):
--   1. START TRANSACTION, SET @benutzer_id = p_benutzer_id.
--   2. Ticket lesen und sperren: SELECT status INTO v_status ... FOR UPDATE. Gibt es das Ticket nicht,
--      bleibt v_status NULL: Meldung 'Das Ticket gibt es nicht.'
--   3. Rolle der Person lesen (benutzer.rolle). Gibt es die Person nicht: 'Die Person gibt es nicht.'
--   4. Den Wechsel in status_uebergang suchen (von_status = v_status, nach_status = p_neuer_status) und
--      rolle und kommentar_pflicht lesen. Gibt es keine Zeile: Der Wechsel von X nach Y ist nicht erlaubt.
--   5. Gehört der Wechsel einer anderen Rolle: 'Diesen Wechsel darf nur die Rolle X ausführen.'
--   6. Ist kommentar_pflicht = 1 und der Kommentar leer: 'Für diesen Wechsel ist ein Kommentar Pflicht.'
--   7. Von Bestätigt nach In Arbeit nur über sp_ticket_uebernehmen (dort wird auch der Bearbeiter gesetzt).
--   8. Ticket aktualisieren, internen Kommentar schreiben, COMMIT.
-- Fehlerbehandlung: DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
-- Prüfung: siehe Arbeitsauftrag (Tickets 1 bis 5 und 7).

DROP PROCEDURE IF EXISTS sp_status_wechsel//
-- Schreibe hier CREATE PROCEDURE sp_status_wechsel(...) ... END//


-- AUFGABE 3 (Tag 6): sp_ticket_uebernehmen – die Logik von Tag 4 als Procedure (F-05).
-- Parameter: p_ticket_id INT, p_benutzer_id INT.
-- Ablauf, jeder Verstoß ist ein SIGNAL mit eigener Meldung:
--   1. START TRANSACTION, SET @benutzer_id = p_benutzer_id.
--   2. Ticket lesen und sperren: status und bearbeiter_id mit SELECT ... INTO ... FOR UPDATE.
--      Gibt es das Ticket nicht (v_status IS NULL): 'Das Ticket gibt es nicht.'
--   3. Rolle der Person lesen. Ist sie nicht 'Entwicklung': 'Nur die Entwicklung darf Tickets übernehmen.'
--   4. Ist der Status nicht 'Bestätigt' oder gibt es schon einen Bearbeiter:
--      'Das Ticket ist nicht mehr frei. Jemand anderes war schneller.'
--   5. Ticket zuordnen (bearbeiter_id), Status 'In Arbeit', internen Kommentar 'Ticket übernommen.' schreiben, COMMIT.
-- Gleiche Fehlerbehandlung wie oben.

DROP PROCEDURE IF EXISTS sp_ticket_uebernehmen//
-- Schreibe hier CREATE PROCEDURE sp_ticket_uebernehmen(...) ... END//

DELIMITER ;
