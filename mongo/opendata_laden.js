// ===========================================================================
// opendata_laden.js – Antwort der GovData-API in MongoDB laden (Tag 8, Aufgabe 7)
// ===========================================================================
// GovData (www.govdata.de) ist der Katalog für offene Verwaltungsdaten in Deutschland.
// Die Adresse
//
//   https://www.govdata.de/ckan/api/3/action/package_search?q=schulferien&rows=10
//
// liefert als JSON die Beschreibungen (Metadaten) der Datensätze, die zum Suchwort passen.
//
// Diese Datei liest eine gespeicherte Antwort und legt jeden Datensatz als eigenes Dokument
// in die Sammlung opendata (Datenbank ticketsystem).
//
//   Eigene Antwort:   daten/opendata/govdata_live.json         (von Dir im Browser gespeichert)
//   Ausweichdatei:    daten/opendata/govdata_schulferien.json  (Abruf vom 13.12.2026, liegt im Projekt)
//
// Gibt es die eigene Antwort, wird sie genommen. Sonst die Ausweichdatei.
//
// Aufruf in mongosh (im Projektordner gestartet):  load("mongo/opendata_laden.js")
// ===========================================================================

const fs = require("fs");
const eigene = "daten/opendata/govdata_live.json";
const ausweich = "daten/opendata/govdata_schulferien.json";

let quelle = null;
if (fs.existsSync(eigene)) { quelle = eigene; }
else if (fs.existsSync(ausweich)) { quelle = ausweich; }

if (quelle === null) {
  print("FEHLER: Weder " + eigene + " noch " + ausweich + " wurde gefunden.");
  print("Du bist im Ordner: " + process.cwd());
  print("Beende mongosh mit exit, wechsle in den Projektordner TicketSystem und starte mongosh dort neu.");
} else {
  let antwort = null;
  try {
    antwort = JSON.parse(fs.readFileSync(quelle, "utf8"));
  } catch (fehler) {
    print("FEHLER: " + quelle + " enthält kein gültiges JSON (" + fehler.message + ").");
    print("Speichere die Antwort der API noch einmal, als reinen Text und nicht als Webseite.");
  }

  if (antwort !== null) {
    // Aufbau der Antwort: { help: "...", success: true, result: { count: 7, results: [ {...}, {...} ] } }
    if (antwort.success !== true || !antwort.result || !Array.isArray(antwort.result.results)) {
      print("FEHLER: Die Datei " + quelle + " sieht nicht wie eine Antwort von package_search aus.");
    } else {
      db = db.getSiblingDB("ticketsystem");
      db.opendata.drop();
      const ergebnis = db.opendata.insertMany(antwort.result.results);
      print("Quelle:    " + quelle);
      print("Treffer laut API (result.count): " + antwort.result.count);
      print("Eingefügt: " + Object.keys(ergebnis.insertedIds).length + " Datensätze in die Sammlung opendata");
    }
  }
}
