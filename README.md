# Ticket-App

Unser Kursprojekt im Baustein „Datenbanken und Programmieren“ (07.–18.12.2026).
Wir bauen in neun Tagen ein kleines Ticket-System für Fehler und Wünsche: Kunden melden, Support prüft, Entwicklung setzt um.

Alle Daten in diesem Projekt sind erfunden.

## Was du brauchst

- Git
- XAMPP mit PHP und MariaDB
- einen Code-Editor, zum Beispiel Visual Studio Code

## Einrichten (einmalig)

1. Repository klonen, und zwar in den Ordner `htdocs` von XAMPP.
   - Windows: `C:\xampp\htdocs`
   - macOS: `/Applications/XAMPP/xamppfiles/htdocs`

   ```
   git clone https://github.com/BENUTZER/REPOSITORY.git TicketSystem
   ```

   Die Adresse (`BENUTZER/REPOSITORY`) nennt der Trainer.

2. In XAMPP **Apache** und **MySQL** (das ist MariaDB) starten.
3. Die Datei `config.example.php` kopieren und die Kopie `config.php` nennen. Bei einer frischen XAMPP-Installation musst du nichts ändern.
4. Im Browser `http://localhost/TicketSystem/` öffnen. Du siehst die Setup-Prüfung. Solange die Tabellen fehlen, steht dort „fehlt“. Das ändern wir gleich.

## Datenbank aufbauen

Die Datei `sql/reset.sql` baut die komplette Datenbank neu auf. **Sie löscht dabei die Datenbank `ticketsystem`** und legt sie wieder an.

Das Programm `mysql` liegt im XAMPP-Ordner. Öffne ein Terminal (Windows: Eingabeaufforderung) im Projektordner und starte es mit dem vollen Pfad:

- Windows: `C:\xampp\mysql\bin\mysql.exe -u root`
- macOS: `/Applications/XAMPP/xamppfiles/bin/mysql -u root`

Dort führst du die Datei aus:

```
SOURCE sql/reset.sql;
```

Alternativ importierst du die Datei in phpMyAdmin (`http://localhost/phpmyadmin`) über „Importieren“.

## Neu im UI

Die Ticketliste ist die erste Seite der Anwendung im Browser. So rufst du sie auf:

1. In XAMPP **Apache** und **MySQL** starten (siehe „Einrichten“).
2. Im Browser `http://localhost/TicketSystem/liste.php` öffnen.
3. Oben bei „Benutzer“ eine Person auswählen, zum Beispiel Paul Schmitt (Rolle Entwicklung). Die Liste zeigt dann die Tickets, die diese Rolle sehen darf.

Die Seite lässt sich auch direkt mit einem Benutzer aufrufen: `http://localhost/TicketSystem/liste.php?benutzer=ID` (statt `ID` die Nummer des Benutzers).
Seit Tag 4 hat die Rolle Entwicklung in der Liste eine Spalte „Aktion“ mit dem Knopf „Übernehmen“. Ab Tag 5 gibt es dort außerdem den Link „Verlauf“ (siehe Aufgabe Tag 5).
Sieht du statt der Liste eine Fehlermeldung, hilft die Setup-Prüfung unter `http://localhost/TicketSystem/`.

**Fehler 1045 „Access denied for user 'u_entwicklung'@'localhost'“:** Das Datenbankkonto dieses Benutzers gibt es bei dir noch nicht. Die Konten legt `sql/rechte.sql` an. Starte `mysql` als root im Projektordner und führe aus:

```
SOURCE sql/rechte.sql;
```

Danach die Seite neu laden. Funktioniert nur ein Benutzer (zum Beispiel Lena Brandt), fehlen die übrigen Konten. Mit `SOURCE sql/alles.sql;` baust du zugleich **Datenbank, Views und Konten** neu auf.

## Aufgabe Tag 5

Stand heute: `sql/transaktionen.sql`, `aktionen.php`, `liste.php` und `test_status.php` enthalten jetzt die Musterlösung M4 von Tag 4.
Neu sind `sql/trigger_uebung.sql`, `sql/trigger.sql`, `verlauf.php` sowie Gerüste in `sql/reset.sql`, `sql/views.sql`, `sql/rechte.sql`, `aktionen.php` und `liste.php`. Die Stellen heißen `AUFGABE 1 (Tag 5)` bis `AUFGABE 9 (Tag 5)`.

1. `git switch main`, `git pull`, dann `SOURCE sql/alles.sql;` in der `mysql`-Konsole (baut Datenbank, Views, Konten und Trigger neu auf).
2. `sql/trigger_uebung.sql`: Trigger von Hand an einer Übungstabelle (Übungen A bis F). **Nicht in phpMyAdmin**, `DELIMITER` gibt es nur in der Konsole.
3. `sql/reset.sql`: die Tabellen `statushistorie` und `audit_log` anlegen (`AUFGABE 1`). Spalten siehe `docs/ER-Modell.md`.
4. `sql/trigger.sql`: die Trigger für Verlauf und Protokoll (`AUFGABE 2` bis `4`) und die beiden Prüf-Trigger (`AUFGABE 5`).
5. `aktionen.php`: der Datenbank sagen, wer handelt (`AUFGABE 6`, `SET @benutzer_id`).
6. `sql/views.sql` und `sql/rechte.sql`: die View `v_verlauf` und ihre Rechte (`AUFGABE 7`).
7. `verlauf.php` und `liste.php`: Verlauf-Seite und Link in der Ticketliste (`AUFGABE 8` und `9`).
8. Eigener Branch: `git switch -c vorname-tag05`, freiwillig bis 17:00 Uhr hochladen.

**Geschafft, wenn:** Jeder Statuswechsel automatisch in `statushistorie` und `audit_log` erscheint (zum Beispiel beim Übernehmen von Ticket 6 durch Paul Schmitt), der Verlauf des Tickets in `verlauf.php` zu sehen ist und die beiden Prüf-Trigger falsche Eingaben mit ERROR 1644 ablehnen.

**Reihenfolge nach jedem Reset:** `SOURCE sql/alles.sql;` baut alles in einem Zug auf (nur in der `mysql`-Konsole).

Hinweis: Trigger wirken erst ab dem Moment, in dem es sie gibt. Die 240 vorhandenen Tickets haben deshalb noch keinen Verlauf. Die Anwendung nutzt weiterhin die Verwaltungsverbindung für Schreibaktionen (Zwischenlösung bis Tag 6).

Die Datei `docs/ticket-vorlage.csv` ist die Vorlage, in der die User-Teams ihre Tickets sammeln.

## So arbeiten wir mit Git

`main` ist der offizielle Stand. Nur der Trainer ändert `main`. Du arbeitest immer in einem eigenen Branch.

**Jeden Morgen:** den neuen Stand holen und die Datenbank neu aufbauen.

```
git switch main
git pull
```

Danach `sql/reset.sql` erneut ausführen.

**Eigene Arbeit** (Beispiel für Tag 1):

```
git switch -c vorname-tag01
git add .
git commit -m "Tabellen angelegt"
git push -u origin vorname-tag01
```

Das Hochladen bis 17:00 Uhr ist freiwillig. Der Trainer sieht sich die Branches am Abend an. Wenn du möchtest, kannst du auf GitHub einen Pull Request stellen.

Einen Überblick über alle Befehle bekommst du im Git-Spickzettel des Kurses.

## Ordner

| Pfad | Inhalt |
|---|---|
| `index.php` | Setup-Prüfung, wächst später zur Oberfläche |
| `kundenreport.php` | CSV-Export des Kundenreports (Tag 2, Musterlösung) |
| `liste.php` | Ticketliste je Benutzer und Rolle (Tag 3, Musterlösung), ab Tag 4 mit Knopf „Übernehmen“ |
| `aktionen.php` | Aktionen, die Daten ändern, in Transaktionen (Tag 4) |
| `test_status.php` | Testseite für den Statuswechsel mit Kommentar (Tag 4, Zusatz) |
| `daten/` | CSV-Dateien für den Import (Tag 2) |
| `db.php` | Hilfsfunktionen: Datenbankverbindungen (`db()`, `db_konto()`) und Escaping |
| `config.example.php` | Vorlage für die Zugangsdaten |
| `config.php` | deine persönliche Kopie, wird **nicht** hochgeladen |
| `sql/reset.sql` | baut die Datenbank neu auf |
| `sql/import.sql` | Datenimport von Tag 2 (Musterlösung, steht jetzt auch in reset.sql) |
| `sql/auswertungen.sql` | Join-Abfragen von Tag 2 (Musterlösung) |
| `sql/subselects.sql` | Subselect-Aufgaben von Tag 3 (Musterlösung) |
| `sql/views.sql` | Views der Ticket-App (Tag 3, Musterlösung) |
| `sql/rechte.sql` | Datenbankkonten und Rechte (Tag 3, Musterlösung) |
| `sql/transaktionen.sql` | Aufgaben zu Transaktionen und Sperren (Tag 4) |
| `sql/alles.sql` | reset, views und rechte in einem Zug |
| `docs/ER-Modell.md` | Tabellen und Spalten |
