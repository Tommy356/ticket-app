// ===========================================================================
// aufgaben.js – Aufgaben 1 bis 5 zu MongoDB (Tag 8)
// ===========================================================================
// So arbeitest Du:
//   1. mongosh im Projektordner starten, dann  load("mongo/berichte_laden.js")
//   2. Jede Aufgabe zuerst direkt in mongosh ausprobieren.
//   3. Den Befehl, der funktioniert, unter die Aufgabe in diese Datei schreiben.
//      So steht Deine Lösung im Branch.
//   4. Am Ende prüfen:  load("mongo/pruefen.js")
//
// Die ganze Datei auf einmal ausführen (nach berichte_laden.js):  load("mongo/aufgaben.js")
// Damit ein Ergebnis auf dem Bildschirm erscheint, steht es in zeige(...).
//
// Datenbank: ticketsystem, Sammlung (Collection): fehlerberichte
// Stand: direkt nach load("mongo/berichte_laden.js") mit 13 Berichten.
// ===========================================================================

db = db.getSiblingDB("ticketsystem");

// Hilfsfunktion: gibt eine Überschrift und das Ergebnis aus.
function zeige(titel, ergebnis) {
  print("\n--- " + titel + " ---");
  if (ergebnis !== undefined && ergebnis !== null && typeof ergebnis.toArray === "function") {
    ergebnis = ergebnis.toArray();
  }
  printjson(ergebnis);
}

// ---------------------------------------------------------------------------
// AUFGABE 1 (Tag 8): Abfragen mit find
// ---------------------------------------------------------------------------

// AUFGABE 1a: Alle Berichte zu Ticket 9. Erwartet: 2 Berichte.
// (Deine Lösung: zeige("1a", db.fehlerberichte.find({ ... })); )
db.fehlerberichte.find({
    ticket_id: 9
})
// AUFGABE 1b: Alle Berichte, die unter Windows 11 entstanden sind (Feld os im Unterdokument umgebung).
// Zeige nur ticket_id und titel, ohne _id. Erwartet: 4 Berichte (Tickets 1, 6, 12, 48).
// (Deine Lösung. Tipp: Der Feldname mit Punkt steht in Anführungszeichen: "umgebung.os")
db.fehlerberichte.find(
    { "umgebung.os": "Windows 11" },
    { ticket_id: 1, titel: 1, _id: 0 }
)
// AUFGABE 1c: Wie viele Berichte haben einen Logauszug? Erwartet: 5.
// (Deine Lösung. Tipp: countDocuments und der Operator $exists)
db.fehlerberichte.countDocuments({
    logauszug: { $exists: true }
})

// AUFGABE 1d: Alle Berichte, an denen ein Screenshot hängt (Feld typ in der Liste anhaenge).
// Zeige nur ticket_id und anhaenge, ohne _id. Erwartet: 4 Berichte (Tickets 1, 5, 12, 26).
// (Deine Lösung. Tipp: Auch in eine Liste von Unterdokumenten greifst Du mit dem Punkt: "anhaenge.typ")
db.fehlerberichte.find(
    { "anhaenge.typ": "Screenshot" },
    { ticket_id: 1, anhaenge: 1, _id: 0 }
)
// AUFGABE 1e: Die drei neuesten Berichte (Feld erstellt_am), der neueste zuerst.
// Zeige ticket_id, titel und erstellt_am, ohne _id. Erwartet: Tickets 14, 12, 11.
// (Deine Lösung. Tipp: .sort({ feld: -1 }) sortiert absteigend, .limit(3) begrenzt)
db.fehlerberichte.find(
    {},
    { ticket_id: 1, titel: 1, erstellt_am: 1, _id: 0 }
).sort(
    { erstellt_am: -1 }
).limit(3)
// AUFGABE 1f: Alle Berichte von einem Smartphone oder Tablet (Feld geraet im Unterdokument umgebung).
// Zeige ticket_id und umgebung, ohne _id, sortiert nach ticket_id. Erwartet: 6 Berichte.
// Frage zum Nachdenken: Es gibt 7 Berichte von Smartphone oder Tablet. Welcher fehlt, und warum?
// (Deine Lösung. Tipp: der Operator $in mit einer Liste)
// (Deine Antwort auf die Frage als Kommentar)
db.fehlerberichte.find(
    {
        "umgebung.geraet": {
            $in: ["Smartphone", "Tablet"]
        }
    },
    {
        ticket_id: 1,
        umgebung: 1,
        _id: 0
    }
).sort(
    { ticket_id: 1 }
)
// ---------------------------------------------------------------------------
// AUFGABE 2 (Tag 8): Einen eigenen Fehlerbericht anlegen (F-15)
// ---------------------------------------------------------------------------
// Lege einen Bericht zu Ticket 19 an ("Rechnungsnummer fehlt in der Übersicht", gemeldet von Lena Brandt).
// Pflichtfelder: ticket_id (Zahl 19), titel, gemeldet_von, erstellt_am (new Date()),
//                umgebung mit geraet und os, schritte (Liste mit mindestens zwei Schritten),
//                erwartet, tatsaechlich.
// Denk Dir die Inhalte selbst aus. Zusätzliche Felder sind erlaubt.
// (Deine Lösung: db.fehlerberichte.insertOne({ ... }) )
db.fehlerberichte.insertOne({
    ticket_id: 19,
    titel: "Rechnungsnummer fehlt in der Übersicht",
    gemeldet_von: "Lena Brandt",
    erstellt_am: new Date(),

    umgebung: {
        geraet: "Windows-PC",
        os: "Windows 11"
    },

    schritte: [
        "Im System anmelden.",
        "Den Bereich Rechnungsübersicht öffnen.",
        "Eine vorhandene Rechnung auswählen und die Übersicht anzeigen lassen."
    ],

    erwartet: "Die Rechnungsnummer wird in der Rechnungsübersicht korrekt angezeigt.",

    tatsaechlich: "Die Rechnungsnummer fehlt in der Übersicht, obwohl die Rechnung gespeichert wurde.",

    prioritaet: "Mittel",
    status: "Offen"
});
// ---------------------------------------------------------------------------
// AUFGABE 3 (Tag 8): Den eigenen Bericht ändern
// ---------------------------------------------------------------------------

// AUFGABE 3a: Setze in Deinem Bericht zu Ticket 19 das Feld geprueft_von auf "Jonas Maier".
// Das Feld gibt es noch nicht. $set legt es an.
// (Deine Lösung: db.fehlerberichte.updateOne({ Filter }, { $set: { ... } }) )
db.fehlerberichte.updateOne(
    { ticket_id: 19 },
    {
        $set: {
            geprueft_von: "Jonas Maier"
        }
    }
);
// AUFGABE 3b: Hänge an die Liste schritte Deines Berichts einen weiteren Schritt an:
// "Seite neu laden: Die Spalte bleibt leer".
// (Deine Lösung. Tipp: der Operator $push)
db.fehlerberichte.updateOne(
    { ticket_id: 19 },
    {
        $push: {
            schritte: "Seite neu laden: Die Spalte bleibt leer"
        }
    }
);
// ---------------------------------------------------------------------------
// AUFGABE 4 (Tag 8): Auswerten mit aggregate
// ---------------------------------------------------------------------------
// Wie viele Berichte gibt es je Betriebssystem (umgebung.os)? Die häufigsten zuerst,
// bei gleicher Anzahl nach dem Namen sortiert.
// Erwartet (Stand nach Aufgabe 2 mit Windows 11 im eigenen Bericht): Windows 11 mit 5 an erster Stelle,
// Android 14 mit 3. Ein Eintrag hat _id null. Das ist der Bericht zu Ticket 37.
// (Deine Lösung: db.fehlerberichte.aggregate([ { $group: { ... } }, { $sort: { ... } } ]) )
db.fehlerberichte.aggregate([
    {
        $group: {
            _id: "$umgebung.os",
            anzahl: { $sum: 1 }
        }
    },
    {
        $sort: {
            anzahl: -1,
            _id: 1
        }
    }
]);
// ---------------------------------------------------------------------------
// AUFGABE 5 (Tag 8): Ein Index auf ticket_id
// ---------------------------------------------------------------------------
// Die Ticket-App fragt Berichte immer über die Ticketnummer ab. Lege dafür einen Index an
// und zeige danach alle Indexe der Sammlung.
// (Deine Lösung: createIndex und getIndexes)
db.fehlerberichte.createIndex({ ticket_id: 1 });

db.fehlerberichte.getIndexes();

