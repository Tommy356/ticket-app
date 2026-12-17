-- ===========================================================================
-- gesamttest_pruefen.sql – Der Administrator prüft den Gesamttest (Tag 9, Aufgabe 6)
-- ===========================================================================
-- Nach dem Rollenspiel (docs/gesamttest.md) prüft der Administrator in der
-- Datenbank, ob alles so aufgezeichnet wurde, wie es im Protokoll steht.
-- Ausführen in der mysql-Konsole als root:  SOURCE sql/gesamttest_pruefen.sql;
-- Trage zuerst die Nummer Eures Test-Tickets ein (statt 241).
-- ===========================================================================

USE ticketsystem;
SET @nr = 241;

-- AUFGABE 6a (Tag 9): Der Weg des Tickets @nr durch den Workflow.
-- Tabelle statushistorie (ticket_id, alter_status, neuer_status, benutzer_id, zeitpunkt),
-- dazu der Name der Person aus benutzer. Älteste Zeile zuerst.
-- Ausgabe: zeitpunkt, alter_status, neuer_status, person.
-- Erwartet nach einem vollständigen Durchlauf: 7 Zeilen. Die erste entsteht beim Anlegen (alter_status ist NULL),
-- danach folgen sechs Wechsel bis 'Geschlossen'.
-- (Deine Lösung)

-- AUFGABE 6b (Tag 9): Was steht im Audit-Log zu diesem Ticket?
-- Tabelle audit_log (tabelle, datensatz_id, aktion, benutzer_id, zeitpunkt, details).
-- Gesucht sind die Zeilen mit tabelle = 'ticket' und datensatz_id = @nr, älteste zuerst.
-- Ausgabe: zeitpunkt, aktion, details.
-- (Deine Lösung)

-- AUFGABE 6c (Tag 9): Übergabe. Wie viele offene Tickets gibt es je Status?
-- Offen heißt: Der Status ist weder 'Geschlossen' noch 'Abgelehnt'.
-- Ausgabe: status, anzahl, die meisten zuerst.
-- Erwartet direkt nach SOURCE sql/alles.sql: 6 Zeilen, zusammen 182 Tickets
-- (Neu 73, In Arbeit 29, Gefixt 23, In Prüfung 23, Bestätigt 18, Verifiziert 16).
-- (Deine Lösung)
