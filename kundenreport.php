<?php
declare(strict_types=1);
require __DIR__ . '/db.php';

/**
 * Kundenreport als CSV-Datei (Tag 2).
 * Aufruf im Browser: http://localhost/TicketSystem/kundenreport.php?kunde=1
 * Der Browser lädt eine CSV-Datei herunter, die sich in Excel oder LibreOffice öffnen lässt.
 */
$kundeId = (int) ($_GET['kunde'] ?? 0);
if ($kundeId < 1) {
    http_response_code(400);
    exit('Bitte eine Kunden-Nummer angeben, zum Beispiel ?kunde=1');
}

// AUFGABE (Tag 2, Teil C): Ersetze diese einfache Abfrage durch Deine Join-Abfrage mit
// Projektname, Bearbeiter und der Anzahl öffentlicher Kommentare (siehe Arbeitsauftrag).
// :kunde ist ein Platzhalter. Er wird unten sicher mit der Kunden-Nummer gefüllt.
$sql = "SELECT t.id AS ticket_nr,
               p.name AS projekt,
               t.titel,
               t.typ,
               t.schweregrad,
               t.status,
               DATE_FORMAT(t.erstellt_am, '%d.%m.%Y') AS erstellt_am,
               b.name AS bearbeiter,
               COUNT(k.id) AS oeffentliche_kommentare
        FROM ticket t
        JOIN projekt p        ON p.id = t.projekt_id
        LEFT JOIN benutzer b  ON b.id = t.bearbeiter_id
        LEFT JOIN kommentar k ON k.ticket_id = t.id AND k.intern = 0
        WHERE t.ersteller_id = :kunde
        GROUP BY t.id, p.name, t.titel, t.typ, t.schweregrad, t.status, t.erstellt_am, b.name
        ORDER BY t.id";

$stmt = db()->prepare($sql);
$stmt->execute([':kunde' => $kundeId]);

header('Content-Type: text/csv; charset=UTF-8');
header('Content-Disposition: attachment; filename="kundenreport_' . $kundeId . '.csv"');

$out = fopen('php://output', 'w');
fwrite($out, "\xEF\xBB\xBF");                 // BOM: Excel erkennt damit UTF-8 (Umlaute)
$kopf = false;
while ($zeile = $stmt->fetch()) {
    if (!$kopf) {
        fputcsv($out, array_keys($zeile), ';', '"', '\\');   // Kopfzeile aus den Spaltennamen
        $kopf = true;
    }
    fputcsv($out, array_map(fn($w) => $w ?? '', $zeile), ';', '"', '\\');
}
fclose($out);
