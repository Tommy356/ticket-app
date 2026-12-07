-- ===========================================================================
-- auswertungen.sql – Join-Abfragen von Tag 2
-- ===========================================================================
-- Voraussetzung: reset.sql und import.sql sind gelaufen (240 Tickets, 25 Testfälle).
-- Schreibe unter jede Aufgabe Deine Abfrage. Die erwarteten Ergebnisse stehen
-- jeweils darüber. "Offen" bedeutet hier: Status ist nicht 'Geschlossen' und nicht 'Abgelehnt'.
-- ===========================================================================

USE ticketsystem;

-- AUFGABE 1: Alle Tickets mit Titel, Projektname und Name des Erstellers.
-- Erwartet: 240 Zeilen.


-- AUFGABE 2: Alle Tickets mit Titel und Name des Bearbeiters. Tickets ohne Bearbeiter
-- sollen trotzdem erscheinen (Spalte bearbeiter dann leer).
-- Erwartet: 240 Zeilen, davon 135 ohne Bearbeiter.


-- AUFGABE 3: Alle Tickets ohne Kommentar (Nummer und Titel).
-- Erwartet: 76 Zeilen.


-- AUFGABE 4: Die fünf Tickets mit den meisten Kommentaren (Nummer, Titel, Anzahl).
-- Erwartet: fünf Zeilen mit je 4 Kommentaren.


-- AUFGABE 5: Offene Tickets je Bearbeiter (Name, Anzahl), absteigend nach Anzahl.
-- Erwartet: drei Zeilen: Felix Braun 25, Paul Schmitt 25, Nina Roth 18.


-- AUFGABE 6: Tickets je Projekt und Status (Projektname, Status, Anzahl).
-- Erwartet: 16 Zeilen, zum Beispiel Kundenportal / Neu: 44.


-- AUFGABE 7: Wie viele interne Kommentare hat jede Person aus dem Support geschrieben?
-- Erwartet: Elif Demir 33, Jonas Maier 32.


-- ZUSATZ: Wie viele Zeilen liefert  SELECT * FROM ticket, projekt;  (ohne ON)? Warum?
