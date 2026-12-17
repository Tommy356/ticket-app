# Gesamttest im Rollenspiel (Tag 9)

Im Gesamttest läuft ein Ticket einmal durch den ganzen Workflow, vom Anlegen bis zum Schließen.
Dabei prüft Ihr alle Regeln, die wir in den letzten Tagen eingebaut haben.

## Rollen

| Rolle | Person in der Anwendung | Aufgabe im Test |
|---|---|---|
| Kunde | Lena Brandt, zum Gegentest Tobias Weiss | legt das Ticket an und verfolgt es |
| Support | Jonas Maier | prüft, bestätigt, verifiziert und schließt |
| Entwicklung | Paul Schmitt, zum Gegentest Nina Roth | übernimmt und behebt |
| Administrator | Alex Sommer | stellt das System bereit, prüft die Aufzeichnungen, sichert |

Jede Person im Team übernimmt eine Rolle. Sind mehr als vier Personen im Team, besetzt Ihr Rollen doppelt, und eine Person führt das Protokoll.
Eine Person teilt den Bildschirm. Auf ihrem Rechner läuft der Test. Wer an der Reihe ist, sagt an, was geschehen soll.

## Vorbereitung (Administrator)

1. Eigene Arbeit mit einem Commit sichern.
2. `SOURCE sql/alles.sql;` in der `mysql`-Konsole. Danach gibt es 240 Tickets.
3. In XAMPP Apache und MySQL starten, im Browser `http://localhost/TicketSystem/liste.php` öffnen.

## Drehbuch

| Nr. | Rolle | Aktion | Erwartet | Passt? |
|---|---|---|---|---|
| 1 | Kunde (Lena Brandt) | „Neues Ticket anlegen“: Titel `Gesamttest Team …`, Typ Fehler, Schweregrad hoch | Ticket 241 steht mit Status „Neu“ in der Liste (F-01) | |
| 2 | Kunde (Tobias Weiss) | Liste ansehen | Ticket 241 ist nicht zu sehen (F-02) | |
| 3 | Entwicklung (Paul Schmitt) | Liste ansehen | Ticket 241 ist noch nicht zu sehen, es ist nicht bestätigt (F-03) | |
| 4 | Support (Jonas Maier) | Ticket 241: „In Prüfung“, danach „Bestätigt“ | beide Wechsel klappen | |
| 5 | Entwicklung (Paul Schmitt) | Ticket 241 „Übernehmen“ | Status „In Arbeit“, Bearbeiter Paul Schmitt (F-05) | |
| 6 | Entwicklung (Nina Roth) | versucht, Ticket 241 zu übernehmen | geht nicht mehr: Das Ticket ist vergeben (F-05) | |
| 7 | Entwicklung (Paul Schmitt) | „Gefixt“ **ohne** Kommentar | Meldung: Für diesen Wechsel ist ein Kommentar Pflicht (F-09) | |
| 8 | Entwicklung (Paul Schmitt) | „Gefixt“ **mit** Kommentar | Wechsel klappt, der Kommentar ist gespeichert (F-06) | |
| 9 | Support (Jonas Maier) | „Verifiziert“, danach „Geschlossen“ | beide Wechsel klappen | |
| 10 | Kunde (Lena Brandt) | Ticket 241 ansehen, „Verlauf“ öffnen | Status „Geschlossen“, der Verlauf zeigt alle Schritte (F-07) | |
| 11 | Administrator | `SOURCE sql/gesamttest_pruefen.sql;` (vorher die Ticketnummer eintragen) | 7 Zeilen in der Statushistorie, 7 Zeilen im Audit-Log (F-07, F-08) | |
| 12 | Administrator | Abschluss-Sicherung nach `docs/backup.md`, Dateiname mit `_nach_gesamttest` | die Datei liegt in `backup/` (F-16) | |

Ob es die Knöpfe für verbotene Wege überhaupt gibt, hängt von der Oberfläche ab. Entscheidend ist: Die Datenbank lehnt sie ab.
Wer es genau wissen will, probiert es in der `mysql`-Konsole:

```
CALL sp_status_wechsel(241, 'Geschlossen', 4, NULL);
```

Erwartet, solange das Ticket nicht „Verifiziert“ ist: die Meldung, dass dieser Wechsel nicht erlaubt ist.

## Protokoll

Tragt in der Spalte „Passt?“ ein: ja, nein oder teilweise. Für jedes „nein“ und jedes „teilweise“ legt Ihr ein Ticket in der Anwendung an
(als Kunde oder Support, mit Titel, Beschreibung und Schweregrad). Auch Wünsche sind Tickets (Typ „Wunsch“).

## Übergabe

Am Ende fasst der Administrator zusammen und trägt es in `docs/betrieb.md` (Abschnitt 6) ein:

- Wie viele Schritte des Drehbuchs haben gepasst?
- Welche Tickets sind im Test neu entstanden (Nummer, Titel, Schweregrad)?
- Wie viele offene Tickets gibt es je Status (Aufgabe 6c in `sql/gesamttest_pruefen.sql`)?
