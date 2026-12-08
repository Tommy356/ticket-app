-- ===========================================================================
-- subselects.sql – Abfragen in Abfragen (Tag 3)
-- ===========================================================================
-- Voraussetzung: reset.sql ist gelaufen (240 Tickets, 25 Testfälle, 337 Kommentare).
-- Schreibe unter jede Aufgabe Deine Abfrage. Die erwarteten Ergebnisse stehen
-- jeweils darüber. Tabellen und Spalten siehe docs/ER-Modell.md.
-- "Offen" bedeutet: Status ist nicht 'Geschlossen' und nicht 'Abgelehnt'.
-- ===========================================================================

USE ticketsystem;

-- AUFGABE 1a: Alle Tickets ohne Kommentar (Nummer und Titel), diesmal mit NOT EXISTS.
-- Tipp: Der Subselect gehört zum Ticket der äußeren Abfrage (korreliert: WHERE k.ticket_id = t.id).
-- Erwartet: 76 Zeilen (dasselbe wie die LEFT-JOIN-Lösung von Tag 2).

SELECT t.id, t.titel
FROM ticket t
WHERE NOT EXISTS (SELECT 1 FROM kommentar k WHERE k.ticket_id = t.id)
ORDER BY t.id;


-- AUFGABE 1b: Dasselbe noch einmal mit NOT IN.
-- Erwartet: 76 Zeilen.

SELECT t.id, t.titel
FROM ticket t
WHERE t.id NOT IN (SELECT k.ticket_id FROM kommentar k)
ORDER BY t.id;


-- AUFGABE 2: Welche Benutzer haben mindestens ein Ticket mit Schweregrad 'kritisch' erstellt?
-- Verwende IN mit einem Subselect auf ticket. Ausgabe: Nummer und Name.
-- Erwartet: 4 Zeilen (Lena Brandt, Tobias Weiss, Sofia Klein, Jonas Maier).

SELECT b.id, b.name
FROM benutzer b
WHERE b.id IN (SELECT t.ersteller_id FROM ticket t WHERE t.schweregrad = 'kritisch')
ORDER BY b.id;


-- AUFGABE 3: Geschlossene Tickets, die länger gedauert haben als der Durchschnitt aller
-- geschlossenen Tickets. Dauer in Tagen: DATEDIFF(geaendert_am, erstellt_am).
-- Ausgabe: Nummer, Titel, Dauer in Tagen, längste zuerst.
-- Erwartet: 34 Zeilen.

SELECT t.id, t.titel, DATEDIFF(t.geaendert_am, t.erstellt_am) AS tage
FROM ticket t
WHERE t.status = 'Geschlossen'
  AND DATEDIFF(t.geaendert_am, t.erstellt_am) >
      (SELECT AVG(DATEDIFF(geaendert_am, erstellt_am)) FROM ticket WHERE status = 'Geschlossen')
ORDER BY tage DESC, t.id;


-- AUFGABE 4: Welche Benutzer haben noch nie ein Ticket bearbeitet (bearbeiter_id)?
-- Verwende NOT EXISTS. Ausgabe: Nummer, Name, Rolle.
-- Erwartet: 6 Zeilen (Lena Brandt, Tobias Weiss, Sofia Klein, Jonas Maier, Elif Demir, Alex Sommer).

SELECT b.id, b.name, b.rolle
FROM benutzer b
WHERE NOT EXISTS (SELECT 1 FROM ticket t WHERE t.bearbeiter_id = b.id)
ORDER BY b.id;

--
-- ZUSATZ zu Aufgabe 4: Schreibe dieselbe Abfrage mit NOT IN (Subselect auf ticket.bearbeiter_id).
-- Erwartet: 0 Zeilen. Warum? (Antwort als Kommentar unter die Abfrage schreiben.)

SELECT b.id, b.name, b.rolle
FROM benutzer b
WHERE b.id NOT IN (SELECT t.bearbeiter_id FROM ticket t)
ORDER BY b.id;
-- Antwort: ticket.bearbeiter_id enthält NULL (Tickets ohne Bearbeiter). Bei NOT IN ist der Vergleich mit NULL
-- weder wahr noch falsch (unbekannt), deshalb kommt keine Zeile heraus. NOT EXISTS hat dieses Problem nicht.


-- AUFGABE 5: Wie viele interne Kommentare hat jede Person aus dem Support geschrieben?
-- Löse es mit einem Subselect in der SELECT-Liste (statt mit JOIN und GROUP BY).
-- Erwartet: Elif Demir 33, Jonas Maier 32.

SELECT b.name,
       (SELECT COUNT(*) FROM kommentar k WHERE k.benutzer_id = b.id AND k.intern = 1) AS intern
FROM benutzer b
WHERE b.rolle = 'Support'
ORDER BY b.name;


-- AUFGABE 6: Tickets mit mehr Kommentaren als der Durchschnitt (gemessen an den Tickets,
-- die überhaupt Kommentare haben). Tipp: Zähle die Kommentare je Ticket in einer abgeleiteten
-- Tabelle (Subselect in FROM, mit Alias!) und vergleiche mit dem Durchschnitt dieser Zahlen.
-- Ausgabe: Ticketnummer und Anzahl, die meisten zuerst.
-- Erwartet: 58 Zeilen.

SELECT z.ticket_id, z.anzahl
FROM (SELECT ticket_id, COUNT(*) AS anzahl FROM kommentar GROUP BY ticket_id) z
WHERE z.anzahl > (SELECT AVG(y.anzahl)
                  FROM (SELECT COUNT(*) AS anzahl FROM kommentar GROUP BY ticket_id) y)
ORDER BY z.anzahl DESC, z.ticket_id;


-- AUFGABE 7: Wer hat die meisten offenen Tickets? Es können mehrere Personen gleichauf liegen.
-- Tipp: abgeleitete Tabelle mit den offenen Tickets je Bearbeiter, dazu der Vergleich mit dem Maximum.
-- Erwartet: zwei Zeilen: Felix Braun 25, Paul Schmitt 25.

SELECT o.name, o.offen
FROM (SELECT b.name, COUNT(*) AS offen
      FROM ticket t JOIN benutzer b ON b.id = t.bearbeiter_id
      WHERE t.status NOT IN ('Geschlossen', 'Abgelehnt')
      GROUP BY b.name) o
WHERE o.offen = (SELECT MAX(m.offen)
                 FROM (SELECT COUNT(*) AS offen FROM ticket
                       WHERE bearbeiter_id IS NOT NULL AND status NOT IN ('Geschlossen', 'Abgelehnt')
                       GROUP BY bearbeiter_id) m)
ORDER BY o.name;
