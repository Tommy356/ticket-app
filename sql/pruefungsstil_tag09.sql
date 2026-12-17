-- ===========================================================================
-- pruefungsstil_tag09.sql – Drei Aufgaben im Prüfungsstil (Tag 9)
-- ===========================================================================
-- Die Tag-9-Aufgaben P10 bis P12 (P1 bis P9 stehen in sql/pruefungsstil.sql,
-- sql/pruefungsstil_tag07.sql und sql/pruefungsstil_tag08.sql).
-- Eine Aufgabe, ein Schema, eine Abfrage. Schreibe Deine Lösung zuerst auf Papier,
-- ohne Konsole und ohne Fehlermeldung. Probiere sie danach in der mysql-Konsole aus
-- (Datenbank ticketsystem, Stand direkt nach SOURCE sql/alles.sql, ohne neue Tickets von Dir).
-- Die Lösungen besprechen wir morgen früh gemeinsam.
--
-- Schema (Auszug):
--   benutzer(id, name, rolle, db_konto)
--   projekt(id, name)
--   ticket(id, projekt_id, ersteller_id, bearbeiter_id, titel, beschreibung, typ, schweregrad, status, erstellt_am, geaendert_am)
--   kommentar(id, ticket_id, benutzer_id, text, intern, erstellt_am)
-- ===========================================================================

USE ticketsystem;

-- AUFGABE P10 (4 Punkte, „haben kein …“): Zeige alle Benutzer, die noch kein Ticket erstellt haben.
-- Ausgabe: id und name, nach id sortiert.
-- Erwartet: 5 Zeilen.
-- (Deine Lösung)

-- AUFGABE P11 (5 Punkte, Rechnen mit einem Datum): Wie alt sind die offenen, kritischen Tickets?
-- Offen heißt: Der Status ist weder 'Geschlossen' noch 'Abgelehnt'. Kritisch: Schweregrad 'kritisch'.
-- Rechne das Alter in Tagen bis zum Stichtag 17.12.2026 aus (Funktion DATEDIFF).
-- Ausgabe: Ticketnummer (Spalte ticket_nr), titel und das Alter (Spalte tage), das älteste zuerst, nur die drei ältesten.
-- Erwartet: 3 Zeilen, das älteste Ticket ist 787 Tage alt.
-- (Deine Lösung)

-- AUFGABE P12 (5 Punkte, dieselbe Tabelle zweimal): Zeige die kritischen Tickets von Kunden, die gerade in Arbeit sind.
-- Gesucht sind Tickets mit Schweregrad 'kritisch' und Status 'In Arbeit', deren Ersteller die Rolle 'Kunde' hat.
-- Ausgabe: Ticketnummer (Spalte ticket_nr), titel, Name des Erstellers (Spalte ersteller)
--          und Name des Bearbeiters (Spalte bearbeiter), nach Ticketnummer sortiert.
-- Ein Ticket ohne Bearbeiter soll trotzdem erscheinen, mit '–' als Bearbeiter.
-- Erwartet: 2 Zeilen.
-- (Deine Lösung)
