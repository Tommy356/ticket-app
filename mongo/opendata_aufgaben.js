// ===========================================================================
// opendata_aufgaben.js – Aufgabe 7: Open Data von GovData abfragen (Tag 8)
// ===========================================================================
// Vorher:  load("mongo/opendata_laden.js")
// Die Sammlung opendata enthält dann je Datensatz von GovData ein Dokument.
// Wichtige Felder eines Dokuments:
//   title            Titel des Datensatzes
//   notes            Beschreibung
//   organization     Unterdokument, title ist das Portal, über das der Datensatz zu GovData kam
//   num_resources    Anzahl der Dateien oder Dienste
//   resources        Liste der Dateien und Dienste. Je Eintrag unter anderem:
//                      format   Dateiformat als Adresse, zum Beispiel .../file-type/CSV
//                      license  Lizenz als Adresse, zum Beispiel http://dcat-ap.de/def/licenses/dl-by-de/2.0
//                      url      Adresse der Datei
//   extras           Liste aus Paaren key und value, zum Beispiel publisher_name und uri
//
// Die erwarteten Zahlen gelten für die Ausweichdatei daten/opendata/govdata_schulferien.json
// (Abruf vom 13.12.2026). Mit einer eigenen, neueren Antwort können sie abweichen.
// ===========================================================================

db = db.getSiblingDB("ticketsystem");

function zeige(titel, ergebnis) {
  print("\n--- " + titel + " ---");
  if (ergebnis !== undefined && ergebnis !== null && typeof ergebnis.toArray === "function") {
    ergebnis = ergebnis.toArray();
  }
  printjson(ergebnis);
}

// AUFGABE 7a: Wie viele Datensätze liegen in der Sammlung opendata? Erwartet: 7.
// (Deine Lösung)
db.opendata.countDocuments({})

// AUFGABE 7b: Zeige von allen Datensätzen den Titel, das Portal (organization.title) und die
// Anzahl der Ressourcen (num_resources), ohne _id, sortiert nach dem Titel.
// (Deine Lösung)
db.opendata.find(
  {},
  {
    _id: 0,
    title: 1,
    "organization.title": 1,
    num_resources: 1
  }
).sort({ title: 1 })

// AUFGABE 7c: Welche Datensätze bieten mindestens eine CSV-Datei an? Zeige nur den Titel.
// Das Format steht als Adresse im Feld format: http://publications.europa.eu/resource/authority/file-type/CSV
// Erwartet: 3 Datensätze.
// (Deine Lösung)
db.opendata.find(
  {
    "resources.format":
      "http://publications.europa.eu/resource/authority/file-type/CSV"
  },
  {
    _id: 0,
    title: 1
  }
)
// AUFGABE 7d: Welche Lizenzen kommen bei den Ressourcen vor? Erwartet: 2 verschiedene.
// (Deine Lösung. Tipp: db.opendata.distinct("feldname") liefert jeden Wert einmal)
db.opendata.distinct("resources.license")

// AUFGABE 7e (vorgegeben, nur ausführen und lesen): Wie viele Ressourcen gibt es je Lizenz?
// $unwind macht aus einem Dokument mit einer Liste viele Dokumente, eines je Listeneintrag.
// Das entspricht dem JOIN zwischen einer Tabelle datensatz und einer Tabelle ressource.
// Erwartet: dl-zero-de/2.0 mit 11 und dl-by-de/2.0 mit 10 Ressourcen.
zeige("7e: Ressourcen je Lizenz",
  db.opendata.aggregate([
    { $unwind: "$resources" },
    { $group: { _id: "$resources.license", anzahl: { $sum: 1 } } },
    { $sort: { anzahl: -1 } }
  ]));

// AUFGABE 7f: Suche den Datensatz mit dem Titel "Schulferien NRW". Zeige title, die Liste extras
// und von den Ressourcen nur format, license und url, ohne _id.
// Schreibe danach als Kommentar den Quellenvermerk, den die Lizenz dl-de/by-2-0 verlangt,
// wenn Du die CSV-Datei in einem eigenen Programm verwendest (drei Angaben, siehe Arbeitsauftrag).
// (Deine Lösung und Dein Quellenvermerk als Kommentar)
db.opendata.find(
  { title: "Schulferien NRW" },
  {
    _id: 0,
    title: 1,
    extras: 1,
    "resources.format": 1,
    "resources.license": 1,
    "resources.url": 1
  }
)

// „Datenlizenz Deutschland – Namensnennung – Version 2.0“ oder „dl-de/by
//2-0“ mit Verweis auf den Lizenztext unter www.govdata.de/dl-de/by-2-0
// https://www.govdata.de/ckan/api/3/action/package_search?q=schulferien&rows=10