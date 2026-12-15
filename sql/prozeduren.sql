-- prozeduren.sql: Stored Procedures der Ticket-App. Ausführen in der mysql-Konsole (wegen DELIMITER): SOURCE sql/prozeduren.sql;
-- Voraussetzung: reset.sql und trigger.sql sind gelaufen.

SET NAMES utf8mb4;
USE ticketsystem;

DELIMITER //

-- sp_status_wechsel (Tag 6)
DROP PROCEDURE IF EXISTS sp_status_wechsel//
CREATE PROCEDURE sp_status_wechsel(
  IN p_ticket_id    INT,
  IN p_neuer_status VARCHAR(20),
  IN p_benutzer_id  INT,
  IN p_kommentar    TEXT
)
BEGIN
  DECLARE v_status      VARCHAR(20);
  DECLARE v_rolle       VARCHAR(20);
  DECLARE v_noetig      VARCHAR(20);
  DECLARE v_pflicht     TINYINT(1);
  DECLARE v_kommentar   TEXT;
  DECLARE v_meldung     VARCHAR(200);

  -- Bei jedem Fehler: Transaktion zurücknehmen und den Fehler weitergeben.
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;
  SET @benutzer_id = p_benutzer_id;

  SELECT status INTO v_status FROM ticket WHERE id = p_ticket_id FOR UPDATE;
  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Das Ticket gibt es nicht.';
  END IF;

  SELECT rolle INTO v_rolle FROM benutzer WHERE id = p_benutzer_id;
  IF v_rolle IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Die Person gibt es nicht.';
  END IF;

  SELECT rolle, kommentar_pflicht INTO v_noetig, v_pflicht
    FROM status_uebergang
   WHERE von_status = v_status AND nach_status = p_neuer_status;
  IF v_noetig IS NULL THEN
    SET v_meldung = CONCAT('Der Wechsel von ', v_status, ' nach ', p_neuer_status, ' ist nicht erlaubt.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_meldung;
  END IF;

  IF v_rolle <> v_noetig THEN
    SET v_meldung = CONCAT('Diesen Wechsel darf nur die Rolle ', v_noetig, ' ausführen.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_meldung;
  END IF;

  SET v_kommentar = NULLIF(TRIM(p_kommentar), '');
  IF v_pflicht = 1 AND v_kommentar IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Für diesen Wechsel ist ein Kommentar Pflicht.';
  END IF;

  IF v_status = 'Bestätigt' AND p_neuer_status = 'In Arbeit' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ein Ticket wird mit sp_ticket_uebernehmen übernommen, denn dabei wird auch der Bearbeiter gesetzt.';
  END IF;

  UPDATE ticket SET status = p_neuer_status WHERE id = p_ticket_id;

  INSERT INTO kommentar (ticket_id, benutzer_id, text, intern)
  VALUES (p_ticket_id, p_benutzer_id,
          COALESCE(v_kommentar, CONCAT('Status: ', v_status, ' -> ', p_neuer_status)), 1);

  COMMIT;
END//

-- sp_ticket_uebernehmen (Tag 6)
DROP PROCEDURE IF EXISTS sp_ticket_uebernehmen//
CREATE PROCEDURE sp_ticket_uebernehmen(
  IN p_ticket_id   INT,
  IN p_benutzer_id INT
)
BEGIN
  DECLARE v_status     VARCHAR(20);
  DECLARE v_bearbeiter INT;
  DECLARE v_rolle      VARCHAR(20);

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;
  SET @benutzer_id = p_benutzer_id;

  SELECT status, bearbeiter_id INTO v_status, v_bearbeiter
    FROM ticket WHERE id = p_ticket_id FOR UPDATE;
  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Das Ticket gibt es nicht.';
  END IF;

  SELECT rolle INTO v_rolle FROM benutzer WHERE id = p_benutzer_id;
  IF v_rolle IS NULL OR v_rolle <> 'Entwicklung' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nur die Entwicklung darf Tickets übernehmen.';
  END IF;

  IF v_status <> 'Bestätigt' OR v_bearbeiter IS NOT NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Das Ticket ist nicht mehr frei. Jemand anderes war schneller.';
  END IF;

  UPDATE ticket SET bearbeiter_id = p_benutzer_id, status = 'In Arbeit' WHERE id = p_ticket_id;

  INSERT INTO kommentar (ticket_id, benutzer_id, text, intern)
  VALUES (p_ticket_id, p_benutzer_id, 'Ticket übernommen.', 1);

  COMMIT;
END//

-- AUFGABE 2 (Tag 7): sp_ticket_anlegen (Parameter, Ablauf und Meldungen: Arbeitsauftrag)

DELIMITER //

DROP PROCEDURE IF EXISTS sp_ticket_anlegen//

CREATE PROCEDURE sp_ticket_anlegen(
    IN p_projekt_id INT,
    IN p_ersteller_id INT,
    IN p_titel VARCHAR(500),
    IN p_beschreibung TEXT,
    IN p_typ VARCHAR(20),
    IN p_schweregrad VARCHAR(20)
)
BEGIN
    DECLARE v_rolle VARCHAR(20);
    DECLARE v_db_konto VARCHAR(255);
    DECLARE v_aufrufer VARCHAR(255);
    DECLARE v_projekt INT DEFAULT NULL;
    DECLARE v_titel VARCHAR(500);

    -- Fehlerbehandlung
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    SET @benutzer_id = p_ersteller_id;

    -- 1. Person prüfen
    SELECT rolle, db_konto
    INTO v_rolle, v_db_konto
    FROM benutzer
    WHERE id = p_ersteller_id;

    IF v_rolle IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Die Person gibt es nicht.';
    END IF;

    -- 2. Rolle prüfen
    IF v_rolle NOT IN ('Kunde', 'Support') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Nur Kunden und Support dürfen Tickets anlegen.';
    END IF;

    -- 3. Aufrufer prüfen
    SET v_aufrufer = SUBSTRING_INDEX(USER(), '@', 1);

    IF v_aufrufer NOT IN ('root', 'u_admin')
       AND (v_db_konto IS NULL OR v_db_konto <> v_aufrufer) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Dieses Datenbankkonto darf nur Tickets für die eigene Person anlegen.';
    END IF;

    -- 4. Projekt prüfen
    SELECT id INTO v_projekt
    FROM projekt
    WHERE id = p_projekt_id;

    IF v_projekt IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Das Projekt gibt es nicht.';
    END IF;

    -- 5. Titel bereinigen und prüfen
    SET v_titel = TRIM(p_titel);

    IF v_titel IS NULL OR CHAR_LENGTH(v_titel) < 5 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Der Titel muss mindestens 5 Zeichen lang sein.';
    END IF;

    IF CHAR_LENGTH(v_titel) > 200 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Der Titel darf höchstens 200 Zeichen lang sein.';
    END IF;

    -- 6. Typ prüfen
    IF p_typ NOT IN ('Fehler', 'Wunsch') OR p_typ IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Der Typ muss Fehler oder Wunsch sein.';
    END IF;

    -- 7. Schweregrad prüfen
    IF p_schweregrad NOT IN ('niedrig', 'mittel', 'hoch', 'kritisch')
       OR p_schweregrad IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Der Schweregrad muss niedrig, mittel, hoch oder kritisch sein.';
    END IF;

    -- 8. Ticket anlegen
    INSERT INTO ticket (
        projekt_id,
        ersteller_id,
        titel,
        beschreibung,
        typ,
        schweregrad
    )
    VALUES (
        p_projekt_id,
        p_ersteller_id,
        v_titel,
        NULLIF(TRIM(p_beschreibung), ''),
        p_typ,
        p_schweregrad
    );

    -- 9. Abschließen
    COMMIT;

    SELECT LAST_INSERT_ID() AS ticket_nr;

END//

DELIMITER ;

-- (Deine Lösung: DROP PROCEDURE IF EXISTS sp_ticket_anlegen//  und CREATE PROCEDURE ... END//)

DELIMITER ;
