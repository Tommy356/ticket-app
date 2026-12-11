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

-- ---------------------------------------------------------------------------
-- AUFGABE 2 (Tag 5): Trigger tr_ticket_ai (AFTER INSERT) – der erste Eintrag im Verlauf und im Protokoll.
-- Richtzeit: 60 Minuten für die Aufgaben 2 bis 5 zusammen.
-- ---------------------------------------------------------------------------
-- Wann läuft er? Nachdem ein neues Ticket gespeichert wurde. Weil das Ticket schon gespeichert ist, gibt es
-- seine Nummer: NEW.id. (In einem BEFORE INSERT wäre die Nummer noch nicht vergeben.)
-- Was tut er? Er schreibt zwei Zeilen, mit zwei INSERT-Befehlen im BEGIN ... END-Block:
--   - statushistorie bekommt eine Zeile: ticket_id = NEW.id, alter_status NULL (es gab keinen früheren Status),
--     neuer_status = NEW.status, benutzer_id = die Person der Anwendung, ersatzweise der Ersteller:
--     COALESCE(@benutzer_id, NEW.ersteller_id). COALESCE nimmt den ersten Wert, der nicht NULL ist.
--   - audit_log bekommt eine Zeile: tabelle 'ticket', datensatz_id = NEW.id, aktion 'INSERT',
--     dieselbe benutzer_id, details = 'Titel: ' und der Titel (CONCAT).
-- Aufbau: CREATE TRIGGER tr_ticket_ai AFTER INSERT ON ticket FOR EACH ROW BEGIN ... END//
-- Prüfung (in der mysql-Konsole):
--   INSERT INTO ticket (titel, beschreibung, status, schweregrad, ersteller_id, projekt_id)
--   VALUES ('Login hängt nach Passwortwechsel', 'Test', 'Neu', 'mittel', 1, 1);
--   SET @tid = LAST_INSERT_ID();
--   SELECT alter_status, neuer_status, benutzer_id FROM statushistorie WHERE ticket_id = @tid;
--   SELECT aktion, benutzer_id, details FROM audit_log WHERE datensatz_id = @tid;
-- Erwartet: In der Historie eine Zeile (leer -> Neu, Person 1, also der Ersteller). Im Protokoll eine Zeile
-- INSERT mit "Titel: Login hängt nach Passwortwechsel".

DROP TRIGGER IF EXISTS tr_ticket_ai//
-- Schreibe hier CREATE TRIGGER tr_ticket_ai ... END//
CREATE TRIGGER tr_ticket_ai AFTER INSERT ON ticket FOR EACH ROW 
BEGIN 
    SET @user = COALESCE(@benutzer_id, NEW.ersteller_id);
    INSERT INTO statushistorie (ticket_id, alter_status, neuer_status, benutzer_id)
    VALUES (NEW.id, NULL, NEW.status, @user);
    INSERT INTO audit_log (tabelle, datensatz_id, aktion, benutzer_id, details )
    VALUES ('ticket', NEW.id, 'INSERT', @user, CONCAT('Titel: ', NEW.titel));
END//

--> Test erfolgreich (bis auf das fehlende ä, ich hab aber utf8 angelegt.. hm.. )

-- ---------------------------------------------------------------------------
-- AUFGABE 3 (Tag 5): Trigger tr_ticket_au (AFTER UPDATE) – Statushistorie und Änderungsprotokoll (F-07, F-08).
-- Das ist der Kern des Tages.
-- ---------------------------------------------------------------------------
-- Wann läuft er? Nach jedem UPDATE einer Ticketzeile. OLD ist der Zustand vorher, NEW der Zustand nachher.
-- Was tut er? Er erledigt zwei Dinge, die Du nacheinander in einen BEGIN ... END-Block schreibst:
--   Teil 1, Statushistorie: Hat sich der Status geändert (OLD.status <> NEW.status), schreibe eine Zeile in
--     statushistorie: ticket_id = NEW.id, alter_status = OLD.status, neuer_status = NEW.status,
--     benutzer_id = @benutzer_id. Ändert sich nur der Titel, entsteht hier keine Zeile.
--   Teil 2, Änderungsprotokoll: Baue in einer Variablen v_aenderung einen Text, der beschreibt, was sich
--     geändert hat, und schreibe ihn, falls er nicht leer ist, in audit_log (aktion 'UPDATE').
--     Geprüft werden status, bearbeiter_id, schweregrad und titel.
--     Beispieltext: status: Bestätigt -> In Arbeit; bearbeiter_id: leer -> 6
--     Für jedes Feld ein IF(Bedingung, Text, NULL) und alles mit CONCAT_WS('; ', ...) verbinden.
--     Der Titel wird nur als "titel geaendert" vermerkt (der Text selbst wäre zu lang).
-- Tipps: DECLARE v_aenderung VARCHAR(500); muss ganz am Anfang des BEGIN-Blocks stehen.
--        CONCAT_WS('; ', a, b, c) verbindet Texte mit Trennzeichen und überspringt NULL.
--        bearbeiter_id darf NULL sein. Vergleiche mit NOT (OLD.bearbeiter_id <=> NEW.bearbeiter_id),
--        denn = und <> liefern bei NULL weder wahr noch falsch.
--        IFNULL(x, 'leer') ersetzt NULL durch einen Text.
--        Ein Trigger auf ticket darf ticket nicht selbst ändern (ERROR 1442). In AFTER-Triggern schreibst
--        Du nur in andere Tabellen.
-- Prüfung (mit dem Ticket @tid aus Aufgabe 2):
--   SET @benutzer_id = 6;
--   UPDATE ticket SET status = 'Bestätigt' WHERE id = @tid;
--   UPDATE ticket SET bearbeiter_id = 6, status = 'In Arbeit' WHERE id = @tid;
--   SELECT alter_status, neuer_status, benutzer_id FROM statushistorie WHERE ticket_id = @tid ORDER BY id;
--   SELECT aktion, benutzer_id, details FROM audit_log WHERE datensatz_id = @tid ORDER BY id;
-- Erwartet: statushistorie 3 Zeilen (leer -> Neu mit Person 1, Neu -> Bestätigt mit Person 6,
-- Bestätigt -> In Arbeit mit Person 6). audit_log 3 Zeilen: INSERT "Titel: ...",
-- UPDATE "status: Neu -> Bestätigt", UPDATE "status: Bestätigt -> In Arbeit; bearbeiter_id: leer -> 6".
-- (Der zweite UPDATE setzt bearbeiter_id gleich mit, damit er auch nach der BEFORE-Regel aus 5b angenommen wird.)

--> KI ... Sorry, ich weiß das Arbeitsleben kann auch hart und stressig sein, mein Ziel hier ist aber lernen und nicht Geld verdienen. 
-->        Mich killt schon die Masse an Text ... "KI Antworte bitte extrem kurz und knapp" - hat mir privat viel Aufwand gespart.
-->        Antwort durchgelesen und verstanden, 

DROP TRIGGER IF EXISTS tr_ticket_au//

CREATE TRIGGER tr_ticket_au
AFTER UPDATE ON ticket
FOR EACH ROW
BEGIN
    DECLARE v_aenderung VARCHAR(500);

    -- Benutzer bestimmen
    SET @user = @benutzer_id;

    -- Teil 1: Statushistorie
    IF OLD.status <> NEW.status THEN
        INSERT INTO statushistorie
            (ticket_id, alter_status, neuer_status, benutzer_id)
        VALUES
            (NEW.id, OLD.status, NEW.status, @user);
    END IF;

    -- Teil 2: Änderungen zusammensetzen
    SET v_aenderung = CONCAT_WS('; ',
        IF(OLD.status <> NEW.status,
            CONCAT('status: ', OLD.status, ' -> ', NEW.status), NULL),

        IF(NOT (OLD.bearbeiter_id <=> NEW.bearbeiter_id),
            CONCAT('bearbeiter_id: ',
                IFNULL(OLD.bearbeiter_id, 'leer'),
                ' -> ',
                IFNULL(NEW.bearbeiter_id, 'leer')), NULL),

        IF(OLD.schweregrad <> NEW.schweregrad,
            CONCAT('schweregrad: ', OLD.schweregrad, ' -> ', NEW.schweregrad), NULL),

        IF(OLD.titel <> NEW.titel,
            'titel geaendert', NULL)
    );

    -- Nur protokollieren, wenn sich etwas geändert hat
    IF v_aenderung IS NOT NULL AND v_aenderung <> '' THEN
        INSERT INTO audit_log
            (tabelle, datensatz_id, aktion, benutzer_id, details)
        VALUES
            ('ticket', NEW.id, 'UPDATE', @user, v_aenderung);
    END IF;

END//


--> KOntrolliert OK


-- ---------------------------------------------------------------------------
-- AUFGABE 4 (Tag 5): Trigger tr_ticket_ad (AFTER DELETE) – gelöschte Tickets bleiben im Protokoll.
-- ---------------------------------------------------------------------------
-- Wann läuft er? Nachdem ein Ticket gelöscht wurde. Bei DELETE gibt es nur OLD (den gelöschten Zustand), kein NEW.
-- Was tut er? Er schreibt eine Zeile in audit_log: tabelle 'ticket', datensatz_id = OLD.id, aktion 'DELETE',
-- benutzer_id = @benutzer_id, details = 'Titel: ', der Titel, ', Status: ' und der Status (jeweils OLD.), mit CONCAT.
-- Warum hier und nicht im Verlauf? Der Verlauf in statushistorie verschwindet mit dem Ticket (ON DELETE CASCADE).
-- audit_log hat keinen Fremdschlüssel und bleibt.
-- Prüfung (mit dem Ticket @tid aus den Aufgaben 2 und 3):
--   DELETE FROM ticket WHERE id = @tid;
--   SELECT COUNT(*) FROM statushistorie WHERE ticket_id = @tid;     -- 0, der Verlauf ist mitgelöscht
--   SELECT aktion, details FROM audit_log WHERE datensatz_id = @tid ORDER BY id;
-- Erwartet: Im Protokoll bleiben die Zeilen. Die letzte lautet DELETE mit "Titel: ..., Status: In Arbeit".

DROP TRIGGER IF EXISTS tr_ticket_ad//

CREATE TRIGGER tr_ticket_ad AFTER DELETE ON ticket FOR EACH ROW
BEGIN
    INSERT INTO audit_log (tabelle, datensatz_id, aktion, benutzer_id, details)
    VALUES ('ticket', OLD.id, 'DELETE', @benutzer_id, CONCAT('Titel: ', OLD.titel, ', Status: ', OLD.status));
END//


-- ---------------------------------------------------------------------------
-- AUFGABE 5 (Tag 5): Zwei BEFORE-Trigger – Regeln prüfen, bevor etwas gespeichert wird.
-- ---------------------------------------------------------------------------
-- Ein BEFORE-Trigger darf die Werte in NEW noch ändern (SET NEW.spalte = ...) und mit SIGNAL die ganze
-- Änderung abbrechen. Das geht nur in BEFORE: In einem AFTER-Trigger ist alles schon gespeichert
-- (SET NEW... dort gibt ERROR 1362). Bei einem Abbruch wird nichts gespeichert, auch die AFTER-Trigger laufen nicht.
-- Das Wort SIGNAL löst einen Fehler mit einer eigenen Meldung aus: ERROR 1644 (45000). Das ist gewollt.
--
-- 5a: tr_ticket_bi (BEFORE INSERT): Entferne Leerzeichen am Anfang und Ende des Titels
--     (SET NEW.titel = TRIM(NEW.titel);). Ist der Titel danach kürzer als 5 Zeichen
--     (CHAR_LENGTH(NEW.titel) < 5), brich ab:
--     SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Der Titel muss mindestens 5 Zeichen lang sein.';
--
-- 5b: tr_ticket_bu (BEFORE UPDATE): Wechselt ein Ticket auf den Status 'In Arbeit' (neu: NEW.status = 'In Arbeit',
--     vorher nicht: OLD.status <> 'In Arbeit') und hat keinen Bearbeiter (NEW.bearbeiter_id IS NULL), brich ab mit
--     SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ein Ticket kann nur mit Bearbeiter auf In Arbeit gesetzt werden.';
-- Prüfung:
--   UPDATE ticket SET status = 'In Arbeit' WHERE id = 7;   -- ERROR 1644 (45000), Ticket 7 hat keinen Bearbeiter
--   INSERT INTO ticket (titel, beschreibung, status, schweregrad, ersteller_id, projekt_id)
--   VALUES ('  ab ', 'x', 'Neu', 'mittel', 1, 1);              -- ERROR 1644 (45000), nach TRIM nur 2 Zeichen
--   SELECT status, bearbeiter_id FROM ticket WHERE id = 7;     -- Bestätigt, NULL (unverändert)
-- Hinweis: Diese beiden Regeln sind eine Ergänzung zum Üben von BEFORE-Triggern. Welche Statuswechsel insgesamt
-- erlaubt sind, regeln wir an Tag 6 mit einem Zustandsautomaten.
--
-- Alle Trigger prüfen, wenn Du fertig bist (erwartet sind fünf Zeilen: tr_ticket_ad, _ai, _au, _bi, _bu):
--   SELECT trigger_name, action_timing, event_manipulation FROM information_schema.triggers
--    WHERE trigger_schema = 'ticketsystem' AND event_object_table = 'ticket' ORDER BY trigger_name;
--
-- Typische Fehler bei den Aufgaben 2 bis 5:
--   Konsole hängt (-> am Zeilenanfang)  Das Ende des Befehls wurde nicht erkannt: DELIMITER // oder das // am Ende
--        fehlt. Abbrechen mit \c. (Beim Laden der Datei per SOURCE ist das schon richtig gesetzt.)
--   ERROR 1064 beim CREATE TRIGGER  Strichpunkt nach END IF oder nach einem INSERT vergessen, oder DECLARE
--        steht nicht ganz am Anfang des BEGIN-Blocks.
--   ERROR 1362 (HY000)  SET NEW... in einem AFTER-Trigger. Dafür braucht es BEFORE.
--   ERROR 1442  Ein Trigger auf ticket ändert selbst ticket. Das ist verboten.
--   Nichts im Verlauf oder Protokoll  Der Trigger existiert nicht (SHOW TRIGGERS;) oder reset.sql allein wurde
--        ausgeführt: Danach gibt es keine Trigger mehr. SOURCE sql/alles.sql; nehmen.
--   Person fehlt (NULL)  @benutzer_id war nicht gesetzt oder in einer anderen Verbindung. In der Konsole mit
--        SET @benutzer_id = 6; setzen, in PHP siehe Aufgabe 6.
--   Der bearbeiter-Vergleich liefert nichts  <> statt <=> bei NULL.
--   Eintrag fehlt nach einer Ticketänderung  Die Änderung kam vor dem Anlegen des Triggers. Trigger wirken nicht rückwirkend.

DROP TRIGGER IF EXISTS tr_ticket_bi//

CREATE TRIGGER tr_ticket_bi
BEFORE INSERT ON ticket
FOR EACH ROW
BEGIN
    SET NEW.titel = TRIM(NEW.titel);

    IF CHAR_LENGTH(NEW.titel) < 5 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Der Titel muss mindestens 5 Zeichen lang sein.';
    END IF;
END//

DROP TRIGGER IF EXISTS tr_ticket_bu//

CREATE TRIGGER tr_ticket_bu
BEFORE UPDATE ON ticket
FOR EACH ROW
BEGIN
    IF NEW.status = 'In Arbeit'
       AND OLD.status <> 'In Arbeit'
       AND NEW.bearbeiter_id IS NULL THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ein Ticket kann nur mit Bearbeiter auf In Arbeit gesetzt werden.';

    END IF;
END//

DELIMITER ;
