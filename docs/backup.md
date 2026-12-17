# Backup und Restore (Tag 9)

Diese Seite ist die Kurzanleitung für die Sicherung der Datenbank `ticketsystem` (Anforderung F-16).
Alle Befehle wurden mit MariaDB 10.11 ausgeführt. Die Programme liegen im XAMPP-Ordner, gleich neben `mysql`.

## Begriffe

| Begriff | Bedeutung |
|---|---|
| Backup (Sicherung) | eine Kopie der Daten, aus der sich die Datenbank wieder aufbauen lässt |
| Restore (Wiederherstellung) | das Einspielen einer Sicherung |
| Dump | eine Textdatei mit SQL-Befehlen (`CREATE TABLE`, `INSERT` und weitere), die die Datenbank neu aufbauen |
| `mysqldump` | das Programm, das den Dump schreibt (bei neueren Versionen heißt es auch `mariadb-dump`) |

## 1. Sicherung erstellen

`mysqldump` ist ein eigenes Programm. Du startest es im **Terminal im Projektordner**, nicht in der `mysql`-Konsole.

Windows (Eingabeaufforderung oder PowerShell):

```
C:\xampp\mysql\bin\mysqldump.exe -u root --routines --result-file=backup/ticketsystem_2026-12-17.sql ticketsystem
```

macOS:

```
/Applications/XAMPP/xamppfiles/bin/mysqldump -u root --routines --result-file=backup/ticketsystem_2026-12-17.sql ticketsystem
```

| Teil des Befehls | Bedeutung |
|---|---|
| `-u root` | als Benutzer root anmelden |
| `--routines` | auch die Stored Procedures sichern. Ohne diese Option fehlen sie in der Sicherung |
| `--result-file=...` | die Datei, in die der Dump geschrieben wird |
| `ticketsystem` | der Name der Datenbank, die gesichert wird |

Kommt keine Meldung, hat es geklappt. Die Datei liegt im Ordner `backup/` und ist etwa 110 KB groß.
Git lädt Sicherungen nicht hoch: `backup/*.sql` steht in `.gitignore`.

**Warum `--result-file` und nicht `>`?** In der PowerShell schreibt die Umleitung mit `>` die Datei in der Kodierung UTF-16.
Eine solche Datei lässt sich nicht wieder einspielen. Mit `--result-file` passiert das nicht.

## 2. Was in der Sicherung steht

Öffne die Datei in VS Code. Du findest:

| Inhalt | In der Sicherung? |
|---|---|
| Tabellen (`CREATE TABLE`) und Daten (`INSERT`) | ja |
| Views | ja |
| Trigger | ja |
| Stored Procedures | nur mit `--routines` |
| Datenbankkonten und Rechte (`CREATE USER`, `GRANT`) | **nein**. Sie gehören zum Server, nicht zur Datenbank `ticketsystem`. Bei uns stehen sie in `sql/rechte.sql` und `sql/rechte_procedures.sql` |
| Fehlerberichte in MongoDB | **nein**. MongoDB ist ein eigenes System mit einem eigenen Programm (`mongodump`) |

## 3. Wiederherstellen in eine leere Datenbank

In der `mysql`-Konsole (als root, im Projektordner gestartet):

```
CREATE DATABASE ticketsystem_restore CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE ticketsystem_restore;
SOURCE backup/ticketsystem_2026-12-17.sql;
```

Der Dump enthält kein `CREATE DATABASE` und kein `USE`. Er wird in die Datenbank eingespielt, die gerade gewählt ist.
Deshalb kannst Du ihn zur Probe in `ticketsystem_restore` einspielen, ohne das Original anzufassen.

## 4. Prüfen

```
SOURCE sql/backup_pruefen.sql;
```

Erwartet in beiden Datenbanken: 8 Tabellen, 6 Views, 5 Trigger, 3 Routinen, 240 Tickets, 337 Kommentare.

## 5. Der Ernstfall

```
DROP DATABASE ticketsystem;
CREATE DATABASE ticketsystem CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE ticketsystem;
SOURCE backup/ticketsystem_2026-12-17.sql;
```

Alles, was nach der Sicherung dazugekommen ist, ist danach weg. Eine Sicherung ist immer so alt wie ihr Zeitstempel.

## 6. Aufräumen

```
DROP DATABASE ticketsystem_restore;
```

## Wenn etwas nicht klappt

| Meldung oder Beobachtung | Ursache und Abhilfe |
|---|---|
| `mysqldump` wird nicht gefunden | den vollen Pfad benutzen (siehe oben) |
| `Can't create/write to file 'backup/...'` | Du stehst nicht im Projektordner, oder der Ordner `backup` fehlt |
| In `ticketsystem_restore` fehlen die Procedures | die Sicherung wurde ohne `--routines` erstellt. Neu sichern |
| `ERROR 1046: No database selected` beim `SOURCE` | vorher `USE ticketsystem_restore;` |
| Nach dem Einspielen sind neuere Daten verschwunden | kein Fehler: Der Dump löscht vorhandene Tabellen (`DROP TABLE IF EXISTS`) und legt sie mit dem Stand der Sicherung neu an |
