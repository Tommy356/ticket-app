// ===========================================================================
// berichte_laden.js – Fehlerberichte in MongoDB neu aufbauen (Tag 8)
// ===========================================================================
// Das ist das Gegenstück zu sql/reset.sql, nur für MongoDB:
// Die Sammlung (Collection) fehlerberichte wird gelöscht und mit den 13 Berichten
// aus mongo/fehlerberichte.json neu gefüllt. Alles, was Du selbst eingefügt hast, ist danach weg.
//
// Aufruf: mongosh im Projektordner starten (dort, wo auch der Ordner mongo liegt), dann
//
//   load("mongo/berichte_laden.js")
//
// Danach bist Du in der Datenbank ticketsystem und kannst sofort abfragen:
//
//   db.fehlerberichte.countDocuments()
// ===========================================================================

const fs = require("fs");
const datei = "mongo/fehlerberichte.json";

if (!fs.existsSync(datei)) {
  print("FEHLER: Die Datei " + datei + " wurde nicht gefunden.");
  print("Du bist im Ordner: " + process.cwd());
  print("Beende mongosh mit exit, wechsle in den Projektordner TicketSystem und starte mongosh dort neu.");
} else {
  // EJSON liest auch die Schreibweise {"$date": "..."} und macht daraus ein echtes Datum.
  const berichte = EJSON.parse(fs.readFileSync(datei, "utf8"));

  db = db.getSiblingDB("ticketsystem");       // entspricht: use ticketsystem
  db.fehlerberichte.drop();                   // Sammlung löschen (samt Index)
  const ergebnis = db.fehlerberichte.insertMany(berichte);

  print("Datenbank: " + db.getName());
  print("Eingefügt: " + Object.keys(ergebnis.insertedIds).length + " Fehlerberichte in die Sammlung fehlerberichte");
  print("Kontrolle: db.fehlerberichte.countDocuments() liefert " + db.fehlerberichte.countDocuments());
}
