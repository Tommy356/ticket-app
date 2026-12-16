-- ===========================================================================
-- pruefungsstil_tag08.sql – Drei Aufgaben im Prüfungsstil (Tag 8)
-- ===========================================================================
-- Die Tag-8-Aufgaben P7 bis P9 (P1 bis P3 stehen in sql/pruefungsstil.sql, P4 bis P6 in sql/pruefungsstil_tag07.sql).
-- Eine Aufgabe, ein Schema, eine Abfrage. Schreibe Deine Lösung unter die Aufgabe. Probiere sie danach in der
-- mysql-Konsole aus (Datenbank ticketsystem, Stand direkt nach SOURCE sql/alles.sql, ohne neue Tickets von Dir).
-- Versuche es zuerst auf Papier. In der Abschlussprüfung gibt es keine Konsole und keine Fehlermeldung.
-- Die Lösungen besprechen wir morgen früh gemeinsam.
--
-- Schema (Auszug):
--   benutzer(id, name, rolle, db_konto)
--   projekt(id, name)
--   ticket(id, projekt_id, ersteller_id, bearbeiter_id, titel, beschreibung, typ, schweregrad, status, erstellt_am, geaendert_am)
--   kommentar(id, ticket_id, benutzer_id, text, intern, erstellt_am)
-- ===========================================================================

USE ticketsystem;

-- AUFGABE P7 (5 Punkte, WHERE und HAVING zusammen): Zähle je Ersteller die offenen, schweren Tickets.
-- Offen heißt: Der Status ist weder 'Geschlossen' noch 'Abgelehnt'. Schwer heißt: Schweregrad 'hoch' oder 'kritisch'.
-- Zeige nur Personen mit mindestens 10 solchen Tickets.
-- Ausgabe: Name der Person und Anzahl (Spalte anzahl), die meisten zuerst.
-- Erwartet: 2 Zeilen.



-- AUFGABE P8 (5 Punkte, Unterabfrage mit Bezug nach außen): Zeige für jedes Projekt das neueste Ticket
-- (das mit dem spätesten Wert in erstellt_am).
-- Ausgabe: Projektname (Spalte projekt), Ticketnummer (ticket_nr), Titel und erstellt_am, sortiert nach Projektname.
-- Tipp: In der Unterabfrage steht MAX(erstellt_am) für dasselbe Projekt wie in der äußeren Abfrage.
-- Erwartet: 2 Zeilen.



-- AUFGABE P9 (4 Punkte, LEFT JOIN und Zählen): Wie viele Kommentare hat jede Person geschrieben?
-- Auch Personen ohne Kommentar gehören in die Liste, mit der Anzahl 0.
-- Ausgabe: Name, Rolle und Anzahl (Spalte anzahl), die meisten zuerst, bei gleicher Anzahl nach dem Namen.
-- Erwartet: 10 Zeilen, bei zwei Personen steht 0.



-- ZUSATZFRAGE (ohne Punkte, zum Nachdenken): In P9 liefert COUNT(*) bei den zwei Personen ohne Kommentar eine 1
-- und nicht 0. Warum? Schreibe zwei Sätze als Kommentar.
