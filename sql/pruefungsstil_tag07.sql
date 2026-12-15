-- pruefungsstil_tag07.sql: drei Aufgaben im Prüfungsstil (Tag 7). Schema: docs/ER-Modell.md
-- Stand: direkt nach SOURCE sql/alles.sql (ohne neue Tickets von Dir oder von der API).

USE ticketsystem;

-- AUFGABE P4 (4 Punkte): Wie viele Tickets gibt es je Projekt und Typ?
-- Ausgabe: projekt, typ, anzahl. Sortiert nach Projekt und Typ. Erwartet: 4 Zeilen.



-- AUFGABE P5 (5 Punkte): Welche kritischen Tickets mit Status 'Neu' haben keinen Kommentar?
-- Ausgabe: ticket_nr, titel, projekt. Sortiert nach ticket_nr. Erwartet: 6 Zeilen.



-- AUFGABE P6 (4 Punkte): Prepared Statement in SQL. Zähle die Tickets mit Schweregrad @sg ('hoch') und Status @st ('In Arbeit').
-- Ausgabe: anzahl. Erwartet: 4.



-- ZUSATZFRAGE (ohne Punkte, als Kommentar in zwei Sätzen): Warum schützt ein Platzhalter vor SQL-Injection?
