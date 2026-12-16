-- ===========================================================================
-- pruefungsstil_tag07_loesungen.sql – Lösungen zu sql/pruefungsstil_tag07.sql (Tag 7)
-- ===========================================================================
-- Stand: direkt nach SOURCE sql/alles.sql (ohne neue Tickets). Mit neuen Tickets ändern sich die Zahlen.
USE ticketsystem;

-- P4 (4 Punkte): Gruppieren nach ZWEI Spalten (Projekt und Typ). Beide stehen im SELECT und im GROUP BY.
SELECT p.name AS projekt, t.typ, COUNT(*) AS anzahl
  FROM ticket t
  JOIN projekt p ON p.id = t.projekt_id
 GROUP BY p.id, p.name, t.typ
 ORDER BY p.name, t.typ;
-- Erwartet: Kundenportal Fehler 108, Kundenportal Wunsch 39, Termin-App Fehler 73, Termin-App Wunsch 20
-- Bewertungsvorschlag P4: 1 Punkt JOIN, 1 Punkt COUNT, 1 Punkt GROUP BY mit beiden Spalten, 1 Punkt Sortierung.

-- P5 (5 Punkte): Zwei gleichwertige Lösungen. Hier der Weg mit NOT EXISTS ...
SELECT t.id AS ticket_nr, t.titel, p.name AS projekt
  FROM ticket t
  JOIN projekt p ON p.id = t.projekt_id
 WHERE t.schweregrad = 'kritisch'
   AND t.status = 'Neu'
   AND NOT EXISTS (SELECT 1 FROM kommentar k WHERE k.ticket_id = t.id)
 ORDER BY t.id;
-- ... und der Weg mit LEFT JOIN und IS NULL (Ergebnis gleich):
--   SELECT t.id AS ticket_nr, t.titel, p.name AS projekt
--     FROM ticket t
--     JOIN projekt p ON p.id = t.projekt_id
--     LEFT JOIN kommentar k ON k.ticket_id = t.id
--    WHERE t.schweregrad = 'kritisch' AND t.status = 'Neu' AND k.id IS NULL
--    ORDER BY t.id;
-- Erwartet: Tickets 48, 103, 190, 213, 229, 235
-- Typischer Fehler: Die Bedingung k.id IS NULL in ON statt in WHERE. Dann entsteht kein Filter, und alle Tickets kommen.
-- Bewertungsvorschlag P5: 1 Punkt Projekt-JOIN, 1 Punkt Filter kritisch und Neu, 2 Punkte "keinen Kommentar" (Anti-Join), 1 Punkt Sortierung.

-- P6 (4 Punkte): Ein Prepared Statement in SQL. Die Platzhalter ? stehen im Text, die Werte kommen aus Variablen (@...).
SET @sg = 'hoch';
SET @st = 'In Arbeit';
PREPARE zaehle FROM 'SELECT COUNT(*) AS anzahl FROM ticket WHERE schweregrad = ? AND status = ?';
EXECUTE zaehle USING @sg, @st;
DEALLOCATE PREPARE zaehle;
-- Erwartet: anzahl = 4
-- Nachprüfung ohne Platzhalter: SELECT COUNT(*) FROM ticket WHERE schweregrad = 'hoch' AND status = 'In Arbeit';
-- Hinweis: Das ist die SQL-Form. In PHP schreibt man prepare() und execute() (Übung A bis E). Das Prinzip ist gleich:
-- Erst wird die Form des Befehls übermittelt, dann die Werte, getrennt voneinander.
-- Bewertungsvorschlag P6: 1 Punkt SET, 1 Punkt PREPARE mit Platzhaltern, 1 Punkt EXECUTE USING in der richtigen Reihenfolge, 1 Punkt DEALLOCATE.

-- Zusatzfrage: Beim Platzhalter bekommt die Datenbank zuerst den fertigen Befehl und danach die Werte getrennt. Ein Wert kann
-- darum nie zu einem Teil des Befehls werden, auch nicht mit Anführungszeichen darin. Beim Zusammenkleben entscheidet
-- erst die Datenbank, was Befehl und was Wert ist, und ein einziges vergessenes Sonderzeichen genügt für den Einbruch.
