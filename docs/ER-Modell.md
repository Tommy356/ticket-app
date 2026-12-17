# ER-Modell der Ticket-App (Stand Tag 9, Musterlösung M8)

Das Modell startet bewusst klein und wächst mit dem Kurs. Am Tag 1 legst du vier Tabellen an, an Tag 2 kommt `testfall` dazu, an Tag 3 die Spalte `benutzer.db_konto` und drei Views.
An Tag 4 kam keine neue Tabelle dazu: Dort ging es um Transaktionen (die Übungstabelle `uebung_konto` gehört nicht zum Modell).
An Tag 5 kommen zwei Tabellen dazu: `statushistorie` und `audit_log`. Sie werden nicht von Hand befüllt, sondern von Triggern (`sql/trigger.sql`). Sie stehen in `sql/reset.sql` (`AUFGABE 1 (Tag 5)`).
An Tag 6 kommt die Tabelle `status_uebergang` dazu: der Workflow der Tickets als Daten (`sql/reset.sql`, `AUFGABE 1 (Tag 6)`). Die Procedures `sp_status_wechsel` und `sp_ticket_uebernehmen` lesen sie (`sql/prozeduren.sql`). Sie hat keine Fremdschlüssel und steht deshalb nicht im Diagramm.
An Tag 7 kommt keine neue Tabelle dazu. Neu sind: der Benutzer `Testsystem` (id 10, Konto `u_api`), zwei Views, die Procedure `sp_ticket_anlegen`, das Formular `neu.php` und die JSON-API im Ordner `api/`. (Die Übungstabelle `uebung_notiz` aus `uebung_prepared.php` gehört nicht zum Modell.)
An Tag 8 kommt in MariaDB keine neue Tabelle dazu. Neu ist die Sammlung `fehlerberichte` in MongoDB (Abschnitt „Fehlerberichte in MongoDB“). An Tag 9 kommt nichts Neues dazu: Das Modell wird gesichert, wiederhergestellt und dokumentiert (`docs/betrieb.md`).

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
    ticket   ||--o{ statushistorie : "hat Verlauf"
    benutzer |o--o{ statushistorie : "wechselt Status"
```

`audit_log` hat bewusst keine Verbindung (keine Fremdschlüssel): Ein Protokoll muss auch dann bleiben, wenn der Datensatz gelöscht wird.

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

### statushistorie (neu an Tag 5)

Je Statuswechsel eine Zeile. Gefüllt vom Trigger, nie von Hand.

| Spalte | Datentyp | Regeln |
|---|---|---|
| id | INT | Primärschlüssel, AUTO_INCREMENT |
| ticket_id | INT | Pflichtfeld, Fremdschlüssel auf `ticket(id)` mit `ON DELETE CASCADE` (wird das Ticket gelöscht, verschwindet sein Verlauf) |
| alter_status | VARCHAR(20) | darf leer sein (NULL beim allerersten Eintrag eines neuen Tickets) |
| neuer_status | VARCHAR(20) | Pflichtfeld |
| benutzer_id | INT | darf leer sein, Fremdschlüssel auf `benutzer(id)`. Wer hat gewechselt? Leer, wenn die Anwendung es nicht gesagt hat |
| zeitpunkt | DATETIME | Pflichtfeld, Standardwert `CURRENT_TIMESTAMP` |

### audit_log (neu an Tag 5)

Je Änderung an einem Ticket eine Zeile. Gefüllt vom Trigger. Keine Fremdschlüssel.

| Spalte | Datentyp | Regeln |
|---|---|---|
| id | INT | Primärschlüssel, AUTO_INCREMENT |
| tabelle | VARCHAR(50) | Pflichtfeld. Name der geänderten Tabelle, bei uns `ticket` |
| datensatz_id | INT | Pflichtfeld. Id des geänderten Datensatzes |
| aktion | ENUM('INSERT','UPDATE','DELETE') | Pflichtfeld |
| benutzer_id | INT | darf leer sein. Wer hat geändert? |
| zeitpunkt | DATETIME | Pflichtfeld, Standardwert `CURRENT_TIMESTAMP` |
| details | VARCHAR(500) | darf leer sein. Was wurde geändert, zum Beispiel `status: Bestätigt -> In Arbeit` (diese Spalte kommt zusätzlich zum Anforderungsdokument dazu) |

## Views (neu an Tag 3)

Eine View ist eine gespeicherte Abfrage. Die Oberfläche liest nur noch aus Views, nie direkt aus den Tabellen. Die Views stehen in `sql/views.sql`.

| View | Wer liest sie | Inhalt |
|---|---|---|
| `v_kunde_tickets` | Kunde | Nur die eigenen Tickets (nach Datenbankkonto), Anzahl der öffentlichen Kommentare |
| `v_support_tickets` | Support, Administrator | Alle Tickets, Anzahl aller und der internen Kommentare |
| `v_entwicklung_tickets` | Entwicklung | Tickets im Status „Bestätigt“ und „In Arbeit“ |
| `v_kunde_ticket_detail` (neu an Tag 7) | Kunde, JSON-API | Ein Ticket mit allen Angaben, nur die eigenen (nach Datenbankkonto) |
| `v_kunde_kommentare` (neu an Tag 7) | Kunde, JSON-API | Öffentliche Kommentare (intern = 0) der eigenen Tickets |
| `v_verlauf` (neu an Tag 5) | alle Rollen | Verlauf der Statuswechsel. Kunden sehen nur den Verlauf ihrer eigenen Tickets, Support, Entwicklung und Administrator den Verlauf aller Tickets |

### status_uebergang (neu an Tag 6)

Eine Zeile je erlaubtem Statuswechsel (Zustandsautomat). Alles, was nicht in der Tabelle steht, ist verboten.

| Spalte | Datentyp | Regeln |
|---|---|---|
| von_status | VARCHAR(20) | Pflichtfeld, Teil des Primärschlüssels |
| nach_status | VARCHAR(20) | Pflichtfeld, Teil des Primärschlüssels |
| rolle | ENUM('Kunde','Support','Entwicklung','Admin') | Pflichtfeld. Welche Rolle den Wechsel ausführen darf |
| kommentar_pflicht | TINYINT(1) | Pflichtfeld, Standardwert 0. Bei 1 ist der Wechsel ohne Kommentar nicht erlaubt |

Inhalt (8 Zeilen): Neu → In Prüfung (Support), In Prüfung → Bestätigt (Support), In Prüfung → Abgelehnt (Support, Kommentar Pflicht), Bestätigt → In Arbeit (Entwicklung), In Arbeit → Gefixt (Entwicklung, Kommentar Pflicht), Gefixt → Verifiziert (Support), Gefixt → In Arbeit (Support, Kommentar Pflicht), Verifiziert → Geschlossen (Support).

## Datenbankkonten (neu an Tag 3)

Die Konten stehen in `sql/rechte.sql`. Jedes bekommt nur die Rechte, die es braucht. Das Kennwort `kurs_pw` ist ein Testwert für den lokalen Kurs.

| Konto | Gehört zu | Rechte |
|---|---|---|
| `u_kunde_1`, `u_kunde_2`, `u_kunde_3` | Lena Brandt, Tobias Weiss, Sofia Klein | SELECT auf `v_kunde_tickets` und `v_verlauf`, EXECUTE auf `sp_ticket_anlegen` (Tag 7) |
| `u_support` | Jonas Maier, Elif Demir | SELECT auf `v_support_tickets`, `v_verlauf` und `status_uebergang`, EXECUTE auf `sp_status_wechsel` (Tag 6) und `sp_ticket_anlegen` (Tag 7) |
| `u_entwicklung` | Paul Schmitt, Nina Roth, Felix Braun | SELECT auf `v_entwicklung_tickets`, `v_verlauf` und `status_uebergang`, EXECUTE auf `sp_status_wechsel` und `sp_ticket_uebernehmen` (Tag 6) |
| `u_api` (neu an Tag 7) | Testsystem (Benutzer 10, Rolle Kunde), das Konto der JSON-API | SELECT auf `v_kunde_tickets`, `v_kunde_ticket_detail`, `v_kunde_kommentare` und `v_verlauf`, EXECUTE auf `sp_ticket_anlegen` |
| `u_admin` | Alex Sommer | alle Rechte auf `ticketsystem` |

Jeder Kunde hat ein eigenes Konto, damit die Datenbank selbst dafür sorgt, dass er nur seine Tickets sieht.

## Trigger (neu an Tag 5)

Die Trigger stehen in `sql/trigger.sql`. Sie gehören alle zur Tabelle `ticket`.

| Trigger | Zeitpunkt | Aufgabe |
|---|---|---|
| `tr_ticket_bi` | BEFORE INSERT | Leerzeichen im Titel entfernen, Titel unter 5 Zeichen ablehnen |
| `tr_ticket_bu` | BEFORE UPDATE | Status „In Arbeit“ nur mit Bearbeiter erlauben |
| `tr_ticket_ai` | AFTER INSERT | ersten Eintrag in `statushistorie` und `audit_log` schreiben |
| `tr_ticket_au` | AFTER UPDATE | Statuswechsel in `statushistorie`, Änderungen in `audit_log` |
| `tr_ticket_ad` | AFTER DELETE | Löschung in `audit_log` festhalten |

Wer handelt, erfährt der Trigger über die Sitzungsvariable `@benutzer_id`, die die Anwendung vor der Änderung setzt (`aktionen.php`).

## Procedures (neu an Tag 6, ergänzt an Tag 7)

Die Procedures stehen in `sql/prozeduren.sql`, die Rechte dazu in `sql/rechte_procedures.sql`. Aufgerufen werden sie mit `CALL`.

| Procedure | Parameter | Aufgabe |
|---|---|---|
| `sp_status_wechsel` | ticket_id, neuer_status, benutzer_id, kommentar | Wechsel prüfen (Workflow, Rolle, Kommentar), Status ändern, Kommentar schreiben, alles in einer Transaktion |
| `sp_ticket_anlegen` (neu an Tag 7) | projekt_id, ersteller_id, titel, beschreibung, typ, schweregrad | Neues Ticket anlegen (F-01): Person, Rolle, Konto, Projekt, Titel (5 bis 200 Zeichen), Typ und Schweregrad prüfen, Status immer „Neu“, gibt die neue Ticketnummer zurück |
| `sp_ticket_uebernehmen` | ticket_id, benutzer_id | Bestätigtes, freies Ticket der Entwicklung zuordnen und auf „In Arbeit“ setzen (Logik von Tag 4) |

Regelverstöße melden die Procedures mit `SIGNAL SQLSTATE '45000'` und einem Text. Die Anwendung (`aktionen.php`) zeigt den Text an. Die Procedures laufen mit den Rechten ihres Erstellers (`SQL SECURITY DEFINER`): Die Konten der Rollen dürfen nicht direkt in `ticket` schreiben, aber die Procedure ausführen.

## Fehlerberichte in MongoDB (neu an Tag 8)

Die Fehlerberichte (Anforderung F-15) liegen nicht in MariaDB, sondern als Dokumente in MongoDB: Datenbank `ticketsystem`, Sammlung `fehlerberichte`. Die Ausgangsdaten stehen in `mongo/fehlerberichte.json`, geladen werden sie in `mongosh` mit `load("mongo/berichte_laden.js")`.

| Feld | Inhalt | In jedem Bericht? |
|---|---|---|
| `_id` | Primärschlüssel, von MongoDB vergeben (ObjectId) | ja |
| `ticket_id` | Zahl: die Nummer des Tickets in MariaDB (`ticket.id`) | ja |
| `titel`, `gemeldet_von` | Texte | ja |
| `erstellt_am` | Datum | ja |
| `umgebung` | Unterdokument: `geraet`, `os`, je nach Gerät `browser`, `browser_version`, `app_version` und weitere | fast immer |
| `schritte` | Liste von Texten: die Schritte zum Nachstellen | ja |
| `erwartet`, `tatsaechlich` | Texte | ja |
| `reproduzierbar` | Text: immer, meistens oder manchmal | ja |
| `logauszug` | Text | nur bei manchen |
| `anhaenge` | Liste von Unterdokumenten mit `datei` und `typ` | nur bei manchen |

Einzelne Berichte haben weitere Felder. Das ist im Dokumentenmodell erlaubt: Ein Schema gibt es nicht.

**Verbindung zu MariaDB:** nur über die Ticketnummer. `fehlerberichte.ticket_id` entspricht `ticket.id`. Es gibt keinen Fremdschlüssel zwischen den beiden Systemen. Niemand prüft, ob es das Ticket gibt, und ein gelöschtes Ticket lässt seine Berichte zurück. Zu einem Ticket kann es keinen, einen oder mehrere Berichte geben.

Die Sammlung `opendata` (Aufgabe 7) enthält die Beschreibungen von Datensätzen aus GovData. Sie hat keine Verbindung zu den Tickets.

## Rollen

| Rolle | Aufgabe |
|---|---|
| Kunde | Meldet Fehler und Wünsche, testet Ergebnisse |
| Support | Qualifiziert und prüft Tickets |
| Entwicklung | Setzt bestätigte Tickets um |
| Admin | Verwaltet Datenbank und Benutzer |

## Status eines Tickets

Neu → In Prüfung → Bestätigt → In Arbeit → Gefixt → Verifiziert → Geschlossen.
Ein Ticket kann außerdem „Abgelehnt“ werden. Welche Wechsel erlaubt sind und wer sie ausführen darf, steht seit Tag 6 in der Tabelle `status_uebergang` (Zustandsautomat). Die Procedure `sp_status_wechsel` prüft das, und ein Trigger schreibt jeden Wechsel mit.
