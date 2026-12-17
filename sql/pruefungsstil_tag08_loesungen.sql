-- ===========================================================================
-- pruefungsstil_tag08_loesungen.sql – Lösungen zu sql/pruefungsstil_tag08.sql (Tag 8)
-- ===========================================================================
-- Stand: direkt nach SOURCE sql/alles.sql (ohne neue Tickets). Mit neuen Tickets ändern sich die Zahlen.
USE ticketsystem;

-- P7 (5 Punkte): WHERE filtert einzelne Zeilen VOR dem Gruppieren (offen und schwer),
-- HAVING filtert die Gruppen DANACH (mindestens 10).
SELECT b.name, COUNT(*) AS anzahl
  FROM ticket t
  JOIN benutzer b ON b.id = t.ersteller_id
 WHERE t.status NOT IN ('Geschlossen', 'Abgelehnt')
   AND t.schweregrad IN ('hoch', 'kritisch')
 GROUP BY b.id, b.name
HAVING COUNT(*) >= 10
 ORDER BY anzahl DESC;
-- Erwartet: Sofia Klein 21, Lena Brandt 12
-- Typischer Fehler: Die Bedingung zu Status oder Schweregrad steht in HAVING. Das meldet einen Fehler oder zählt falsch,
-- weil status und schweregrad nach dem Gruppieren keine einzelnen Werte mehr sind.
-- Zweiter typischer Fehler: > 10 statt >= 10. "Mindestens 10" schließt die 10 ein.
-- Bewertungsvorschlag P7: 1 Punkt JOIN, 1 Punkt WHERE mit beiden Bedingungen, 1 Punkt GROUP BY,
-- 1 Punkt HAVING mit richtiger Grenze, 1 Punkt Sortierung.

-- P8 (5 Punkte): Die Unterabfrage wird für jede Zeile der äußeren Abfrage neu ausgewertet,
-- weil sie sich auf t.projekt_id bezieht (korrelierte Unterabfrage).
SELECT p.name AS projekt, t.id AS ticket_nr, t.titel, t.erstellt_am
  FROM ticket t
  JOIN projekt p ON p.id = t.projekt_id
 WHERE t.erstellt_am = (SELECT MAX(t2.erstellt_am)
                          FROM ticket t2
                         WHERE t2.projekt_id = t.projekt_id)
 ORDER BY p.name;
-- Erwartet: Kundenportal, Ticket 199, 2026-12-03 21:55:00 und Termin-App, Ticket 200, 2026-12-04 11:05:00
-- Typischer Fehler: SELECT p.name, MAX(t.erstellt_am), t.titel ... GROUP BY p.name. Das liefert das richtige Datum,
-- aber einen zufälligen Titel, weil titel weder gruppiert noch zusammengefasst ist.
-- Bewertungsvorschlag P8: 1 Punkt JOIN, 2 Punkte Unterabfrage mit MAX, 1 Punkt Bezug auf das Projekt der äußeren
-- Abfrage, 1 Punkt Sortierung.

-- P9 (4 Punkte): LEFT JOIN behält alle Personen. COUNT(k.id) zählt nur Zeilen, in denen k.id nicht NULL ist.
SELECT b.name, b.rolle, COUNT(k.id) AS anzahl
  FROM benutzer b
  LEFT JOIN kommentar k ON k.benutzer_id = b.id
 GROUP BY b.id, b.name, b.rolle
 ORDER BY anzahl DESC, b.name;
-- Erwartet: Jonas Maier 69, Elif Demir 68, Paul Schmitt 48, Felix Braun 36, Nina Roth 33, Lena Brandt 29,
--           Sofia Klein 27, Tobias Weiss 27, Alex Sommer 0, Testsystem 0
-- Bewertungsvorschlag P9: 1 Punkt LEFT JOIN, 1 Punkt COUNT(k.id), 1 Punkt GROUP BY, 1 Punkt Sortierung.

-- Zusatzfrage: Der LEFT JOIN liefert für eine Person ohne Kommentar genau eine Zeile, in der alle Spalten von kommentar
-- NULL sind. COUNT(*) zählt Zeilen und kommt deshalb auf 1. COUNT(k.id) zählt nur Werte, die nicht NULL sind, also 0.
