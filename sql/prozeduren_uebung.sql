-- ===========================================================================
-- prozeduren_uebung.sql – Stored Procedures und Functions von Hand üben (Tag 6)
-- ===========================================================================
-- Hier übst Du Procedures an einer kleinen Übungstabelle, bevor Du sie auf die Tickets anwendest.
-- Die Ticket-Tabellen bleiben unberührt. Alles läuft in der mysql-Konsole (wegen DELIMITER).
-- Starte mysql als root im Projektordner, wähle die Datenbank und führe TEIL 1 aus:
--   USE ticketsystem;
--   SOURCE sql/prozeduren_uebung.sql;
-- Danach schreibst Du die Procedures der Übungen A bis F (in diese Datei unter die Aufgabe oder direkt
-- in die Konsole) und führst die Prüfbefehle aus. Die Übungstabelle verschwindet mit dem nächsten
-- SOURCE sql/reset.sql (oder sql/alles.sql).
--
-- Merke: Eine Procedure rufst Du mit CALL auf. Eine Function rufst Du wie eine eingebaute Funktion auf
-- (SELECT fn_name(...)) und sie gibt genau einen Wert zurück (RETURNS).
-- ===========================================================================

SET NAMES utf8mb4;
USE ticketsystem;

-- TEIL 1: Übungstabelle. Ein kleines Regal mit Artikeln.
DROP TABLE IF EXISTS uebung_regal;

CREATE TABLE uebung_regal (
  id      INT AUTO_INCREMENT PRIMARY KEY,
  artikel VARCHAR(50) NOT NULL,
  bestand INT NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO uebung_regal (artikel, bestand) VALUES ('Schrauben', 100), ('Muttern', 50), ('Dübel', 0);

SELECT * FROM uebung_regal;   -- 3 Zeilen: Schrauben 100, Muttern 50, Dübel 0

-- ---------------------------------------------------------------------------
-- TEIL 2: Die Aufgaben. Schreibe Deine Procedures unter die jeweilige Aufgabe.
-- ---------------------------------------------------------------------------

-- ÜBUNG A: Procedure ohne Parameter. sp_regal_zeigen() liefert id, artikel und bestand aller Artikel, sortiert nach id.
-- Prüfung:
--   CALL sp_regal_zeigen();                                   -- 3 Zeilen

DELIMITER //
DROP PROCEDURE IF EXISTS sp_regal_zeigen//
CREATE PROCEDURE sp_regal_zeigen()
BEGIN
  SELECT id, artikel, bestand FROM uebung_regal ORDER BY id;
END//
DELIMITER ;


-- ÜBUNG B: Procedure mit IN-Parametern. sp_zubuchen(p_artikel VARCHAR(50), p_menge INT) erhöht den Bestand des Artikels.
-- Prüfung:
--   CALL sp_zubuchen('Schrauben', 20);
--   SELECT bestand FROM uebung_regal WHERE artikel = 'Schrauben';   -- 120

DELIMITER //
DROP PROCEDURE IF EXISTS sp_zubuchen//
CREATE PROCEDURE sp_zubuchen(IN p_artikel VARCHAR(50), IN p_menge INT)
BEGIN
  UPDATE uebung_regal SET bestand = bestand + p_menge WHERE artikel = p_artikel;
END//
DELIMITER ;


-- ÜBUNG C: Procedure mit OUT-Parameter. sp_bestand(IN p_artikel VARCHAR(50), OUT p_bestand INT) liefert den Bestand
-- zurück. Tipp: SELECT bestand INTO p_bestand FROM ... WHERE ...;
-- Prüfung:
--   CALL sp_bestand('Muttern', @b);
--   SELECT @b;                                                 -- 50
--   CALL sp_bestand('Gibt es nicht', @b);
--   SELECT @b;                                                 -- NULL (Antwort mit Begründung als Kommentar: Warum NULL?)
-- Antwort: ...

DELIMITER //
DROP PROCEDURE IF EXISTS sp_bestand//
CREATE PROCEDURE sp_bestand(IN p_artikel VARCHAR(50), OUT p_bestand INT)
BEGIN
  SET p_bestand = NULL;   -- sonst bliebe bei einem unbekannten Artikel der alte Wert der Variablen stehen
  SELECT bestand INTO p_bestand FROM uebung_regal WHERE artikel = p_artikel;
END//
DELIMITER ;


-- ÜBUNG D: Ablaufsteuerung und eigene Fehler. sp_entnehmen(p_artikel VARCHAR(50), p_menge INT) bucht aus.
--   - Ist p_menge kleiner oder gleich 0: SIGNAL SQLSTATE '45000' mit 'Die Menge muss größer als 0 sein.'
--   - Gibt es den Artikel nicht (Bestand NULL): 'Den Artikel gibt es nicht.'
--   - Ist der Bestand kleiner als die Menge: 'Nicht genug Bestand.'
--   - Sonst: Bestand um die Menge verringern.
-- Tipps: DECLARE v_bestand INT; steht ganz am Anfang. SELECT bestand INTO v_bestand ...
-- Prüfung:
--   CALL sp_entnehmen('Muttern', 70);                          -- ERROR 1644 (45000): Nicht genug Bestand.
--   CALL sp_entnehmen('Muttern', 0);                           -- ERROR 1644 (45000): Die Menge muss größer als 0 sein.
--   CALL sp_entnehmen('Muttern', 20);
--   SELECT bestand FROM uebung_regal WHERE artikel = 'Muttern';     -- 30

DELIMITER //
DROP PROCEDURE IF EXISTS sp_entnehmen//
CREATE PROCEDURE sp_entnehmen(IN p_artikel VARCHAR(50), IN p_menge INT)
BEGIN
  DECLARE v_bestand INT;

  IF p_menge <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Die Menge muss größer als 0 sein.';
  END IF;

  SELECT bestand INTO v_bestand FROM uebung_regal WHERE artikel = p_artikel;
  IF v_bestand IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Den Artikel gibt es nicht.';
  ELSEIF v_bestand < p_menge THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nicht genug Bestand.';
  ELSE
    UPDATE uebung_regal SET bestand = bestand - p_menge WHERE artikel = p_artikel;
  END IF;
END//
DELIMITER ;


-- ÜBUNG E: Function. fn_bestandsampel(p_bestand INT) RETURNS VARCHAR(10) DETERMINISTIC liefert
--   'leer' bei 0, 'knapp' bei 1 bis 20, sonst 'ok'. Tipp: CASE WHEN ... THEN ... ELSE ... END
-- Prüfung:
--   SELECT artikel, bestand, fn_bestandsampel(bestand) AS ampel FROM uebung_regal ORDER BY id;
--   -- Schrauben ok, Muttern ok (30 oder 50 je nach Stand), Dübel leer
--   SELECT fn_bestandsampel(7);                                -- knapp

DELIMITER //
DROP FUNCTION IF EXISTS fn_bestandsampel//
CREATE FUNCTION fn_bestandsampel(p_bestand INT) RETURNS VARCHAR(10) DETERMINISTIC
BEGIN
  RETURN CASE
           WHEN p_bestand <= 0  THEN 'leer'
           WHEN p_bestand <= 20 THEN 'knapp'
           ELSE 'ok'
         END;
END//
DELIMITER ;


-- ÜBUNG F: Fehlerbehandlung mit Transaktion. sp_umlagern(p_von VARCHAR(50), p_nach VARCHAR(50), p_menge INT)
-- verringert den Bestand von p_von und erhöht den von p_nach. Beides gelingt zusammen oder gar nicht:
--   - DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
--   - Ist p_menge kleiner oder gleich 0: SIGNAL 'Die Menge muss größer als 0 sein.' (vor START TRANSACTION). Sonst zählt
--     ROW_COUNT() bei Menge 0 keine geänderte Zeile und die Meldung wäre falsch.
--   - START TRANSACTION; erste UPDATE; Hat sie keine Zeile getroffen (ROW_COUNT() = 0): SIGNAL 'Den Quellartikel gibt es nicht.'
--   - zweite UPDATE; Hat sie keine Zeile getroffen: SIGNAL 'Den Zielartikel gibt es nicht.' (dann muss die erste UPDATE zurückgerollt werden)
--   - COMMIT;
-- Prüfung:
--   CALL sp_umlagern('Schrauben', 'Gibt es nicht', 10);        -- ERROR 1644 (45000): Den Zielartikel gibt es nicht.
--   SELECT bestand FROM uebung_regal WHERE artikel = 'Schrauben';   -- unverändert (120 nach Übung B)
--   CALL sp_umlagern('Schrauben', 'Muttern', 0);               -- ERROR 1644 (45000): Die Menge muss größer als 0 sein.
--   CALL sp_umlagern('Schrauben', 'Muttern', 10);
--   SELECT artikel, bestand FROM uebung_regal ORDER BY id;     -- Schrauben 110, Muttern 40 (nach Übung D)

DELIMITER //
DROP PROCEDURE IF EXISTS sp_umlagern//
CREATE PROCEDURE sp_umlagern(IN p_von VARCHAR(50), IN p_nach VARCHAR(50), IN p_menge INT)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  IF p_menge <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Die Menge muss größer als 0 sein.';
  END IF;

  START TRANSACTION;

  UPDATE uebung_regal SET bestand = bestand - p_menge WHERE artikel = p_von;
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Den Quellartikel gibt es nicht.';
  END IF;

  UPDATE uebung_regal SET bestand = bestand + p_menge WHERE artikel = p_nach;
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Den Zielartikel gibt es nicht.';
  END IF;

  COMMIT;
END//
DELIMITER ;


-- AUFRÄUMEN und ansehen (Übung G, nur lesen):
--   SHOW PROCEDURE STATUS WHERE Db = 'ticketsystem';
--   SHOW FUNCTION STATUS WHERE Db = 'ticketsystem';
--   SHOW CREATE PROCEDURE sp_umlagern;
--   SELECT routine_name, routine_type FROM information_schema.routines
--    WHERE routine_schema = 'ticketsystem' ORDER BY routine_type, routine_name;
--   DROP PROCEDURE sp_zubuchen;    -- löscht eine Procedure
