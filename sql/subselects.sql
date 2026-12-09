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
WHERE NOT EXISTS (
    SELECT 1
    FROM kommentar k
    WHERE k.ticket_id = t.id
);

-- AUFGABE 1b: Dasselbe noch einmal mit NOT IN.
-- Erwartet: 76 Zeilen.
SELECT t.id, t.titel
FROM ticket t
WHERE t.id NOT IN (
    SELECT k.ticket_id
    FROM kommentar k
);

-- AUFGABE 2: Welche Benutzer haben mindestens ein Ticket mit Schweregrad 'kritisch' erstellt?
-- Verwende IN mit einem Subselect auf ticket. Ausgabe: Nummer und Name.
-- Erwartet: 4 Zeilen (Lena Brandt, Tobias Weiss, Sofia Klein, Jonas Maier).
SELECT b.id, b.name
FROM benutzer b
WHERE b.id IN (
    SELECT t.ersteller_id
    FROM ticket t
    WHERE t.schweregrad = 'kritisch'
);

-- AUFGABE 3: Geschlossene Tickets, die länger gedauert haben als der Durchschnitt aller
-- geschlossenen Tickets. Dauer in Tagen: DATEDIFF(geaendert_am, erstellt_am).
-- Ausgabe: Nummer, Titel, Dauer in Tagen, längste zuerst.
-- Erwartet: 34 Zeilen.
SELECT t.id, t.titel,
       DATEDIFF(t.geaendert_am, t.erstellt_am) AS tage
FROM ticket t
WHERE t.status = 'Geschlossen'
AND DATEDIFF(t.geaendert_am, t.erstellt_am) > (
    SELECT AVG(DATEDIFF(geaendert_am, erstellt_am))
    FROM ticket
    WHERE status = 'Geschlossen'
)
ORDER BY tage DESC, t.id;

-- AUFGABE 4: Welche Benutzer haben noch nie ein Ticket bearbeitet (bearbeiter_id)?
-- Verwende NOT EXISTS. Ausgabe: Nummer, Name, Rolle.
-- Erwartet: 6 Zeilen (Lena Brandt, Tobias Weiss, Sofia Klein, Jonas Maier, Elif Demir, Alex Sommer).
SELECT b.id, b.name
FROM benutzer b
WHERE NOT EXISTS (
    SELECT 1
    FROM ticket t
    WHERE t.bearbeiter_id = b.id
);
-- ZUSATZ zu Aufgabe 4: Schreibe dieselbe Abfrage mit NOT IN (Subselect auf ticket.bearbeiter_id).
-- Erwartet: 0 Zeilen. Warum? (Antwort als Kommentar unter die Abfrage schreiben.)
SELECT b.id, b.name
FROM benutzer b
WHERE b.id NOT IN (
    SELECT t.bearbeiter_id
    FROM ticket t
);

-- AUFGABE 5: Wie viele interne Kommentare hat jede Person aus dem Support geschrieben?
-- Löse es mit einem Subselect in der SELECT-Liste (statt mit JOIN und GROUP BY).
-- Erwartet: Elif Demir 33, Jonas Maier 32.
SELECT b.name,
    (SELECT COUNT(*)
     FROM kommentar k
     WHERE k.benutzer_id = b.id
     AND k.intern = 1) AS anzahl
FROM benutzer b
WHERE b.rolle = 'Support'
ORDER BY anzahl DESC;

-- AUFGABE 6: Tickets mit mehr Kommentaren als der Durchschnitt (gemessen an den Tickets,
-- die überhaupt Kommentare haben). Tipp: Zähle die Kommentare je Ticket in einer abgeleiteten
-- Tabelle (Subselect in FROM, mit Alias!) und vergleiche mit dem Durchschnitt dieser Zahlen.
-- Ausgabe: Ticketnummer und Anzahl, die meisten zuerst.
-- Erwartet: 58 Zeilen.
SELECT t.id, t.titel, COUNT(k.id) AS anzahl
FROM ticket t
INNER JOIN kommentar k ON k.ticket_id = t.id
GROUP BY t.id, t.titel
HAVING COUNT(k.id) > (
    SELECT AVG(a.anzahl)
    FROM (
        SELECT COUNT(*) AS anzahl
        FROM kommentar
        GROUP BY ticket_id
    ) a
)
ORDER BY anzahl DESC, t.id;

-- AUFGABE 7: Wer hat die meisten offenen Tickets? Es können mehrere Personen gleichauf liegen.
-- Tipp: abgeleitete Tabelle mit den offenen Tickets je Bearbeiter, dazu der Vergleich mit dem Maximum.
-- Erwartet: zwei Zeilen: Felix Braun 25, Paul Schmitt 25.
SELECT b.name, COUNT(*) AS anzahl
FROM ticket t
JOIN benutzer b ON b.id = t.bearbeiter_id
WHERE t.status NOT IN ('Geschlossen', 'Abgelehnt')
GROUP BY b.id, b.name
HAVING COUNT(*) = (
    SELECT MAX(a.anzahl)
    FROM (
        SELECT COUNT(*) AS anzahl
        FROM ticket
        WHERE bearbeiter_id IS NOT NULL
        AND status NOT IN ('Geschlossen', 'Abgelehnt')
        GROUP BY bearbeiter_id
    ) a
)
ORDER BY b.name;