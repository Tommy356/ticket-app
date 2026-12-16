-- ===========================================================================
-- fehlerbericht_relational.sql – Derselbe Fehlerbericht in MariaDB (Tag 8, Aufgabe 6)
-- ===========================================================================
-- Zum Vergleichen: So sähen Fehlerberichte aus, wenn wir sie nicht in MongoDB, sondern in MariaDB speichern.
--   Teil A: klassisch relational, mit drei Tabellen
--   Teil B: eine Tabelle mit einer JSON-Spalte
-- Die Tabellen heißen uebung_... und gehören nicht zur Ticket-App. Die Datei kann beliebig oft laufen.
-- Aufruf in der mysql-Konsole:  SOURCE sql/fehlerbericht_relational.sql;
-- ===========================================================================

USE ticketsystem;

DROP TABLE IF EXISTS uebung_bericht_anhang;
DROP TABLE IF EXISTS uebung_bericht_schritt;
DROP TABLE IF EXISTS uebung_bericht;
DROP TABLE IF EXISTS uebung_bericht_json;

-- ---------------------------------------------------------------------------
-- TEIL A: relational. Jede Angabe, die irgendein Bericht haben kann, braucht eine Spalte.
-- Listen (Schritte, Anhänge) brauchen eigene Tabellen.
-- ---------------------------------------------------------------------------
CREATE TABLE uebung_bericht (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  ticket_id       INT NOT NULL,
  gemeldet_von    VARCHAR(100) NOT NULL,
  erstellt_am     DATETIME NOT NULL,
  geraet          VARCHAR(30),
  os              VARCHAR(30),
  browser         VARCHAR(30),
  browser_version VARCHAR(10),
  app_version     VARCHAR(10),
  zeitzone        VARCHAR(40),
  netz            VARCHAR(30),
  erwartet        TEXT NOT NULL,
  tatsaechlich    TEXT NOT NULL,
  logauszug       TEXT,
  reproduzierbar  VARCHAR(20),
  CONSTRAINT fk_uebung_bericht_ticket FOREIGN KEY (ticket_id) REFERENCES ticket (id)
) ENGINE = InnoDB;

CREATE TABLE uebung_bericht_schritt (
  bericht_id INT NOT NULL,
  nr         INT NOT NULL,
  text       VARCHAR(200) NOT NULL,
  PRIMARY KEY (bericht_id, nr),
  CONSTRAINT fk_uebung_schritt_bericht FOREIGN KEY (bericht_id) REFERENCES uebung_bericht (id)
) ENGINE = InnoDB;

CREATE TABLE uebung_bericht_anhang (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  bericht_id INT NOT NULL,
  datei      VARCHAR(100) NOT NULL,
  typ        VARCHAR(30) NOT NULL,
  CONSTRAINT fk_uebung_anhang_bericht FOREIGN KEY (bericht_id) REFERENCES uebung_bericht (id)
) ENGINE = InnoDB;

-- Zwei Berichte: einer vom PC (Ticket 1), einer vom Smartphone (Ticket 9).
INSERT INTO uebung_bericht
  (id, ticket_id, gemeldet_von, erstellt_am, geraet, os, browser, browser_version, app_version, erwartet, tatsaechlich, logauszug, reproduzierbar)
VALUES
  (1, 1, 'Lena Brandt', '2026-11-02 09:20:00', 'PC', 'Windows 11', 'Firefox', '132', NULL,
   'Das Anmeldeformular erscheint.', 'Die Seite bleibt leer, der Ladekreis dreht sich endlos.', NULL, 'immer'),
  (2, 9, 'Sofia Klein', '2026-11-06 08:20:00', 'Smartphone', 'Android 14', NULL, NULL, '2.3.1',
   'Der Kalender wird angezeigt.', 'Die App schließt sich ohne Meldung.',
   'FATAL EXCEPTION: main java.lang.NullPointerException at CalendarView.onCreate(CalendarView.kt:42)', 'immer');

INSERT INTO uebung_bericht_schritt (bericht_id, nr, text) VALUES
  (1, 1, 'Kundenportal im Browser öffnen'),
  (1, 2, 'Auf „Anmelden“ klicken'),
  (1, 3, 'Die Seite bleibt weiß'),
  (2, 1, 'App öffnen'),
  (2, 2, 'Unten auf „Kalender“ tippen'),
  (2, 3, 'Die App schließt sich sofort');

INSERT INTO uebung_bericht_anhang (bericht_id, datei, typ) VALUES
  (1, 'login_weiss.png', 'Screenshot'),
  (2, 'absturz.mp4', 'Video'),
  (2, 'logcat.txt', 'Log');

-- A1: Ein Bericht mit seinen Schritten. In MongoDB ist das ein find, hier ein JOIN über zwei Tabellen.
SELECT b.ticket_id, b.os, s.nr, s.text
  FROM uebung_bericht b
  JOIN uebung_bericht_schritt s ON s.bericht_id = b.id
 WHERE b.ticket_id = 9
 ORDER BY s.nr;

-- A2: Leere Spalten. Wie viele der zwei Berichte haben keinen Browser, wie viele keine App-Version?
SELECT SUM(browser IS NULL) AS ohne_browser, SUM(app_version IS NULL) AS ohne_app_version
  FROM uebung_bericht;

-- A3: Der Fremdschlüssel passt auf. Ein Bericht zu einem Ticket, das es nicht gibt, wird abgelehnt.
-- Nimm die zwei Striche vor INSERT weg und führe die Zeile einzeln aus. Erwartet: ERROR 1452.
-- INSERT INTO uebung_bericht (ticket_id, gemeldet_von, erstellt_am, erwartet, tatsaechlich) VALUES (9999, 'Niemand', NOW(), 'x', 'y');

-- ---------------------------------------------------------------------------
-- TEIL B: eine JSON-Spalte in MariaDB. Die festen Angaben bleiben Spalten, der bewegliche Rest ist JSON.
-- ---------------------------------------------------------------------------
CREATE TABLE uebung_bericht_json (
  id        INT AUTO_INCREMENT PRIMARY KEY,
  ticket_id INT NOT NULL,
  daten     JSON NOT NULL,
  CONSTRAINT pruefe_json CHECK (JSON_VALID(daten)),
  CONSTRAINT fk_uebung_bericht_json_ticket FOREIGN KEY (ticket_id) REFERENCES ticket (id)
) ENGINE = InnoDB;

INSERT INTO uebung_bericht_json (ticket_id, daten) VALUES
  (1, '{"gemeldet_von": "Lena Brandt", "umgebung": {"geraet": "PC", "os": "Windows 11", "browser": "Firefox"}, "schritte": ["Kundenportal im Browser öffnen", "Auf „Anmelden“ klicken", "Die Seite bleibt weiß"]}'),
  (9, '{"gemeldet_von": "Sofia Klein", "umgebung": {"geraet": "Smartphone", "os": "Android 14", "app_version": "2.3.1"}, "schritte": ["App öffnen", "Unten auf „Kalender“ tippen", "Die App schließt sich sofort"], "logauszug": "FATAL EXCEPTION: main"}');

-- B1: Einzelne Werte aus dem JSON holen. '$.umgebung.os' ist der Pfad im Dokument.
SELECT ticket_id,
       JSON_VALUE(daten, '$.umgebung.os')  AS os,
       JSON_VALUE(daten, '$.schritte[0]')  AS erster_schritt,
       JSON_LENGTH(daten, '$.schritte')    AS anzahl_schritte
  FROM uebung_bericht_json
 ORDER BY ticket_id;

-- B2: Nach einem Wert im JSON filtern.
SELECT ticket_id
  FROM uebung_bericht_json
 WHERE JSON_VALUE(daten, '$.umgebung.geraet') = 'Smartphone';

-- B3: Kaputtes JSON wird abgelehnt (die schließende Klammer fehlt).
-- Nimm die zwei Striche vor INSERT weg und führe die Zeile einzeln aus. Erwartet: ERROR 4025.
-- INSERT INTO uebung_bericht_json (ticket_id, daten) VALUES (1, '{"gemeldet_von": "Lena Brandt"');
