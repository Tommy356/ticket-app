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
SELECT t.id, t.titel, p.name AS projekt, b.name AS ersteller
FROM ticket t
JOIN projekt  p ON p.id = t.projekt_id
JOIN benutzer b ON b.id = t.ersteller_id
ORDER BY t.id;

-- AUFGABE 2: Alle Tickets mit Titel und Name des Bearbeiters. Tickets ohne Bearbeiter
-- sollen trotzdem erscheinen (Spalte bearbeiter dann leer).
-- Erwartet: 240 Zeilen, davon 135 ohne Bearbeiter.
-- LEFT JOIN behält auch die Tickets, bei denen bearbeiter_id NULL ist.
SELECT t.id, t.titel, b.name AS bearbeiter
FROM ticket t
LEFT JOIN benutzer b ON b.id = t.bearbeiter_id
ORDER BY t.id;

-- AUFGABE 3: Alle Tickets ohne Kommentar (Nummer und Titel).
-- Erwartet: 76 Zeilen.
-- Muster "Zeilen ohne Gegenstück": LEFT JOIN und IS NULL (nicht = NULL).
SELECT t.id, t.titel
FROM ticket t
LEFT JOIN kommentar k ON k.ticket_id = t.id
WHERE k.id IS NULL
ORDER BY t.id;

-- AUFGABE 4: Die fünf Tickets mit den meisten Kommentaren (Nummer, Titel, Anzahl).
-- Erwartet: fünf Zeilen mit je 4 Kommentaren.
-- Zusätzlich nach t.id sortiert, damit bei gleicher Anzahl immer dieselben Tickets erscheinen.
SELECT t.id, t.titel, COUNT(k.id) AS anzahl
FROM ticket t
JOIN kommentar k ON k.ticket_id = t.id
GROUP BY t.id, t.titel
ORDER BY anzahl DESC, t.id
LIMIT 5;

-- AUFGABE 5: Offene Tickets je Bearbeiter (Name, Anzahl), absteigend nach Anzahl.
-- Erwartet: drei Zeilen: Felix Braun 25, Paul Schmitt 25, Nina Roth 18.
-- INNER JOIN: Tickets ohne Bearbeiter zählen hier nicht mit.
SELECT b.name, COUNT(*) AS anzahl
FROM ticket t
JOIN benutzer b ON b.id = t.bearbeiter_id
WHERE t.status NOT IN ('Geschlossen', 'Abgelehnt')
GROUP BY b.name
ORDER BY anzahl DESC, b.name;

-- AUFGABE 6: Tickets je Projekt und Status (Projektname, Status, Anzahl).
-- Erwartet: 16 Zeilen, zum Beispiel Kundenportal / Neu: 44.
SELECT p.name AS projekt, t.status, COUNT(*) AS anzahl
FROM ticket t
JOIN projekt p ON p.id = t.projekt_id
GROUP BY p.name, t.status
ORDER BY p.name, t.status;

-- AUFGABE 7: Wie viele interne Kommentare hat jede Person aus dem Support geschrieben?
-- Erwartet: Elif Demir 33, Jonas Maier 32.
SELECT b.name, COUNT(*) AS interne_kommentare
FROM kommentar k
JOIN benutzer b ON b.id = k.benutzer_id
WHERE b.rolle = 'Support'
  AND k.intern = 1
GROUP BY b.name
ORDER BY interne_kommentare DESC;

-- ZUSATZ: Wie viele Zeilen liefert  SELECT * FROM ticket, projekt;  (ohne ON)? Warum?
-- Antwort: 480 Zeilen (240 Tickets x 2 Projekte). Ohne Verknüpfungsbedingung wird jede
-- Zeile aus ticket mit jeder Zeile aus projekt kombiniert (kartesisches Produkt / CROSS JOIN).
-- Jedes Ticket erscheint also einmal mit seinem richtigen und einmal mit dem falschen Projekt.
SELECT COUNT(*) AS zeilen FROM ticket, projekt;
