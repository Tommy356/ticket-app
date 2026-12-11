-- ===========================================================================
-- pruefungsstil.sql – Drei Aufgaben im Prüfungsstil (Tag 6, Wiederholung)
-- ===========================================================================
-- So fragen Prüfungen: Eine Aufgabe, ein Schema, eine Abfrage. Schreibe Deine Lösung unter die Aufgabe.
-- Probiere sie danach in der Konsole aus (Datenbank ticketsystem, Stand nach SOURCE sql/alles.sql).
-- Die Lösungen besprechen wir morgen früh gemeinsam. Du kannst es auch auf Papier versuchen.
--
-- Schema (Auszug):
--   benutzer(id, name, rolle, db_konto)
--   projekt(id, name)
--   ticket(id, projekt_id, ersteller_id, bearbeiter_id, titel, beschreibung, typ, schweregrad, status, erstellt_am, geaendert_am)
--   kommentar(id, ticket_id, benutzer_id, text, intern, erstellt_am)
-- ===========================================================================

USE ticketsystem;

-- AUFGABE P1 (4 Punkte, Gruppierung): Welche Personen sind bei mehr als 30 Tickets als Bearbeiter eingetragen?
-- Ausgabe: Name der Person und Anzahl der Tickets (Spalte anzahl), die meisten zuerst.
-- Erwartet: 2 Zeilen.



-- AUFGABE P2 (4 Punkte, Unterabfrage): Welche Benutzer haben noch kein einziges Ticket erstellt?
-- Ausgabe: Name und Rolle, sortiert nach id.
-- Erwartet: 4 Zeilen.



-- AUFGABE P3 (5 Punkte, Join): Zeige alle Tickets mit dem Schweregrad 'kritisch', die den Status 'Bestätigt' oder
-- 'In Arbeit' haben. Ausgabe: Ticketnummer, Titel, Projektname (Spalte projekt), Name des Erstellers (ersteller)
-- und Name des Bearbeiters (bearbeiter). Tickets ohne Bearbeiter gehören auch dazu. Sortiert nach Ticketnummer.
-- Erwartet: 3 Zeilen, bei einer ist der Bearbeiter leer (NULL).


