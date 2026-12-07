-- ===========================================================================
-- reset.sql – baut die Datenbank der Ticket-App komplett neu auf
-- ===========================================================================
-- ACHTUNG: Die Datenbank "ticketsystem" wird gelöscht und neu angelegt.
--          Alle Daten darin gehen verloren. Genau das ist gewollt: Nach dem
--          Ausführen haben alle denselben Ausgangsstand.
--
-- So führst du die Datei aus (Beispiel, siehe README.md):
--   mysql -u root
--   SOURCE sql/reset.sql;
--
-- Jede Änderung an der Datenbank gehört in diese Datei. Dann lässt sich der
-- Stand jederzeit wiederherstellen.
-- ===========================================================================

DROP DATABASE IF EXISTS ticketsystem;
CREATE DATABASE ticketsystem CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE ticketsystem;

-- ---------------------------------------------------------------------------
-- TEIL 1: Tabellen
-- Das ER-Modell mit allen Spalten steht in docs/ER-Modell.md.
-- Reihenfolge beachten: Eine Tabelle, auf die ein Fremdschlüssel zeigt,
-- muss vorher angelegt sein.
-- ---------------------------------------------------------------------------

-- AUFGABE 1: Tabelle "benutzer" anlegen (Spalten siehe docs/ER-Modell.md)
CREATE TABLE benutzer (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  rolle ENUM('Kunde','Support','Entwicklung','Admin') NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- BEISPIEL (fertig): Tabelle "projekt". Daran kannst du dich orientieren.
CREATE TABLE projekt (
  id   INT AUTO_INCREMENT PRIMARY KEY,   -- Primärschlüssel, zählt automatisch hoch
  name VARCHAR(100) NOT NULL             -- Pflichtfeld
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- AUFGABE 2: Tabelle "ticket" anlegen (mit drei Fremdschlüsseln)
CREATE TABLE ticket (
  id INT AUTO_INCREMENT PRIMARY KEY,
  projekt_id INT NOT NULL,
  ersteller_id INT NOT NULL,
  bearbeiter_id INT NULL,
  titel VARCHAR(200) NOT NULL,
  beschreibung TEXT NULL,
  typ ENUM('Fehler','Wunsch') NOT NULL DEFAULT 'Fehler',
  schweregrad ENUM('niedrig','mittel','hoch','kritisch') NOT NULL DEFAULT 'mittel',
  status VARCHAR(20) NOT NULL DEFAULT 'neu',
  erstellt_am DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  geaendert_am DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (projekt_id) REFERENCES projekt(id),
  FOREIGN KEY (ersteller_id) REFERENCES benutzer(id),
  FOREIGN KEY (bearbeiter_id) REFERENCES benutzer(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- AUFGABE 3: Tabelle "kommentar" anlegen (mit zwei Fremdschlüsseln)
CREATE TABLE kommentar (
  id INT AUTO_INCREMENT PRIMARY KEY,
  ticket_id INT NOT NULL,
  benutzer_id INT NOT NULL,
  text TEXT NOT NULL,
  intern TINYINT(1) NOT NULL DEFAULT 0,
  erstellt_am DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (ticket_id) REFERENCES ticket(id),
  FOREIGN KEY (benutzer_id) REFERENCES benutzer(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ---------------------------------------------------------------------------
-- TEIL 2: Beispieldaten (Seed-Daten). Alle Daten sind erfunden.
-- Dieser Teil ist fertig. Du musst hier nichts ändern.
-- ---------------------------------------------------------------------------

INSERT INTO benutzer (id, name, rolle) VALUES
  (1, 'Lena Brandt', 'Kunde'),
  (2, 'Tobias Weiss', 'Kunde'),
  (3, 'Sofia Klein', 'Kunde'),
  (4, 'Jonas Maier', 'Support'),
  (5, 'Elif Demir', 'Support'),
  (6, 'Paul Schmitt', 'Entwicklung'),
  (7, 'Nina Roth', 'Entwicklung'),
  (8, 'Felix Braun', 'Entwicklung'),
  (9, 'Alex Sommer', 'Admin');

INSERT INTO projekt (id, name) VALUES
  (1, 'Kundenportal'),
  (2, 'Termin-App');

INSERT INTO ticket (id, projekt_id, ersteller_id, bearbeiter_id, titel, beschreibung, typ, schweregrad, status, erstellt_am, geaendert_am) VALUES
  (1, 1, 1, NULL, 'Login-Seite lädt nicht', 'Beim Aufruf der Login-Seite erscheint nach dem Absenden nur eine weiße Seite.', 'Fehler', 'hoch', 'Neu', '2026-11-02 09:15:00', '2026-11-02 09:15:00'),
  (2, 1, 2, NULL, 'Passwort vergessen: Mail kommt nicht an', 'Nach dem Klick auf „Passwort vergessen“ kommt keine E-Mail an, auch nicht im Spam-Ordner.', 'Fehler', 'mittel', 'Neu', '2026-11-02 10:40:00', '2026-11-02 10:40:00'),
  (3, 2, 3, NULL, 'Dunkler Modus gewünscht', 'Die App blendet abends. Ein dunkles Farbschema wäre hilfreich.', 'Wunsch', 'niedrig', 'Neu', '2026-11-03 18:05:00', '2026-11-03 18:05:00'),
  (4, 1, 1, NULL, 'Rechnung als PDF herunterladen', 'Die Rechnungen sollen sich als PDF speichern lassen.', 'Wunsch', 'mittel', 'In Prüfung', '2026-11-03 08:30:00', '2026-11-03 08:30:00'),
  (5, 2, 2, NULL, 'Termin wird doppelt angezeigt', 'Ein gebuchter Termin erscheint in der Liste zweimal.', 'Fehler', 'mittel', 'In Prüfung', '2026-11-04 11:20:00', '2026-11-04 11:20:00'),
  (6, 1, 3, NULL, 'Umlaute im Namen werden falsch angezeigt', 'Aus „Müller“ wird in der Kundenliste „MÃ¼ller“.', 'Fehler', 'hoch', 'Bestätigt', '2026-11-04 14:10:00', '2026-11-04 14:10:00'),
  (7, 2, 1, NULL, 'Erinnerung 24 Stunden vor dem Termin', 'Ich möchte einen Tag vor dem Termin eine Erinnerung bekommen.', 'Wunsch', 'mittel', 'Bestätigt', '2026-11-05 09:00:00', '2026-11-05 09:00:00'),
  (8, 1, 2, NULL, 'Suche findet keine Ergebnisse bei Großbuchstaben', 'Die Suche nach „Rechnung“ findet nichts, die nach „rechnung“ schon.', 'Fehler', 'niedrig', 'Bestätigt', '2026-11-05 15:45:00', '2026-11-05 15:45:00'),
  (9, 2, 3, 6, 'App stürzt beim Öffnen des Kalenders ab', 'Beim Wechsel in die Monatsansicht schließt sich die App ohne Meldung.', 'Fehler', 'kritisch', 'In Arbeit', '2026-11-06 08:05:00', '2026-11-06 08:05:00'),
  (10, 1, 1, 7, 'Export der Kundenliste bricht ab', 'Der Export nach CSV bricht nach etwa 100 Zeilen ab.', 'Fehler', 'hoch', 'In Arbeit', '2026-11-06 13:30:00', '2026-11-06 13:30:00'),
  (11, 2, 2, 6, 'Falsche Zeitzone bei Terminen', 'Termine werden eine Stunde zu früh angezeigt.', 'Fehler', 'hoch', 'Gefixt', '2026-11-09 09:50:00', '2026-11-09 09:50:00'),
  (12, 1, 3, 8, 'Button „Speichern“ reagiert nicht', 'Im Profil passiert nach dem Klick auf „Speichern“ nichts.', 'Fehler', 'mittel', 'Gefixt', '2026-11-09 16:20:00', '2026-11-09 16:20:00'),
  (13, 1, 1, 7, 'Tippfehler auf der Startseite', 'Auf der Startseite steht „Wilkommen“.', 'Fehler', 'niedrig', 'Verifiziert', '2026-11-10 10:10:00', '2026-11-10 10:10:00'),
  (14, 2, 2, 8, 'Terminliste lädt langsam', 'Die Liste braucht bei vielen Terminen mehr als zehn Sekunden.', 'Fehler', 'mittel', 'Geschlossen', '2026-11-10 11:00:00', '2026-11-10 11:00:00'),
  (15, 1, 3, 6, 'Hilfe-Link führt ins Leere', 'Der Link „Hilfe“ im Fußbereich zeigt eine Fehlerseite (404).', 'Fehler', 'niedrig', 'Geschlossen', '2026-11-11 09:35:00', '2026-11-11 09:35:00'),
  (16, 2, 1, 7, 'Absage per Knopfdruck', 'Ich möchte Termine selbst absagen können.', 'Wunsch', 'mittel', 'Geschlossen', '2026-11-11 14:25:00', '2026-11-11 14:25:00'),
  (17, 1, 2, NULL, 'Seite ist zu bunt', 'Die Farben gefallen mir nicht.', 'Wunsch', 'niedrig', 'Abgelehnt', '2026-11-12 08:45:00', '2026-11-12 08:45:00'),
  (18, 2, 3, NULL, 'Fehler nicht nachvollziehbar', 'Manchmal geht etwas nicht. Genaueres kann ich nicht sagen.', 'Fehler', 'niedrig', 'Abgelehnt', '2026-11-12 17:15:00', '2026-11-12 17:15:00'),
  (19, 1, 1, NULL, 'Rechnungsnummer fehlt in der Übersicht', 'In der Rechnungsübersicht fehlt die Spalte mit der Rechnungsnummer.', 'Fehler', 'mittel', 'Neu', '2026-11-13 09:20:00', '2026-11-13 09:20:00'),
  (20, 2, 3, NULL, 'Mehrere Termine gleichzeitig verschieben', 'Es wäre praktisch, mehrere Termine auf einmal zu verschieben.', 'Wunsch', 'niedrig', 'Neu', '2026-11-13 12:00:00', '2026-11-13 12:00:00');

INSERT INTO kommentar (ticket_id, benutzer_id, text, intern, erstellt_am) VALUES
  (4, 4, 'Wir prüfen, ob das Format zu den Vorgaben der Buchhaltung passt.', 0, '2026-11-03 13:00:00'),
  (5, 5, 'Kann ich nachstellen: Der Termin erscheint nach dem Aktualisieren doppelt.', 1, '2026-11-04 15:00:00'),
  (5, 2, 'Es passiert nur, wenn ich vorher auf „Neu laden“ tippe.', 0, '2026-11-04 15:30:00'),
  (6, 4, 'Reproduzierbar. Vermutlich falsche Zeichenkodierung beim Import.', 1, '2026-11-04 16:00:00'),
  (6, 4, 'Der Fehler ist bestätigt und geht an die Entwicklung.', 0, '2026-11-04 16:05:00'),
  (7, 5, 'Sinnvoll. Wird auf die Liste für das nächste Release gesetzt.', 0, '2026-11-05 10:30:00'),
  (8, 4, 'Die Suche unterscheidet Groß- und Kleinschreibung. Bestätigt.', 0, '2026-11-05 16:30:00'),
  (9, 4, 'Absturz mit Android 14 nachgestellt. Hohe Dringlichkeit.', 1, '2026-11-06 09:00:00'),
  (9, 6, 'Ich übernehme das Ticket. Ursache vermutlich im Kalender-Modul.', 0, '2026-11-06 09:30:00'),
  (9, 6, 'Zwischenstand: Absturz tritt nur bei leerem Monat auf.', 1, '2026-11-09 11:00:00'),
  (10, 7, 'Ich übernehme das. Erste Vermutung: Zeitlimit des Servers.', 0, '2026-11-06 14:00:00'),
  (10, 1, 'Danke. Mir reichen auch 500 Zeilen pro Datei.', 0, '2026-11-06 14:20:00'),
  (11, 6, 'Die Zeit wurde ohne Zeitzone gespeichert. Korrigiert, bitte prüfen.', 0, '2026-11-10 15:00:00'),
  (11, 5, 'Kunde hat den Fehler gemeldet und wartet auf die Prüfung.', 1, '2026-11-10 15:30:00'),
  (12, 8, 'Fehlende Eingabeprüfung im Formular ergänzt. Lösung ist auf dem Testsystem.', 0, '2026-11-10 12:00:00'),
  (13, 7, 'Tippfehler korrigiert.', 0, '2026-11-10 14:00:00'),
  (13, 4, 'Geprüft: Auf der Startseite steht jetzt „Willkommen“.', 0, '2026-11-11 08:30:00'),
  (14, 8, 'Datenbankabfrage mit Index beschleunigt. Liste lädt jetzt in unter einer Sekunde.', 0, '2026-11-11 10:00:00'),
  (14, 5, 'Geprüft mit 500 Terminen, Zeit stimmt. Kann geschlossen werden.', 1, '2026-11-12 09:00:00'),
  (15, 6, 'Link zeigt jetzt auf die richtige Hilfeseite.', 0, '2026-11-12 10:00:00'),
  (15, 3, 'Bestätigt, danke!', 0, '2026-11-12 13:00:00'),
  (16, 7, 'Absage-Button ist eingebaut.', 0, '2026-11-12 15:00:00'),
  (16, 1, 'Funktioniert, danke.', 0, '2026-11-13 08:00:00'),
  (17, 5, 'Eine Geschmacksfrage lässt sich hier nicht umsetzen. Gerne ein konkreter Vorschlag.', 0, '2026-11-12 10:00:00'),
  (18, 4, 'Ohne Beschreibung der Schritte ist der Fehler nicht nachzustellen. Bitte neu melden.', 0, '2026-11-13 09:00:00'),
  (19, 5, 'Wir bestätigen das. Wird in den nächsten Tagen geprüft.', 0, '2026-11-13 11:00:00');
