# MongoDB in der Ticket-App (Tag 8)

MongoDB speichert Dokumente statt Zeilen. Wir legen dort die Fehlerberichte ab, weil jeder Bericht andere Zusatzangaben hat. Das Ticket selbst bleibt in MariaDB.

## Begriffe im Vergleich

| MariaDB | MongoDB | Bemerkung |
|---|---|---|
| Datenbank | Datenbank | bei uns in beiden Systemen `ticketsystem` |
| Tabelle | Sammlung (Collection) | `fehlerberichte`, `opendata` |
| Zeile | Dokument | ein Fehlerbericht |
| Spalte | Feld | jedes Dokument darf andere Felder haben |
| Primärschlüssel | `_id` | MongoDB vergibt ihn selbst (ObjectId) |
| Fremdschlüssel | gibt es nicht | `ticket_id` ist nur eine Zahl, niemand prüft sie |
| JOIN | Unterdokument oder Liste im Dokument | zum Beispiel `umgebung` und `schritte` |

## Starten

1. MongoDB muss laufen. Unter Windows läuft es nach der Installation als Dienst „MongoDB“. Unter macOS: `brew services start mongodb/brew/mongodb-community`.
2. Ein Terminal im Projektordner `TicketSystem` öffnen und `mongosh` eingeben.
3. `load("mongo/berichte_laden.js")` legt die 13 Fehlerberichte neu an und wechselt in die Datenbank `ticketsystem`.

Beenden mit `exit`. Ein Befehl, der über mehrere Zeilen geht, wird erst ausgeführt, wenn alle Klammern geschlossen sind.

## Die wichtigsten Befehle

| Was | MongoDB (mongosh) | SQL zum Vergleich |
|---|---|---|
| Datenbanken zeigen | `show dbs` | `SHOW DATABASES;` |
| Datenbank wählen | `use ticketsystem` | `USE ticketsystem;` |
| Sammlungen zeigen | `show collections` | `SHOW TABLES;` |
| Alles lesen | `db.fehlerberichte.find()` | `SELECT * FROM t;` |
| Filtern | `db.fehlerberichte.find({ ticket_id: 9 })` | `WHERE ticket_id = 9` |
| Nur bestimmte Felder | `find({ ... }, { _id: 0, ticket_id: 1, titel: 1 })` | `SELECT ticket_id, titel` |
| Feld im Unterdokument | `find({ "umgebung.os": "Windows 11" })` | JOIN oder Spalte |
| Wert in einer Liste | `find({ schritte: "App öffnen" })` | JOIN auf eine zweite Tabelle |
| Vergleich | `find({ ticket_id: { $gt: 20 } })` | `WHERE ticket_id > 20` |
| Mehrere Werte | `find({ ticket_id: { $in: [1, 2, 5] } })` | `WHERE ticket_id IN (1, 2, 5)` |
| Feld vorhanden | `find({ logauszug: { $exists: true } })` | `WHERE logauszug IS NOT NULL` |
| Sortieren, begrenzen | `.sort({ erstellt_am: -1 }).limit(3)` | `ORDER BY erstellt_am DESC LIMIT 3` |
| Zählen | `db.fehlerberichte.countDocuments({ ... })` | `SELECT COUNT(*) ... WHERE ...` |
| Einfügen | `db.fehlerberichte.insertOne({ ... })` | `INSERT INTO ...` |
| Ändern | `updateOne({ Filter }, { $set: { feld: wert } })` | `UPDATE ... SET ... WHERE ...` |
| An eine Liste anhängen | `updateOne({ Filter }, { $push: { schritte: "..." } })` | `INSERT` in die zweite Tabelle |
| Löschen | `deleteOne({ Filter })` | `DELETE FROM ... WHERE ...` |
| Gruppieren | `aggregate([{ $group: { _id: "$umgebung.os", anzahl: { $sum: 1 } } }])` | `GROUP BY os` mit `COUNT(*)` |
| Index | `db.fehlerberichte.createIndex({ ticket_id: 1 })` | `CREATE INDEX ...` |

## Ein Fehlerbericht

```
{
  ticket_id: 9,                                   // Ticketnummer aus MariaDB (ticket.id)
  titel: "App stürzt beim Öffnen des Kalenders ab",
  gemeldet_von: "Sofia Klein",
  erstellt_am: ISODate("2026-11-06T08:20:00Z"),
  umgebung: { geraet: "Smartphone", os: "Android 14", app_version: "2.3.1" },
  schritte: ["App öffnen", "Unten auf „Kalender“ tippen", "Die App schließt sich sofort"],
  erwartet: "Der Kalender wird angezeigt.",
  tatsaechlich: "Die App schließt sich ohne Meldung.",
  logauszug: "FATAL EXCEPTION: main ...",
  reproduzierbar: "immer",
  anhaenge: [ { datei: "absturz.mp4", typ: "Video" }, { datei: "logcat.txt", typ: "Log" } ]
}
```

Feste Felder in jedem Bericht: `ticket_id`, `titel`, `gemeldet_von`, `erstellt_am`, `schritte`, `erwartet`, `tatsaechlich`, `reproduzierbar`. Alles andere kommt nur vor, wenn es etwas zu sagen gibt.

## Fallen

- Feldnamen unterscheiden Groß- und Kleinschreibung. `Umgebung` und `umgebung` sind zwei verschiedene Felder.
- `ticket_id: 9` (Zahl) und `ticket_id: "9"` (Text) sind verschiedene Werte. Eine Suche nach der Zahl findet den Text nicht.
- MongoDB prüft kein Schema. Ein Tippfehler im Feldnamen wird ohne Meldung gespeichert.
- `updateOne` braucht einen Operator wie `$set`. Ohne ihn kommt die Meldung „Update document requires atomic operators“.
- `load(...)` findet die Dateien nur, wenn `mongosh` im Projektordner gestartet wurde. Sonst kommt die Meldung „ENOENT: no such file or directory“.

## Ohne mongosh

Die Fehlerberichte lassen sich auch mit dem Programm `mongoimport` aus den MongoDB Database Tools laden (im Projektordner, in einem normalen Terminal und nicht in mongosh):

```
mongoimport --db ticketsystem --collection fehlerberichte --jsonArray --drop --file mongo/fehlerberichte.json
```

In MongoDB Compass geht es über die Oberfläche: Datenbank `ticketsystem` und Sammlung `fehlerberichte` anlegen, dann „Add Data“ und „Import JSON or CSV file“ wählen.
