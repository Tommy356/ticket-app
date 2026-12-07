# ER-Modell der Ticket-App (Stand Tag 2)

Das Modell startet bewusst klein und wächst mit dem Kurs. Am Tag 1 legst du vier Tabellen an, an Tag 2 kommt `testfall` dazu.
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
