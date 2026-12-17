# Betriebsdokumentation Ticket-App (Tag 9)

Eine Betriebsdokumentation beschreibt, wie ein System betrieben wird: Was läuft wo, wer darf was, wie wird gesichert
und wie stellt man es nach einem Ausfall wieder her. Sie ist für die Person geschrieben, die das System übernimmt und
nicht dabei war, als es gebaut wurde. Fülle die Stellen mit `…` aus. Die Abfragen dazu stehen jeweils darüber.

Stand: 17.12.2026 · Team: …

## 1. Überblick

| Punkt | Angabe |
|---|---|
| Anwendung | Ticket-App (QA-Ticketsystem), Weboberfläche in PHP, JSON-API |
| Datenbanksystem | MariaDB, Version: … (`SELECT VERSION();`) |
| Datenbank | `ticketsystem`, Zeichensatz utf8mb4 |
| Zweites System | MongoDB, Datenbank `ticketsystem`, Sammlung `fehlerberichte` (Fehlerberichte, F-15) |
| Quelltext | GitHub-Repository `ticket-app`, Branch `main` |
| Neuaufbau ohne Daten | `SOURCE sql/alles.sql;` (Seed-Daten, keine echten Tickets) |

## 2. Datenmodell

Die Tabellen und ihre Beziehungen stehen in `docs/ER-Modell.md`. Zahlen zum Stand der Übergabe:

```
SELECT table_name, table_rows FROM information_schema.tables
 WHERE table_schema = 'ticketsystem' AND table_type = 'BASE TABLE';
```

`table_rows` ist bei InnoDB eine Schätzung. Genau zählt `SELECT COUNT(*) FROM ticket;`.

| Objekt | Anzahl |
|---|---|
| Tabellen | … |
| Views | … |
| Trigger | … |
| Stored Procedures | … |
| Tickets | … |

## 3. Rechtekonzept

Grundsatz: Jede Rolle hat ein eigenes Datenbankkonto und bekommt nur die Rechte, die sie braucht.
Kein Konto außer `u_admin` liest oder schreibt direkt in den Tabellen. Gelesen wird über Views, geändert über Stored Procedures.

```
SHOW GRANTS FOR 'u_kunde_1'@'localhost';
```

| Konto | Rolle | Lesen | Ändern |
|---|---|---|---|
| `u_kunde_1` bis `u_kunde_3` | Kunde | … | … |
| `u_support` | Support | … | … |
| `u_entwicklung` | Entwicklung | … | … |
| `u_api` | externe Systeme (API) | … | … |
| `u_admin` | Administrator | alle Rechte auf `ticketsystem` | alle Rechte auf `ticketsystem` |

Die Konten und Rechte stehen **nicht** in der Sicherung der Datenbank. Sie werden mit `sql/rechte.sql` und
`sql/rechte_procedures.sql` neu angelegt. Das Passwort `kurs_pw` gilt nur im Kurs.

## 4. Backup-Plan

| Frage | Antwort |
|---|---|
| Was wird gesichert? | … |
| Wie oft? | … |
| Wie viel Datenverlust ist im schlimmsten Fall möglich? | … |
| Wohin? | … |
| Wie lange aufbewahren? | … |
| Wer ist zuständig? | … |
| Wann wurde der Restore zuletzt getestet? | … |

Befehl für die Sicherung (Datum im Dateinamen anpassen):

```
…
```

## 5. Wiederherstellung Schritt für Schritt

1. …
2. …
3. …

## 6. Übergabe: Ergebnis des Gesamttests

| Punkt | Ergebnis |
|---|---|
| Schritte des Drehbuchs, die gepasst haben | … von 12 |
| Neue Tickets aus dem Test | … |
| Offene Tickets je Status | … |

## 7. Bekannte Grenzen

- Die Anmeldung in der Oberfläche ist eine Benutzerauswahl ohne Passwort. Für einen echten Betrieb fehlt eine Anmeldung.
- MariaDB und MongoDB werden getrennt gesichert. Niemand prüft, ob es zu einem Fehlerbericht das Ticket noch gibt.
- … (eigene Beobachtung)
