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

-- SELECT t.id FROM ticket t WHERE NOT EXISTS (SELECT 1 FROM kommentar k WHERE k.ticket_id = t.id);

-- AUFGABE 1b: Dasselbe noch einmal mit NOT IN.
-- Erwartet: 76 Zeilen.

-- SELECT t.id FROM ticket t WHERE t.id NOT IN (SELECT k.ticket_id FROM kommentar k );

-- AUFGABE 2: Welche Benutzer haben mindestens ein Ticket mit Schweregrad 'kritisch' erstellt?
-- Verwende IN mit einem Subselect auf ticket. Ausgabe: Nummer und Name.
-- Erwartet: 4 Zeilen (Lena Brandt, Tobias Weiss, Sofia Klein, Jonas Maier).

-- SELECT u.id, u.name FROM benutzer u 
-- JOIN ticket t ON u.id = t.ersteller_id 
-- WHERE t.Schweregrad IN ("kritisch")
-- GROUP BY (u.id);

-- AUFGABE 3: Geschlossene Tickets, die länger gedauert haben als der Durchschnitt aller
-- geschlossenen Tickets. Dauer in Tagen: DATEDIFF(geaendert_am, erstellt_am).
-- Ausgabe: Nummer, Titel, Dauer in Tagen, längste zuerst.
-- Erwartet: 34 Zeilen.

-- SELECT t.titel from ticket t 
-- WHERE t.status = "geschlossen"
-- AND DATEDIFF(t.geaendert_am, t.erstellt_am) >
--     (
--         SELECT AVG(
--             DATEDIFF(ts.geaendert_am, ts.erstellt_am)
--         )
--         FROM ticket ts
--         WHERE ts.Status = 'geschlossen'
--     );

-- -- Fehlerquellen: Subselect bezieht sich ggf. auf ersten select 
-- --                  DATEDIFF Datum vertauscht


-- AUFGABE 4: Welche Benutzer haben noch nie ein Ticket bearbeitet (bearbeiter_id)?
-- Verwende NOT EXISTS. Ausgabe: Nummer, Name, Rolle.
-- Erwartet: 6 Zeilen (Lena Brandt, Tobias Weiss, Sofia Klein, Jonas Maier, Elif Demir, Alex Sommer).
--

-- SELECT u.id, u.name, u.rolle FROM benutzer u
-- WHERE NOT EXISTS ( SELECT 1 FROM ticket t WHERE t.bearbeiter_id = u.id);

-- ZUSATZ zu Aufgabe 4: Schreibe dieselbe Abfrage mit NOT IN (Subselect auf ticket.bearbeiter_id).
-- Erwartet: 0 Zeilen. Warum? (Antwort als Kommentar unter die Abfrage schreiben.)

-- SELECT u.id, u.name, u.rolle FROM benutzer u
-- WHERE u.id NOT IN (SELECT t.bearbeiter_id FROM ticket t);

-- Warum? Weil .. keine Ahnung benutz halt die andere Abfrage. 
        -- ist schwer zu erklären, ist SQL Logik - love it or hate it
        -- Es werden nur bearbeitete Tickets vom Subselect angezeigt. 
        -- SELECTIERE Benutzer die NICHT im SUBSELECT vorkommen. 
        -- Richtige Antwort falsche Frage 
        -- Wenn das hier so weiter geht will ich gar keinen IHK Abschluss mehr haben. 
        -- Gott sei dank ist bald Praktikum

-- AUFGABE 5: Wie viele interne Kommentare hat jede Person aus dem Support geschrieben?
-- Löse es mit einem Subselect in der SELECT-Liste (statt mit JOIN und GROUP BY).
-- Erwartet: Elif Demir 33, Jonas Maier 32.

-- SELECT u.name, 
-- (SELECT count(k.intern) FROM kommentar k WHERE k.benutzer_id = u.id and k.intern=1) as InterneKommentare
-- FROM Benutzer u;

-- Wichtig: k.intern=1  sonst counted der ALLE auch intern=0 


-- AUFGABE 6: Tickets mit mehr Kommentaren als der Durchschnitt (gemessen an den Tickets,
-- die überhaupt Kommentare haben). Tipp: Zähle die Kommentare je Ticket in einer abgeleiteten
-- Tabelle (Subselect in FROM, mit Alias!) und vergleiche mit dem Durchschnitt dieser Zahlen.
-- Ausgabe: Ticketnummer und Anzahl, die meisten zuerst.
-- Erwartet: 58 Zeilen.

-- Das ist ne Nuss ... 

-- SELECT 
--     t.id,
--     COUNT(k.id) AS anzahl_kommentare
-- FROM ticket t
-- JOIN kommentar k ON k.ticket_id = t.id
-- GROUP BY t.id
-- HAVING COUNT(k.id) > (
--     SELECT AVG(kommentar_anzahl)
--     FROM (
--         SELECT COUNT(*) AS kommentar_anzahl
--         FROM kommentar kk
--         GROUP BY kk.ticket_id
--     ) AS durchschnitt
-- )
-- ORDER BY anzahl_kommentare DESC;


-- AUFGABE 7: Wer hat die meisten offenen Tickets? Es können mehrere Personen gleichauf liegen.
-- Tipp: abgeleitete Tabelle mit den offenen Tickets je Bearbeiter, dazu der Vergleich mit dem Maximum.
-- Erwartet: zwei Zeilen: Felix Braun 25, Paul Schmitt 25.

-- SELECT 
--     (SELECT b.name FROM benutzer b WHERE bearbeiter_id=b.id) as Name,
--     anzahl_offene_tickets
-- FROM (
--     SELECT 
--         bearbeiter_id,
--         COUNT(*) AS anzahl_offene_tickets
--     FROM ticket 
--     WHERE status NOT IN ('geschlossen', 'gefixed', 'abgelehnt')
--       AND bearbeiter_id IS NOT NULL
--     GROUP BY bearbeiter_id
-- ) AS offene_tickets
-- WHERE anzahl_offene_tickets = (
--     SELECT MAX(anzahl)
--     FROM (
--         SELECT COUNT(*) AS anzahl
--         FROM ticket 
--         WHERE status NOT IN ('geschlossen', 'gefixed', 'abgelehnt')
--           AND bearbeiter_id IS NOT NULL
--         GROUP BY bearbeiter_id
--     ) AS maximum
-- );


