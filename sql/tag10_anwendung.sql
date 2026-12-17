-- tag10_anwendung.sql: Grundlage für die Web-Anwendung von Tag 10 (Anmeldung, Detailansichten, Kommentare).
-- Voraussetzung: alles.sql (oder reset, views, rechte, trigger, prozeduren, rechte_procedures) ist gelaufen.
-- Ausführen in der mysql-Konsole (wegen DELIMITER):  SOURCE sql/tag10_anwendung.sql;
-- Das Skript ändert keine bestehende Tabelle. Es darf beliebig oft laufen (setzt alle Kennwörter zurück).
--
-- Was kommt neu dazu?
--   1. Tabelle benutzer_login: Benutzername und Kennwort-Hash je Person (nie das Kennwort selbst!)
--   2. Konto u_login: darf nur Anmeldedaten lesen und ändern, sonst nichts
--   3. Views v_ticket_detail und v_ticket_kommentare für Support, Entwicklung und Admin
--   4. Procedure sp_kommentar_anlegen mit den Regeln, wer wo kommentieren darf
--   5. die passenden Rechte
-- Alle Demo-Kennwörter lauten Kurs2026! (nur für den lokalen Kurs).

SET NAMES utf8mb4;
USE ticketsystem;

-- 1. Tabelle für die Anmeldung ------------------------------------------------------------------------------------
DROP TABLE IF EXISTS benutzer_login;
CREATE TABLE benutzer_login (
  benutzer_id   INT PRIMARY KEY,
  benutzername  VARCHAR(50)  NOT NULL UNIQUE,
  passwort_hash VARCHAR(255) NOT NULL,            -- Ergebnis von password_hash() in PHP, nie das Klartext-Kennwort
  fehlversuche  INT          NOT NULL DEFAULT 0,
  gesperrt_bis  DATETIME     NULL,                -- nach 5 Fehlversuchen für 5 Minuten gesperrt
  letzter_login DATETIME     NULL,
  FOREIGN KEY (benutzer_id) REFERENCES benutzer(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO benutzer_login (benutzer_id, benutzername, passwort_hash) VALUES
  (1, 'lena', '$2y$10$tfrEnRAX1SDj5LBnDH8d7.Xd73TlO4jPjmsD.dJuYiRww0dx.Qq5.'),
  (2, 'tobias', '$2y$10$o84yTs8PuhYwrmcjrJRA1.mbIRM2wvwwtpMbWSH6D8PQm9J9qJna.'),
  (3, 'sofia', '$2y$10$o5/4fTDN1NiFyn9cATo74eWn770CFNDi5WquS6NNjc9kwLpsVgK7G'),
  (4, 'jonas', '$2y$10$O9flfOdXH6HdUCmTcx3W1eL9Y/018M2NmRPdVtQQqYdXQwRyGR5pS'),
  (5, 'elif', '$2y$10$Sapewp4EZNWI3ovGxCfqQ.hvgCffI8gsKKADhbx/FWTO8F2xd70Fq'),
  (6, 'paul', '$2y$10$ZuYSZMm0EtoplDkOA3/82eM5oGfKoisOYq8b0TRB5Ey/C7U1t99MS'),
  (7, 'nina', '$2y$10$woxb/D/jGSF4Y/UVxmZ95esGNmgqDolHqgaNHWqKopmU73g6k4dB6'),
  (8, 'felix', '$2y$10$v1lzSqW6tLvzcsrsplrw2eEBub7TY3sSq4LCZvXmp30E2rW/4HUlu'),
  (9, 'alex', '$2y$10$DFdBh0O6Pj3IRJVrBQ.lkuvKW0guy9vPrd99EiPiWmMT6qzroVNwO');

-- 2. Konto für die Anmeldung --------------------------------------------------------------------------------------
DROP USER IF EXISTS 'u_login'@'localhost';
CREATE USER 'u_login'@'localhost' IDENTIFIED BY 'kurs_pw';
GRANT SELECT (id, name, rolle, db_konto) ON ticketsystem.benutzer TO 'u_login'@'localhost';
GRANT SELECT ON ticketsystem.benutzer_login TO 'u_login'@'localhost';
GRANT UPDATE (passwort_hash, fehlversuche, gesperrt_bis, letzter_login) ON ticketsystem.benutzer_login TO 'u_login'@'localhost';
GRANT SELECT ON ticketsystem.projekt TO 'u_login'@'localhost';

-- 3. Views für die Detailseite ------------------------------------------------------------------------------------
-- Kunden nutzen v_kunde_ticket_detail und v_kunde_kommentare (Tag 7). Für die übrigen Rollen gibt es diese beiden.
-- Die Entwicklung sieht wie in der Liste nur Tickets im Status Bestätigt und In Arbeit und erfährt nicht, wer sie gemeldet hat.
CREATE OR REPLACE VIEW v_ticket_detail AS
SELECT t.id AS ticket_nr, p.name AS projekt, t.titel, t.beschreibung, t.typ, t.schweregrad, t.status,
       CASE WHEN SUBSTRING_INDEX(USER(), '@', 1) = 'u_entwicklung' THEN NULL ELSE ersteller.name END AS ersteller,
       bearb.name AS bearbeiter, t.erstellt_am, t.geaendert_am
FROM ticket t
JOIN projekt p ON p.id = t.projekt_id
JOIN benutzer ersteller ON ersteller.id = t.ersteller_id
LEFT JOIN benutzer bearb ON bearb.id = t.bearbeiter_id
WHERE SUBSTRING_INDEX(USER(), '@', 1) IN ('u_support', 'u_admin')
   OR (SUBSTRING_INDEX(USER(), '@', 1) = 'u_entwicklung' AND t.status IN ('Bestätigt', 'In Arbeit'));

CREATE OR REPLACE VIEW v_ticket_kommentare AS
SELECT k.id AS kommentar_nr, k.ticket_id AS ticket_nr, autor.name AS autor, autor.rolle AS autor_rolle,
       k.text, k.intern, k.erstellt_am
FROM kommentar k
JOIN ticket t ON t.id = k.ticket_id
JOIN benutzer autor ON autor.id = k.benutzer_id
WHERE SUBSTRING_INDEX(USER(), '@', 1) IN ('u_support', 'u_admin')
   OR (SUBSTRING_INDEX(USER(), '@', 1) = 'u_entwicklung' AND t.status IN ('Bestätigt', 'In Arbeit'));

-- 4. Procedure für Kommentare -------------------------------------------------------------------------------------
DELIMITER //

DROP PROCEDURE IF EXISTS sp_kommentar_anlegen//
CREATE PROCEDURE sp_kommentar_anlegen(
  IN p_ticket_id   INT,
  IN p_benutzer_id INT,
  IN p_text        TEXT,
  IN p_intern      TINYINT
)
BEGIN
  DECLARE v_rolle    VARCHAR(20);
  DECLARE v_konto    VARCHAR(50);
  DECLARE v_aufrufer VARCHAR(80);
  DECLARE v_ersteller INT;
  DECLARE v_status   VARCHAR(20);
  DECLARE v_text     TEXT;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  SELECT rolle, db_konto INTO v_rolle, v_konto FROM benutzer WHERE id = p_benutzer_id;
  IF v_rolle IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Die Person gibt es nicht.';
  END IF;

  SET v_aufrufer = SUBSTRING_INDEX(USER(), '@', 1);
  IF v_aufrufer NOT IN ('root', 'u_admin') AND (v_konto IS NULL OR v_konto <> v_aufrufer) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Dieses Datenbankkonto darf nur für die eigene Person kommentieren.';
  END IF;

  SELECT ersteller_id, status INTO v_ersteller, v_status FROM ticket WHERE id = p_ticket_id;
  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Das Ticket gibt es nicht.';
  END IF;

  IF v_rolle = 'Admin' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Der Administrator kommentiert keine Tickets.';
  END IF;
  IF v_rolle = 'Kunde' AND v_ersteller <> p_benutzer_id THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Kunden dürfen nur ihre eigenen Tickets kommentieren.';
  END IF;
  IF v_rolle = 'Kunde' AND p_intern = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Kunden können keine internen Kommentare schreiben.';
  END IF;
  IF v_rolle = 'Entwicklung' AND v_status NOT IN ('Bestätigt', 'In Arbeit') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Die Entwicklung kommentiert nur Tickets im Status Bestätigt oder In Arbeit.';
  END IF;

  SET v_text = NULLIF(TRIM(p_text), '');
  IF v_text IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Der Kommentar darf nicht leer sein.';
  END IF;
  IF CHAR_LENGTH(v_text) > 2000 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Der Kommentar darf höchstens 2000 Zeichen lang sein.';
  END IF;

  INSERT INTO kommentar (ticket_id, benutzer_id, text, intern)
  VALUES (p_ticket_id, p_benutzer_id, v_text, IF(p_intern = 1, 1, 0));

  COMMIT;
END//

DELIMITER ;

-- 5. Rechte -------------------------------------------------------------------------------------------------------
-- Kunden: Detailseite und Kommentare der eigenen Tickets (die Views filtern auf das eigene Konto)
GRANT SELECT ON ticketsystem.v_kunde_ticket_detail TO 'u_kunde_1'@'localhost';
GRANT SELECT ON ticketsystem.v_kunde_ticket_detail TO 'u_kunde_2'@'localhost';
GRANT SELECT ON ticketsystem.v_kunde_ticket_detail TO 'u_kunde_3'@'localhost';
GRANT SELECT ON ticketsystem.v_kunde_kommentare    TO 'u_kunde_1'@'localhost';
GRANT SELECT ON ticketsystem.v_kunde_kommentare    TO 'u_kunde_2'@'localhost';
GRANT SELECT ON ticketsystem.v_kunde_kommentare    TO 'u_kunde_3'@'localhost';
GRANT EXECUTE ON PROCEDURE ticketsystem.sp_kommentar_anlegen TO 'u_kunde_1'@'localhost';
GRANT EXECUTE ON PROCEDURE ticketsystem.sp_kommentar_anlegen TO 'u_kunde_2'@'localhost';
GRANT EXECUTE ON PROCEDURE ticketsystem.sp_kommentar_anlegen TO 'u_kunde_3'@'localhost';

-- Support und Entwicklung
GRANT SELECT ON ticketsystem.v_ticket_detail     TO 'u_support'@'localhost';
GRANT SELECT ON ticketsystem.v_ticket_detail     TO 'u_entwicklung'@'localhost';
GRANT SELECT ON ticketsystem.v_ticket_kommentare TO 'u_support'@'localhost';
GRANT SELECT ON ticketsystem.v_ticket_kommentare TO 'u_entwicklung'@'localhost';
GRANT EXECUTE ON PROCEDURE ticketsystem.sp_kommentar_anlegen TO 'u_support'@'localhost';
GRANT EXECUTE ON PROCEDURE ticketsystem.sp_kommentar_anlegen TO 'u_entwicklung'@'localhost';

-- u_admin hat bereits ALL PRIVILEGES auf ticketsystem.*

-- Kontrolle (nach dem Lauf):
--   SELECT l.benutzername, b.name, b.rolle FROM benutzer_login l JOIN benutzer b ON b.id = l.benutzer_id;
--   SHOW GRANTS FOR 'u_login'@'localhost';
