-- ===========================================================================
-- trigger_uebung.sql – Trigger von Hand üben (Tag 5)
-- ===========================================================================
-- Hier übst Du Trigger an einer kleinen Übungstabelle, bevor Du sie auf die Tickets anwendest.
-- Die Ticket-Tabellen bleiben unberührt. Alles läuft in der mysql-Konsole (wegen DELIMITER).
-- Starte mysql als root im Projektordner, wähle die Datenbank und führe TEIL 1 aus:
--   USE ticketsystem;
--   SOURCE sql/trigger_uebung.sql;
-- Danach schreibst Du die Trigger der Übungen A bis D (in diese Datei unter die Aufgabe oder direkt
-- in die Konsole) und führst die Prüfbefehle aus. Richtzeit für die Übungen A bis F: 40 Minuten.
-- Nicht in phpMyAdmin: DELIMITER gibt es nur in der mysql-Konsole. Schreibe die Antworten auf die Fragen in
-- B und E als Kommentar (-- Antwort: ...) unter die Aufgabe.
--
-- So sieht ein Trigger aus (Beispiel, das ist Übung A):
--   DELIMITER //
--   DROP TRIGGER IF EXISTS tr_lager_au//
--   CREATE TRIGGER tr_lager_au AFTER UPDATE ON uebung_lager FOR EACH ROW
--   BEGIN
--     IF OLD.bestand <> NEW.bestand THEN
--       INSERT INTO uebung_lager_log (artikel_id, alt, neu) VALUES (NEW.id, OLD.bestand, NEW.bestand);
--     END IF;
--   END//
--   DELIMITER ;
-- Tipps: Vergiss nach dem Trigger nicht DELIMITER ;  Sonst endet kein weiterer Befehl.
--        Hängt die Konsole nach dem CREATE TRIGGER (-> am Zeilenanfang)? Dann fehlt das // am Ende. Mit \c abbrechen.
--        Fehler 1064 beim CREATE TRIGGER: Strichpunkt nach END IF oder INSERT vergessen.
--        ERROR 1362 bei SET NEW...: In einem AFTER-Trigger geht das nicht, dafür braucht es BEFORE.
--        Nichts im Protokoll? Trigger nicht angelegt (SHOW TRIGGERS;) oder der Bestand hat sich nicht geändert. Die Übungstabellen verschwinden mit dem nächsten
-- SOURCE sql/reset.sql (oder sql/alles.sql).
-- ===========================================================================

SET NAMES utf8mb4;
USE ticketsystem;

-- TEIL 1: Übungstabellen. Ein kleines Lager und ein Protokoll dazu.
DROP TABLE IF EXISTS uebung_lager_log;
DROP TABLE IF EXISTS uebung_lager;

CREATE TABLE uebung_lager (
  id      INT AUTO_INCREMENT PRIMARY KEY,
  artikel VARCHAR(50) NOT NULL,
  bestand INT NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE uebung_lager_log (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  artikel_id INT NOT NULL,
  alt        INT NOT NULL,
  neu        INT NOT NULL,
  zeitpunkt  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO uebung_lager (artikel, bestand) VALUES ('Schrauben', 100), ('Muttern', 50);

SELECT * FROM uebung_lager;   -- 2 Zeilen: Schrauben 100, Muttern 50

-- ---------------------------------------------------------------------------
-- TEIL 2: Die Aufgaben. Schreibe Deine Trigger unter die jeweilige Aufgabe.
-- ---------------------------------------------------------------------------

-- ÜBUNG A: Trigger tr_lager_au (AFTER UPDATE auf uebung_lager). Ändert sich der Bestand
-- (OLD.bestand <> NEW.bestand), schreibe eine Zeile in uebung_lager_log: artikel_id = NEW.id, alt = OLD.bestand, neu = NEW.bestand.
-- Prüfung:
--   UPDATE uebung_lager SET bestand = bestand - 10 WHERE id = 1;
--   SELECT artikel_id, alt, neu FROM uebung_lager_log;      -- 1 Zeile: 1, 100, 90

-- Gerüst (die Lücke füllst Du; die Zeilen darunter mit -- am Anfang entfernen und in die Konsole oder unter die Aufgabe schreiben):
DELIMITER // 
  DROP TRIGGER IF EXISTS tr_lager_au //
  CREATE TRIGGER tr_lager_au AFTER UPDATE ON uebung_lager FOR EACH ROW
  BEGIN
    IF OLD.bestand <> NEW.bestand THEN
      INSERT INTO uebung_lager_log (artikel_id, alt, neu)
      VALUES (artikel_id, OLD.bestand, NEW.bestand) ;
    END IF;
  END //
DELIMITER ;

-- ÜBUNG B: Ändere beide Zeilen mit einem einzigen Befehl und zähle danach die Zeilen im Protokoll.
--   UPDATE uebung_lager SET bestand = bestand + 5;
--   SELECT COUNT(*) FROM uebung_lager_log;                   -- 3, denn der Trigger läuft für jede Zeile (FOR EACH ROW)
-- Schreibe die Antwort mit Begründung als Kommentar hierher:
-- Antwort: ...

 -- Ich habe auch nach längerem Suchen keine Frage gefunden, dafür aber eine Antwort: 3 Einträge, der Trigger läuft für jede Zeile. (2 neue, 1 schon vorhanden.)

-- ÜBUNG C: Trigger tr_lager_bu (BEFORE UPDATE auf uebung_lager). Wäre NEW.bestand kleiner als 0, brich mit
--   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Der Bestand darf nicht negativ werden.';
-- ab. Prüfung:
--   UPDATE uebung_lager SET bestand = bestand - 500 WHERE id = 1;   -- ERROR 1644 (45000)
--   SELECT bestand FROM uebung_lager WHERE id = 1;                   -- 95, unverändert
--   SELECT COUNT(*) FROM uebung_lager_log;                           -- 3, es kam kein neuer Eintrag dazu
-- Gerüst (die Lücke füllst Du; die Zeilen darunter mit -- am Anfang entfernen und in die Konsole oder unter die Aufgabe schreiben):
--   DELIMITER //
--   DROP TRIGGER IF EXISTS tr_lager_bu//
--   CREATE TRIGGER tr_lager_bu BEFORE UPDATE ON uebung_lager FOR EACH ROW
--   BEGIN
--     -- Lücke: Wäre NEW.bestand kleiner als 0? Dann SIGNAL.
--   END//
--   DELIMITER ;


DELIMITER //
DROP TRIGGER IF EXISTS tr_lager_bu //
CREATE TRIGGER tr_lager_bu BEFORE UPDATE ON uebung_lager FOR EACH ROW 
BEGIN 
  IF NEW.bestand < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Der Bestand darf nicht negativ werden.';
  END IF;
END // 
DELIMITER ;



-- ÜBUNG D: Trigger tr_lager_bi (BEFORE INSERT auf uebung_lager). Entferne Leerzeichen am Anfang und Ende des
-- Artikelnamens: SET NEW.artikel = TRIM(NEW.artikel);  Prüfung:
--   INSERT INTO uebung_lager (artikel, bestand) VALUES ('  Unterlegscheiben  ', 20);
--   SELECT CONCAT('[', artikel, ']') FROM uebung_lager WHERE id = 3;   -- [Unterlegscheiben]

--Gerüst (die Lücke füllst Du; die Zeilen darunter mit -- am Anfang entfernen und in die Konsole oder unter die Aufgabe schreiben):
  DELIMITER //
  DROP TRIGGER IF EXISTS tr_lager_bi//
  CREATE TRIGGER tr_lager_bi BEFORE INSERT ON uebung_lager FOR EACH ROW
  BEGIN
    SET NEW.artikel = TRIM(NEW.artikel);
  END//
  DELIMITER ;

--> ergebnis passt

-- ÜBUNG E: Trigger und Transaktion. Welche Zahl zeigt das letzte SELECT? Probiere es aus:
  START TRANSACTION;
  UPDATE uebung_lager SET bestand = bestand - 10 WHERE id = 2;
  SELECT COUNT(*) FROM uebung_lager_log;                   -- 4 (in Deiner Sitzung ist der Eintrag schon da)
  ROLLBACK;
  SELECT COUNT(*) FROM uebung_lager_log;                   -- 3, der Trigger-Eintrag wurde mit zurückgerollt
-- Antwort mit Begründung als Kommentar hierher:
-- Antwort: ...
  --> Die Antworten stehen doch schon oben als KOmmentar? Oder habe ich die Frage falsch verstanden?
  --> Nach dem Rollback wird das Update und der getriggerte Log Eintrag zurückgenommen, daher der ursprüngliche RowCount 

-- ÜBUNG F: Trigger ansehen und löschen.
  SHOW TRIGGERS;
  SHOW CREATE TRIGGER tr_lager_au;
  SELECT trigger_name, action_timing, event_manipulation FROM information_schema.triggers
   WHERE trigger_schema = 'ticketsystem' AND event_object_table = 'uebung_lager' ORDER BY trigger_name;
  -- 3 Zeilen: tr_lager_au (AFTER UPDATE), tr_lager_bi (BEFORE INSERT), tr_lager_bu (BEFORE UPDATE)
  DROP TRIGGER tr_lager_bu;
-- Danach darf der Bestand wieder unter 0 fallen. Räume auf:  DROP TABLE uebung_lager_log, uebung_lager;

DROP TABLE uebung_lager_log, uebung_lager;
--> erledigt 