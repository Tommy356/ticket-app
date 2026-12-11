-- ===========================================================================
-- trigger.sql – Trigger der Ticket-App (Tag 5)
-- ===========================================================================
-- Ein Trigger ist ein kleines Programm in der Datenbank. Die Datenbank führt es automatisch aus,
-- wenn in einer Tabelle ein Datensatz eingefügt (INSERT), geändert (UPDATE) oder gelöscht (DELETE) wird.
-- Voraussetzung: sql/reset.sql ist gelaufen (die Tabellen statushistorie und audit_log müssen existieren).
-- Starte mysql als root im Projektordner:  SOURCE sql/trigger.sql;
-- Weil reset.sql die ganze Datenbank löscht, verschwinden dabei auch die Trigger.
-- Führe diese Datei nach jedem Reset erneut aus (oder nutze sql/alles.sql).
-- Mit DROP TRIGGER IF EXISTS vor jedem CREATE TRIGGER darfst Du die Datei beliebig oft ausführen.
--
-- DELIMITER: Ein Trigger mit mehreren Befehlen enthält selbst Semikolons. Damit die Konsole nicht
-- beim ersten Semikolon abbricht, stellen wir das Ende-Zeichen auf // um und danach wieder auf ; zurück.
-- DELIMITER ist ein Befehl der mysql-Konsole, kein SQL. In PHP gibt es ihn nicht.
--
-- NEW und OLD: In einem Trigger heißt der neue Zustand der Zeile NEW (bei INSERT und UPDATE),
-- der alte Zustand OLD (bei UPDATE und DELETE). Beispiel: OLD.status und NEW.status.
--
-- Wer hat gehandelt? Ein Trigger kennt die Person der Anwendung nicht (USER() wäre bei uns immer root).
-- Deshalb setzt die Anwendung vor der Änderung eine Sitzungsvariable: SET @benutzer_id = 6;
-- Der Trigger liest sie. Ist sie nicht gesetzt, ist @benutzer_id NULL.
-- ===========================================================================

SET NAMES utf8mb4;
USE ticketsystem;

DELIMITER //

-- AUFGABE 2 (Tag 5): Trigger tr_ticket_ai (AFTER INSERT) – der erste Eintrag im Verlauf und im Protokoll.
-- Wenn ein neues Ticket angelegt wird:
--   - statushistorie bekommt eine Zeile: alter_status NULL, neuer_status = NEW.status,
--     benutzer_id = die Person der Anwendung, ersatzweise der Ersteller (COALESCE(@benutzer_id, NEW.ersteller_id)).
--   - audit_log bekommt eine Zeile: tabelle 'ticket', datensatz_id = NEW.id, aktion 'INSERT',
--     dieselbe benutzer_id, details = 'Titel: ' und der Titel.
-- Prüfung: Ein neues Ticket anlegen (siehe Arbeitsauftrag), dann in beiden Tabellen je eine Zeile.

DROP TRIGGER IF EXISTS tr_ticket_ai//
-- Schreibe hier CREATE TRIGGER tr_ticket_ai ... END//


-- AUFGABE 3 (Tag 5): Trigger tr_ticket_au (AFTER UPDATE) – Statushistorie und Änderungsprotokoll (F-07, F-08).
-- Bei jeder Änderung an einem Ticket:
--   - Hat sich der Status geändert (OLD.status <> NEW.status), schreibe eine Zeile in statushistorie:
--     ticket_id = NEW.id, alter_status = OLD.status, neuer_status = NEW.status, benutzer_id = @benutzer_id.
--   - Baue in einer Variablen v_aenderung einen Text, der beschreibt, was sich geändert hat, und schreibe,
--     falls der Text nicht leer ist, eine Zeile in audit_log (aktion 'UPDATE'). Geprüft werden
--     status, bearbeiter_id, schweregrad und titel. Beispieltext: status: Bestätigt -> In Arbeit; bearbeiter_id: leer -> 6
-- Tipps: DECLARE v_aenderung VARCHAR(500); muss ganz am Anfang des BEGIN-Blocks stehen.
--        CONCAT_WS('; ', a, b, c) verbindet Texte mit Trennzeichen und überspringt NULL.
--        bearbeiter_id darf NULL sein. Vergleiche mit NOT (OLD.bearbeiter_id <=> NEW.bearbeiter_id),
--        denn = und <> liefern bei NULL weder wahr noch falsch.
--        IFNULL(x, 'leer') ersetzt NULL durch einen Text.

DROP TRIGGER IF EXISTS tr_ticket_au//
-- Schreibe hier CREATE TRIGGER tr_ticket_au ... END//


-- AUFGABE 4 (Tag 5): Trigger tr_ticket_ad (AFTER DELETE) – gelöschte Tickets bleiben im Protokoll.
-- Schreibe eine Zeile in audit_log: tabelle 'ticket', datensatz_id = OLD.id, aktion 'DELETE',
-- benutzer_id = @benutzer_id, details = 'Titel: ', der Titel, ', Status: ' und der Status (jeweils OLD.).
-- Prüfung: Ein neues Ticket anlegen und wieder löschen. Das Protokoll behält beide Zeilen.

DROP TRIGGER IF EXISTS tr_ticket_ad//
-- Schreibe hier CREATE TRIGGER tr_ticket_ad ... END//


-- AUFGABE 5 (Tag 5): Zwei BEFORE-Trigger – Regeln prüfen, bevor etwas gespeichert wird.
-- Ein BEFORE-Trigger darf die Werte in NEW noch ändern und mit SIGNAL die ganze Änderung abbrechen.
--
-- 5a: tr_ticket_bi (BEFORE INSERT): Entferne Leerzeichen am Anfang und Ende des Titels
--     (SET NEW.titel = TRIM(NEW.titel);). Ist der Titel danach kürzer als 5 Zeichen
--     (CHAR_LENGTH(NEW.titel) < 5), brich ab:
--     SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Der Titel muss mindestens 5 Zeichen lang sein.';
--
-- 5b: tr_ticket_bu (BEFORE UPDATE): Wechselt ein Ticket auf den Status 'In Arbeit' (neu: NEW.status = 'In Arbeit',
--     vorher nicht: OLD.status <> 'In Arbeit') und hat keinen Bearbeiter (NEW.bearbeiter_id IS NULL), brich ab mit
--     SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ein Ticket kann nur mit Bearbeiter auf In Arbeit gesetzt werden.';
-- Prüfung: UPDATE ticket SET status = 'In Arbeit' WHERE id = 7;  -- ERROR 1644 (45000), Ticket 7 hat keinen Bearbeiter

DROP TRIGGER IF EXISTS tr_ticket_bi//
-- Schreibe hier CREATE TRIGGER tr_ticket_bi ... END//

DROP TRIGGER IF EXISTS tr_ticket_bu//
-- Schreibe hier CREATE TRIGGER tr_ticket_bu ... END//

DELIMITER ;
