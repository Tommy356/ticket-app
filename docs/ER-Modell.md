# ER-Modell der Ticket-App (Stand Tag 4)

Das Modell startet bewusst klein und wächst mit dem Kurs. Am Tag 1 legst du vier Tabellen an, an Tag 2 kommt `testfall` dazu, an Tag 3 die Spalte `benutzer.db_konto` und drei Views.
An Tag 4 kommt keine neue Tabelle dazu: Dort geht es um Transaktionen (die Übungstabelle `uebung_konto` gehört nicht zum Modell).
Die Tabellen `statushistorie` und `audit_log` (Tag 5) folgen später.

## Diagramm

Ein Strich mit drei Zacken bedeutet „viele“. Lies: Ein Projekt hat viele Tickets, ein Benutzer erstellt viele Tickets.

```mermaid
erDiagram
    projekt  ||--o{ ticket    : "enthält"
    benutzer ||--o{ ticket    : "erstellt"
    benutzer |o--o{ ticket    : "bearbeitet"
    ticket   ||--o{ kommentar : "hat"
    benutzer ||--o{ kommentar : "schreibt"
    projekt  ||--o{ testfall  : "hat"
```

## Tabellen und Spalten

Alle Tabellen verwenden `ENGINE=InnoDB DEFAULT CHARSET=utf8mb4`.
Die Spalte `id` ist überall der Primärschlüssel und zählt mit `AUTO_INCREMENT` automatisch hoch.

### benutzer

| Spalte | Datentyp | Regeln |
|---|---|---|
| id | INT | Primärschlüssel, AUTO_INCREMENT |
| name | VARCHAR(100) | Pflichtfeld |
| rolle | ENUM('Kunde','Support','Entwicklung','Admin') | Pflichtfeld |
| db_konto | VARCHAR(50) | darf leer sein. Name des Datenbankkontos, mit dem die Person arbeitet (neu an Tag 3) |

### projekt (im Starter schon als Beispiel angelegt)

| Spalte | Datentyp | Regeln |
|---|---|---|
| id | INT | Primärschlüssel, AUTO_INCREMENT |
| name | VARCHAR(100) | Pflichtfeld |

### ticket

| Spalte | Datentyp | Regeln |
|---|---|---|
| id | INT | Primärschlüssel, AUTO_INCREMENT |
| projekt_id | INT | Pflichtfeld, Fremdschlüssel auf `projekt(id)` |
| ersteller_id | INT | Pflichtfeld, Fremdschlüssel auf `benutzer(id)` |
| bearbeiter_id | INT | darf leer sein (NULL), Fremdschlüssel auf `benutzer(id)` |
| titel | VARCHAR(200) | Pflichtfeld |
| beschreibung | TEXT | darf leer sein |
| typ | ENUM('Fehler','Wunsch') | Pflichtfeld, Standardwert 'Fehler' |
| schweregrad | ENUM('niedrig','mittel','hoch','kritisch') | Pflichtfeld, Standardwert 'mittel' |
| status | VARCHAR(20) | Pflichtfeld, Standardwert 'Neu' |
| erstellt_am | DATETIME | Pflichtfeld, Standardwert `CURRENT_TIMESTAMP` |
| geaendert_am | DATETIME | Pflichtfeld, Standardwert `CURRENT_TIMESTAMP`, bei jeder Änderung automatisch neu (`ON UPDATE CURRENT_TIMESTAMP`) |

### kommentar

| Spalte | Datentyp | Regeln |
|---|---|---|
| id | INT | Primärschlüssel, AUTO_INCREMENT |
| ticket_id | INT | Pflichtfeld, Fremdschlüssel auf `ticket(id)` |
| benutzer_id | INT | Pflichtfeld, Fremdschlüssel auf `benutzer(id)` |
| text | TEXT | Pflichtfeld |
| intern | TINYINT(1) | Pflichtfeld, Standardwert 0. 1 bedeutet: nur für Support und Entwicklung sichtbar |
| erstellt_am | DATETIME | Pflichtfeld, Standardwert `CURRENT_TIMESTAMP` |

### testfall (neu an Tag 2)

| Spalte | Datentyp | Regeln |
|---|---|---|
| id | INT | Primärschlüssel, AUTO_INCREMENT |
| projekt_id | INT | Pflichtfeld, Fremdschlüssel auf `projekt(id)` |
| titel | VARCHAR(200) | Pflichtfeld |
| erwartetes_ergebnis | TEXT | Pflichtfeld |

## Views (neu an Tag 3)

Eine View ist eine gespeicherte Abfrage. Die Oberfläche liest nur noch aus Views, nie direkt aus den Tabellen. Die Views stehen in `sql/views.sql`.

| View | Wer liest sie | Inhalt |
|---|---|---|
| `v_kunde_tickets` | Kunde | Nur die eigenen Tickets (nach Datenbankkonto), Anzahl der öffentlichen Kommentare |
| `v_support_tickets` | Support, Administrator | Alle Tickets, Anzahl aller und der internen Kommentare |
| `v_entwicklung_tickets` | Entwicklung | Tickets im Status „Bestätigt“ und „In Arbeit“ |

## Datenbankkonten (neu an Tag 3)

Die Konten stehen in `sql/rechte.sql`. Jedes bekommt nur die Rechte, die es braucht. Das Kennwort `kurs_pw` ist ein Testwert für den lokalen Kurs.

| Konto | Gehört zu | Rechte |
|---|---|---|
| `u_kunde_1`, `u_kunde_2`, `u_kunde_3` | Lena Brandt, Tobias Weiss, Sofia Klein | SELECT auf `v_kunde_tickets` |
| `u_support` | Jonas Maier, Elif Demir | SELECT auf `v_support_tickets` |
| `u_entwicklung` | Paul Schmitt, Nina Roth, Felix Braun | SELECT auf `v_entwicklung_tickets` |
| `u_admin` | Alex Sommer | alle Rechte auf `ticketsystem` |

Jeder Kunde hat ein eigenes Konto, damit die Datenbank selbst dafür sorgt, dass er nur seine Tickets sieht.

## Rollen

| Rolle | Aufgabe |
|---|---|
| Kunde | Meldet Fehler und Wünsche, testet Ergebnisse |
| Support | Qualifiziert und prüft Tickets |
| Entwicklung | Setzt bestätigte Tickets um |
| Admin | Verwaltet Datenbank und Benutzer |

## Status eines Tickets

Neu → In Prüfung → Bestätigt → In Arbeit → Gefixt → Verifiziert → Geschlossen.
Ein Ticket kann außerdem „Abgelehnt“ werden. Die genauen Regeln für Wechsel behandeln wir ab Tag 5.
