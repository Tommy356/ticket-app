-- ===========================================================================
-- backup_pruefen.sql – Ist die Wiederherstellung vollständig? (Tag 9, Aufgabe 3)
-- ===========================================================================
-- Vergleicht die Datenbank ticketsystem (Original) mit ticketsystem_restore
-- (aus Deiner Sicherung wiederhergestellt). Erst Aufgabe 1 und 2 erledigen:
--   Aufgabe 1: Sicherung erstellen (mysqldump, siehe docs/backup.md)
--   Aufgabe 2: Sicherung in die leere Datenbank ticketsystem_restore einspielen
-- Ausführen in der mysql-Konsole als root:  SOURCE sql/backup_pruefen.sql;
--
-- information_schema ist das Verzeichnis des Servers. Dort steht, welche
-- Tabellen, Views, Trigger und Routinen es in welcher Datenbank gibt.
-- Erwartet (Stand direkt nach SOURCE sql/alles.sql): in beiden Datenbanken
--   8 Tabellen, 6 Views, 5 Trigger, 3 Routinen, 240 Tickets, 337 Kommentare.
-- ===========================================================================

-- BEISPIEL 3a: Tabellen und Views je Datenbank zählen (fertig, zum Abschauen)
SELECT table_schema AS datenbank,
       SUM(table_type = 'BASE TABLE') AS tabellen,
       SUM(table_type = 'VIEW')       AS views
  FROM information_schema.tables
 WHERE table_schema IN ('ticketsystem', 'ticketsystem_restore')
 GROUP BY table_schema;

-- AUFGABE 3b (Tag 9): Trigger je Datenbank zählen.
-- Tabelle information_schema.triggers, die Datenbank steht in der Spalte trigger_schema.
-- Ausgabe: datenbank, anzahl. Erwartet: zweimal 5.
-- (Deine Lösung: ein SELECT mit GROUP BY)

-- AUFGABE 3c (Tag 9): Routinen (Stored Procedures) je Datenbank zählen.
-- Tabelle information_schema.routines, die Datenbank steht in der Spalte routine_schema.
-- Ausgabe: datenbank, anzahl. Erwartet: zweimal 3.
-- Steht bei ticketsystem_restore keine Zeile, fehlte bei mysqldump die Option --routines.
-- (Deine Lösung: ein SELECT mit GROUP BY)

-- AUFGABE 3d (Tag 9): Zeilenzahlen vergleichen. Die Zeile für ticket ist fertig.
-- Ergänze je eine Zeile für kommentar, benutzer und testfall (mit UNION ALL).
-- Erwartet: ticket 240/240, kommentar 337/337, benutzer 10/10, testfall 25/25.
SELECT 'ticket' AS tabelle,
       (SELECT COUNT(*) FROM ticketsystem.ticket)         AS original,
       (SELECT COUNT(*) FROM ticketsystem_restore.ticket) AS restore
-- (Deine Lösung: dreimal UNION ALL SELECT ...)
;

-- BEISPIEL 3e: Prüfsumme über den Inhalt der Tabelle ticket (fertig).
-- Zwei gleiche Zahlen heißen: gleicher Inhalt. Gleiche Zeilenzahl allein beweist das nicht.
CHECKSUM TABLE ticketsystem.ticket, ticketsystem_restore.ticket;
