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
        INNER JOIN projekt p ON t.projekt_id = p.id
        LEFT JOIN benutzer b ON t.bearbeiter_id = b.id
        LEFT JOIN kommentar k ON t.id = k.ticket_id AND k.intern = 0
        WHERE t.ersteller_id = :kunde
        GROUP BY t.id, p.name, t.titel, t.typ, t.schweregrad,
                 t.status, t.erstellt_am, b.name
        ORDER BY t.id";

        $stmt = db()->prepare($sql);
$stmt->execute([':kunde' => $kundeId]);

header('Content-Type: text/csv; charset=UTF-8');
header('Content-Disposition: attachment; filename="kundenreport_' . $kundeId . '.csv"');

$out = fopen('php://output', 'w');
fwrite($out, "\xEF\xBB\xBF");
$kopf = false;

while ($zeile = $stmt->fetch()) {
    if (!$kopf) {
        fputcsv($out, array_keys($zeile), ';', '"', '\\');
        $kopf = true;
    }
    fputcsv($out, array_map(fn($w) => $w ?? '', $zeile), ';', '"', '\\');
}
fclose($out);