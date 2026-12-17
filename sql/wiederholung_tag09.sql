-- ===========================================================================
-- wiederholung_tag09.sql – Sechs kurze Aufgaben quer durch den Kurs (Tag 9, Vormittag)
-- ===========================================================================
-- Geführte Übung: Jede Person löst die Aufgaben allein, eine nach der anderen.
-- Nach jeder Aufgabe lösen wir gemeinsam auf. Richtzeit: 4 bis 5 Minuten je Aufgabe.
-- Start: mysql-Konsole als root, vorher einmal  SOURCE sql/alles.sql;
-- Die Zahlen gelten für den Stand direkt nach SOURCE sql/alles.sql.
-- ===========================================================================

USE ticketsystem;

-- AUFGABE W1 (Tag 2: Join, GROUP BY, HAVING): Wer hat mehr als 40 Tickets erstellt?
-- Ausgabe: name und anzahl, die meisten zuerst.
-- Erwartet: 3 Zeilen.
-- (Deine Lösung)

-- AUFGABE W2 (Tag 3: Subselect): Wie viele Tickets haben keinen einzigen Kommentar?
-- Ausgabe: eine Zahl (Spalte ohne_kommentar).
-- Erwartet: 76.
-- (Deine Lösung)

-- AUFGABE W3 (Tag 3: View): Lege die View v_w3_offen an. Sie zeigt je Projekt die Zahl der offenen Tickets.
-- Offen heißt: Der Status ist weder 'Geschlossen' noch 'Abgelehnt'.
-- Spalten: projekt, offen. Danach: SELECT * FROM v_w3_offen;
-- Erwartet: Kundenportal 107, Termin-App 75.
-- (Deine Lösung)

-- AUFGABE W4 (Tag 4: Transaktion): Erst vorhersagen, dann ausführen.
-- Welchen Schweregrad hat Ticket 1 nach diesen Befehlen, und wie viele Zeilen stehen in audit_log?
--   START TRANSACTION;
--   UPDATE ticket SET schweregrad = 'kritisch' WHERE id = 1;
--   SELECT schweregrad FROM ticket WHERE id = 1;
--   SELECT COUNT(*) FROM audit_log;
--   ROLLBACK;
--   SELECT schweregrad FROM ticket WHERE id = 1;
--   SELECT COUNT(*) FROM audit_log;
-- (Deine Vorhersage, dann ausführen)

-- AUFGABE W5 (Tag 5 und 6: Trigger und Stored Procedure): Erst vorhersagen, dann ausführen.
-- Ticket 1 hat den Status 'Neu'. Person 4 ist Jonas Maier (Support), Person 6 ist Paul Schmitt (Entwicklung).
-- Was passiert bei jedem der drei Aufrufe? Was steht danach in statushistorie?
--   CALL sp_status_wechsel(1, 'Geschlossen', 4, 'Abkürzung');
--   CALL sp_status_wechsel(1, 'In Prüfung', 6, NULL);
--   CALL sp_status_wechsel(1, 'In Prüfung', 4, NULL);
--   SELECT ticket_id, alter_status, neuer_status, benutzer_id FROM statushistorie;
-- (Deine Vorhersage, dann ausführen)

-- AUFGABE W6 (Tag 3: Rechte): Erst vorhersagen, dann ausführen.
-- Beende die Konsole (exit) und melde Dich als Kundin Lena Brandt an:
--   Windows: C:\xampp\mysql\bin\mysql.exe -u u_kunde_1 -pkurs_pw ticketsystem
--   macOS:   /Applications/XAMPP/xamppfiles/bin/mysql -u u_kunde_1 -pkurs_pw ticketsystem
-- Was liefern diese beiden Befehle?
--   SELECT COUNT(*) FROM ticket;
--   SELECT COUNT(*) FROM v_kunde_tickets;
-- (Deine Vorhersage, dann ausführen)
