-- ===========================================================================
-- auswertungen.sql – Join-Abfragen von Tag 2 (Musterlösung M2)
-- ===========================================================================
-- Voraussetzung: reset.sql ist gelaufen (240 Tickets, 25 Testfälle).
-- "Offen" bedeutet hier: Status ist nicht 'Geschlossen' und nicht 'Abgelehnt'.
-- ===========================================================================
-- Git push test .. erwartetes Ergebnis: Funktioniert, weil nichts wichtiges im commit ist. 

USE ticketsystem;

-- AUFGABE 1: Alle Tickets mit Titel, Projektname und Name des Erstellers.
-- Erwartet: 240 Zeilen.
SELECT t.id, t.titel, p.name AS projekt, b.name AS ersteller
FROM ticket t
JOIN projekt p ON p.id = t.projekt_id
JOIN benutzer b ON b.id = t.ersteller_id
ORDER BY t.id;

-- AUFGABE 2: Alle Tickets mit Titel und Name des Bearbeiters. Tickets ohne Bearbeiter
-- sollen trotzdem erscheinen (Spalte bearbeiter dann leer).
-- Erwartet: 240 Zeilen, davon 135 ohne Bearbeiter.
SELECT t.id, t.titel, b.name AS bearbeiter
FROM ticket t
LEFT JOIN benutzer b ON b.id = t.bearbeiter_id
ORDER BY t.id;

-- AUFGABE 3: Alle Tickets ohne Kommentar (Nummer und Titel).
-- Erwartet: 76 Zeilen.
SELECT t.id, t.titel
FROM ticket t
LEFT JOIN kommentar k ON k.ticket_id = t.id
WHERE k.id IS NULL
ORDER BY t.id;

-- AUFGABE 4: Die fünf Tickets mit den meisten Kommentaren (Nummer, Titel, Anzahl).
-- Erwartet: fünf Zeilen mit je 4 Kommentaren.
SELECT t.id, t.titel, COUNT(k.id) AS anzahl
FROM ticket t
JOIN kommentar k ON k.ticket_id = t.id
GROUP BY t.id, t.titel
ORDER BY anzahl DESC, t.id
LIMIT 5;

-- AUFGABE 5: Offene Tickets je Bearbeiter (Name, Anzahl), absteigend nach Anzahl.
-- Erwartet: drei Zeilen: Felix Braun 25, Paul Schmitt 25, Nina Roth 18.
SELECT b.name, COUNT(*) AS offen
FROM ticket t
JOIN benutzer b ON b.id = t.bearbeiter_id
WHERE t.status NOT IN ('Geschlossen', 'Abgelehnt')
GROUP BY b.name
ORDER BY offen DESC, b.name;

-- AUFGABE 6: Tickets je Projekt und Status (Projektname, Status, Anzahl).
-- Erwartet: 16 Zeilen, zum Beispiel Kundenportal / Neu: 44.
SELECT p.name, t.status, COUNT(*) AS anzahl
FROM ticket t
JOIN projekt p ON p.id = t.projekt_id
GROUP BY p.name, t.status
ORDER BY p.name, anzahl DESC;

-- AUFGABE 7: Wie viele interne Kommentare hat jede Person aus dem Support geschrieben?
-- Erwartet: Elif Demir 33, Jonas Maier 32.
SELECT b.name, COUNT(*) AS intern
FROM kommentar k
JOIN benutzer b ON b.id = k.benutzer_id
WHERE b.rolle = 'Support' AND k.intern = 1
GROUP BY b.name;

-- ZUSATZ: Wie viele Zeilen liefert  SELECT * FROM ticket, projekt;  (ohne ON)? Warum?
-- Antwort: 480 Zeilen (240 mal 2). Jede Zeile von ticket wird mit jeder Zeile von projekt
-- kombiniert (kartesisches Produkt).
