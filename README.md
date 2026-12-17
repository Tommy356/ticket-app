# Ticket-App

Unser Kursprojekt im Baustein „Datenbanken und Programmieren“ (07.–18.12.2026).
Wir bauen in neun Tagen ein kleines Ticket-System für Fehler und Wünsche: Kunden melden, Support prüft, Entwicklung setzt um.

Alle Daten in diesem Projekt sind erfunden.

## Was du brauchst

- Git
- XAMPP mit PHP und MariaDB
- einen Code-Editor, zum Beispiel Visual Studio Code
- ab Tag 8: MongoDB (Server) und die MongoDB Shell `mongosh`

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

## Aufgabe Tag 9

Stand heute: Der Branch enthält die Musterlösung M8 von Tag 8 (gelöste Aufgaben in `mongo/aufgaben.js` und `mongo/opendata_aufgaben.js`, ausgefüllte Tabelle in `docs/vergleich_tag08.md`).
Neu sind der Ordner `backup/`, `docs/backup.md`, `docs/betrieb.md`, `docs/gesamttest.md`, `sql/backup_pruefen.sql`, `sql/gesamttest_pruefen.sql`, `sql/wiederholung_tag09.sql` und `sql/pruefungsstil_tag09.sql`. Die Stellen in den SQL-Dateien heißen `AUFGABE 3b (Tag 9)` bis `AUFGABE 6c (Tag 9)`. An den PHP-Dateien ändert Ihr heute nichts.

1. `git switch main`, `git pull`, dann `SOURCE sql/alles.sql;` in der `mysql`-Konsole.
2. Aufgabe 1: Sicherung mit `mysqldump` erstellen. Der Befehl steht in `docs/backup.md` und läuft im Terminal, nicht in der `mysql`-Konsole.
3. Aufgabe 2: die Sicherung in die leere Datenbank `ticketsystem_restore` einspielen.
4. Aufgabe 3: `sql/backup_pruefen.sql` ergänzen (`AUFGABE 3b` bis `3d`) und ausführen.
5. Aufgabe 4: der Ernstfall. Ein Ticket anlegen, `DROP DATABASE ticketsystem;`, wiederherstellen, prüfen.
6. Aufgabe 5: `docs/betrieb.md` ausfüllen (Datenmodell, Rechtekonzept, Backup-Plan).
7. Aufgabe 6 (zweite Nachmittagshälfte, alle Teams): Gesamttest im Rollenspiel nach `docs/gesamttest.md`, danach `sql/gesamttest_pruefen.sql` (`AUFGABE 6a` bis `6c`).
8. `sql/pruefungsstil_tag09.sql`: drei Aufgaben im Prüfungsstil (freiwillig, Lösungen morgen früh).
9. Eigener Branch: `git switch -c vorname-tag09`, freiwillig bis 17:00 Uhr hochladen.

**Geschafft, wenn:** `SOURCE sql/backup_pruefen.sql;` in `ticketsystem` und `ticketsystem_restore` dieselben Zahlen zeigt (8 Tabellen, 6 Views, 5 Trigger, 3 Routinen, 240 Tickets). Das ist Anforderung F-16.

**Wichtig:** `mysqldump` sichert nur die MariaDB-Datenbank `ticketsystem`. Die Datenbankkonten mit ihren Rechten und die Fehlerberichte in MongoDB stehen nicht in der Sicherung. Die Lösungen der Prüfungsaufgaben von Tag 8 stehen in `sql/pruefungsstil_tag08_loesungen.sql`.

**Reihenfolge nach jedem Reset:** `SOURCE sql/alles.sql;` baut die MariaDB-Datenbank in einem Zug auf (nur in der `mysql`-Konsole).

Die Datei `docs/ticket-vorlage.csv` ist die Vorlage, in der die User-Teams ihre Tickets sammeln. Seit dem Stand M7 lassen sich Tickets auch direkt in der Anwendung anlegen (`neu.php`).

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

### Dasselbe in VS Code

Alle Git-Aktionen gibt es auch in der IDE, ohne Terminal. Die Ansicht **Source Control** (deutsch: Quellcodeverwaltung) öffnest du über das Symbol in der linken Leiste oder mit `Strg+Umschalt+G` (Mac: `Ctrl+Shift+G`). Den aktuellen Branch siehst du unten links in der Statusleiste. Weitere Befehle findest du in der Befehlspalette (`Strg+Umschalt+P`, Mac: `Cmd+Shift+P`): `Git` eintippen und den Befehl wählen.

| Aktion | Terminal | VS Code |
|--------|----------|---------|
| Auf `main` wechseln | `git switch main` | Unten links auf den Branchnamen klicken und `main` wählen |
| Neuen Stand holen | `git pull` | In **Source Control** auf `⋯` klicken, dann **Pull** |
| Eigenen Branch anlegen | `git switch -c vorname-tag07` | Unten links auf den Branchnamen klicken, **Create new branch...** wählen, Namen eingeben, Enter |
| Änderungen vormerken | `git add .` | In **Source Control** bei **Changes** auf `+` klicken (alle Dateien) oder bei einer einzelnen Datei auf `+` |
| Commit | `git commit -m "Text"` | Text in das Nachrichtenfeld schreiben, **Commit** klicken |
| Hochladen | `git push -u origin vorname-tag07` | Beim ersten Mal **Publish Branch**, danach **Sync Changes** (bei der Anmeldung bei GitHub im Browser bestätigen) |
| Stand von `main` in den eigenen Branch holen | `git fetch origin`, dann `git merge origin/main` | `⋯`, **Fetch**. Danach `⋯`, **Branch**, **Merge Branch...** und `origin/main` wählen |

Gut zu wissen:

- Bevor du den Branch wechselst, erst committen. Sonst verweigert Git den Wechsel, wenn Dateien betroffen sind.
- Fragt VS Code beim Commit, ob alle Änderungen vorgemerkt werden sollen, antwortest du mit **Yes** (oder **Always**).
- Bei einem Merge-Konflikt zeigt die Datei die Auswahl **Accept Current Change**, **Accept Incoming Change** und **Accept Both Changes**. Danach `+` bei der Datei und **Commit**.
- Die Namen der Schaltflächen erscheinen in der Sprache deiner VS Code Installation. Die englischen Namen stehen hier, weil die Befehle `Git: ...` in der Befehlspalette ebenso heißen.

Einen Überblick über alle Befehle bekommst du im Git-Spickzettel des Kurses.

## Ordner

| Pfad | Inhalt |
|---|---|
| `index.php` | Setup-Prüfung, wächst später zur Oberfläche |
| `kundenreport.php` | CSV-Export des Kundenreports (Tag 2, Musterlösung) |
| `liste.php` | Ticketliste je Benutzer und Rolle (Tag 3, Musterlösung), ab Tag 4 mit Knopf „Übernehmen“ |
| `aktionen.php` | Aktionen, die Daten ändern (Tag 4 bis 6), ab Tag 7 Prüfen und Anlegen eines Tickets |
| `neu.php` | Formular „Neues Ticket“ (Tag 7) |
| `api/` | JSON-API: `index.php` (Router), `hilfen.php`, `tester.html`, `beispiele/` (Tag 7) |
| `uebung_prepared.php` | freiwillige Übungen zu Prepared Statements (Tag 7) |
| `demo_injection.php` | Vorführung SQL-Injection, nur auf localhost (Tag 7) |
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
| `docs/api.md` | Beschreibung der JSON-API (Tag 7) |
| `mongo/fehlerberichte.json` | 13 Fehlerberichte als JSON, die Ausgangsdaten für MongoDB (Tag 8) |
| `mongo/berichte_laden.js` | baut die Sammlung `fehlerberichte` in MongoDB neu auf (Tag 8) |
| `mongo/aufgaben.js` | Aufgaben 1 bis 5 zu MongoDB (Tag 8) |
| `mongo/pruefen.js` | prüft die Ergebnisse von Tag 8 und zeigt Häkchen (Tag 8) |
| `mongo/opendata_laden.js` | lädt die Antwort der GovData-API in die Sammlung `opendata` (Tag 8) |
| `mongo/opendata_aufgaben.js` | Aufgabe 7: Open Data abfragen (Tag 8) |
| `daten/opendata/` | gespeicherte Antwort der GovData-API mit Quellenvermerk (Tag 8) |
| `sql/fehlerbericht_relational.sql` | derselbe Fehlerbericht in MariaDB, relational und mit JSON-Spalte (Tag 8) |
| `sql/pruefungsstil.sql`, `sql/pruefungsstil_tag07.sql`, `sql/pruefungsstil_tag08.sql`, `sql/pruefungsstil_tag09.sql` | Aufgaben im Prüfungsstil P1 bis P12 |
| `docs/mongodb.md` | Kurzreferenz MongoDB und Vergleich mit SQL (Tag 8) |
| `docs/vergleich_tag08.md` | Tabelle zum Ausfüllen: relational oder Dokument (Tag 8) |
| `backup/` | Ablage für Deine Sicherungen, wird nicht hochgeladen (Tag 9) |
| `sql/backup_pruefen.sql` | vergleicht Original und wiederhergestellte Datenbank (Tag 9) |
| `sql/gesamttest_pruefen.sql` | Prüfabfragen des Administrators nach dem Gesamttest (Tag 9) |
| `sql/wiederholung_tag09.sql` | sechs kurze Aufgaben quer durch den Kurs (Tag 9, Vormittag) |
| `docs/backup.md` | Kurzanleitung Backup und Restore (Tag 9) |
| `docs/betrieb.md` | Betriebsdokumentation zum Ausfüllen (Tag 9) |
| `docs/gesamttest.md` | Drehbuch und Protokoll für den Gesamttest im Rollenspiel (Tag 9) |
