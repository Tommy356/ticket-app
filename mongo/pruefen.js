// ===========================================================================
// pruefen.js – prüft Deine Ergebnisse von Tag 8 in MongoDB
// ===========================================================================
// Aufruf in mongosh (im Projektordner gestartet):  load("mongo/pruefen.js")
// Die Datei ändert nichts. Sie liest nur und zeigt für jeden Punkt ein Häkchen oder ein Kreuz.
// ===========================================================================

db = db.getSiblingDB("ticketsystem");

(function () {
  let ok = 0, gesamt = 0;
  function punkt(text, bedingung, hinweis) {
    gesamt++;
    if (bedingung) { ok++; print("  ✓  " + text); }
    else { print("  ✗  " + text + (hinweis ? "\n       Hinweis: " + hinweis : "")); }
  }

  print("\nPrüfung Tag 8 (Datenbank " + db.getName() + ", Sammlung fehlerberichte)\n");

  const anzahl = db.fehlerberichte.countDocuments();
  punkt("Start: Die 13 Berichte aus fehlerberichte.json sind geladen (gefunden: " + anzahl + ")",
        anzahl >= 13 && db.fehlerberichte.countDocuments({ ticket_id: 9 }) === 2,
        'load("mongo/berichte_laden.js") ausführen. Achtung: Das löscht Deinen eigenen Bericht.');

  const eigener = db.fehlerberichte.findOne({ ticket_id: 19 });
  punkt("Aufgabe 2: Es gibt einen Bericht zu Ticket 19",
        eigener !== null,
        "ticket_id muss die Zahl 19 sein, nicht der Text \"19\".");

  const e = eigener || {};
  punkt("Aufgabe 2: Der Bericht hat titel, gemeldet_von, erwartet und tatsaechlich",
        ["titel", "gemeldet_von", "erwartet", "tatsaechlich"].every(f => typeof e[f] === "string" && e[f].length > 0),
        "Achte auf die genaue Schreibweise der Feldnamen (alles klein, ohne Umlaute).");
  punkt("Aufgabe 2: erstellt_am ist ein echtes Datum",
        e.erstellt_am instanceof Date,
        "new Date() verwenden, nicht einen Text in Anführungszeichen.");
  punkt("Aufgabe 2: umgebung ist ein Unterdokument mit geraet und os",
        e.umgebung !== undefined && e.umgebung !== null && typeof e.umgebung === "object"
          && typeof e.umgebung.geraet === "string" && typeof e.umgebung.os === "string",
        "umgebung: { geraet: \"...\", os: \"...\" }");
  punkt("Aufgabe 2: schritte ist eine Liste mit mindestens zwei Schritten",
        Array.isArray(e.schritte) && e.schritte.length >= 2,
        "schritte: [ \"...\", \"...\" ]");

  punkt("Aufgabe 3a: geprueft_von steht auf \"Jonas Maier\"",
        e.geprueft_von === "Jonas Maier",
        "updateOne mit $set. Ohne $set meldet MongoDB einen Fehler.");
  punkt("Aufgabe 3b: Der Schritt \"Seite neu laden: Die Spalte bleibt leer\" hängt an der Liste",
        Array.isArray(e.schritte) && e.schritte.includes("Seite neu laden: Die Spalte bleibt leer"),
        "updateOne mit $push. Der Text muss genau stimmen.");
  punkt("Aufgabe 3: Die übrigen Felder des Berichts sind noch da",
        typeof e.titel === "string" && Array.isArray(e.schritte) && e.schritte.length >= 3,
        "Sind Felder verschwunden, wurde das Dokument ersetzt statt geändert. Lege den Bericht neu an.");

  const indexe = db.fehlerberichte.getIndexes();
  punkt("Aufgabe 5: Es gibt einen Index auf ticket_id",
        indexe.some(i => i.key && Object.keys(i.key).length === 1 && i.key.ticket_id === 1),
        "db.fehlerberichte.createIndex({ ticket_id: 1 })");

  if (db.getCollectionNames().includes("opendata")) {
    const od = db.opendata.countDocuments();
    punkt("Aufgabe 7: Die Sammlung opendata enthält Datensätze von GovData (gefunden: " + od + ")", od > 0,
          'load("mongo/opendata_laden.js")');
  } else {
    print("  –  Aufgabe 7: Die Sammlung opendata gibt es noch nicht (load(\"mongo/opendata_laden.js\"))");
  }

  print("\nErgebnis: " + ok + " von " + gesamt + " Punkten erfüllt.\n");
})();
