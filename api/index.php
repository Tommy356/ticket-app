<?php
declare(strict_types=1);
require __DIR__ . '/../db.php';
require __DIR__ . '/../aktionen.php';
require __DIR__ . '/hilfen.php';

/**
 * JSON-API der Ticket-App (Tag 7, F-13 und F-14). Alle Anfragen laufen über diese Datei (.htaccess).
 *
 *   POST /api/tickets        legt ein Ticket an                        -> 201 Created + Header Location
 *   GET  /api/tickets/{id}   liefert ein Ticket mit öffentlichen Kommentaren -> 200 oder 404
 *
 * Die API arbeitet mit dem Konto u_api: Es darf nur vier Views lesen und sp_ticket_anlegen ausführen.
 * Statuscodes: 200, 201, 400 (kaputtes JSON), 404, 405 (mit Allow), 415 (kein JSON), 422 (ungültige Eingabe), 500.
 */

/** POST /api/tickets */
function api_ticket_anlegen(): never
{
    $roh = json_eingabe();                      // beantwortet 415 oder 400 selbst
    $pruefung = ticket_pruefen($roh);
    if ($pruefung['fehler'] !== []) {
        json_fehler(422, 'Die Eingabe ist ungültig.', $pruefung['fehler']);
    }
    $ergebnis = ticket_anlegen(api_konto(), $pruefung['werte'], api_person_id());
    if (!$ergebnis['ok']) {
        // Regelverstoß der Procedure: der Aufrufer kann ihn beheben (422). Alles andere ist unser Fehler (500, ohne Details).
        if ($ergebnis['regelverstoss'] ?? false) {
            json_fehler(422, $ergebnis['meldung']);
        }
        json_fehler(500, 'Das Ticket konnte nicht angelegt werden.');
    }
    $nr = $ergebnis['ticket_nr'];
    json_antwort(201, ticket_lesen($nr), ['Location' => rtrim(dirname($_SERVER['SCRIPT_NAME']), '/') . '/tickets/' . $nr]);
}

/** Ticket mit öffentlichen Kommentaren, oder null. Fremde Tickets zeigt die View nicht: auch für sie null (404). */
function ticket_lesen(int $id): ?array
{
    $konto = api_konto();
    $st = $konto->prepare('SELECT * FROM v_kunde_ticket_detail WHERE ticket_nr = ?');
    $st->execute([$id]);
    $ticket = $st->fetch();
    if ($ticket === false) {
        return null;
    }
    $st = $konto->prepare('SELECT kommentar_nr, autor, text, erstellt_am FROM v_kunde_kommentare WHERE ticket_nr = ? ORDER BY kommentar_nr');
    $st->execute([$id]);
    $ticket['ticket_nr'] = (int) $ticket['ticket_nr'];   // PDO liefert je nach PHP-Version Text, JSON soll eine Zahl enthalten
    $ticket['kommentare'] = $st->fetchAll();
    return $ticket;
}

/** GET /api/tickets/{id} */
function api_ticket_lesen(int $id): never
{
    $ticket = ticket_lesen($id);
    if ($ticket === null) {
        json_fehler(404, "Das Ticket $id gibt es nicht.");
    }
    json_antwort(200, $ticket);
}

// Router: Methode und Pfad bestimmen und die passende Funktion aufrufen. Alles Unerwartete wird ein JSON-Fehler.
try {
    $methode = $_SERVER['REQUEST_METHOD'] ?? 'GET';
    $teile   = api_pfad();                     // zum Beispiel ['tickets', '5']

    if ($teile === [] || $teile[0] !== 'tickets') {
        json_fehler(404, 'Diesen Pfad gibt es nicht. Probiere /tickets oder /tickets/{id}.');
    }

    if (count($teile) === 1) {
        if ($methode === 'POST') {
            api_ticket_anlegen();
        }
        json_fehler(405, 'Für /tickets ist POST erlaubt.', [], ['Allow' => 'POST']);
    }

    // /tickets/{id}: die Nummer muss eine ganze Zahl größer 0 sein
    if (count($teile) !== 2 || !ctype_digit($teile[1]) || (int) $teile[1] < 1) {
        json_fehler(404, 'Diesen Pfad gibt es nicht.');
    }
    if ($methode === 'GET') {
        api_ticket_lesen((int) $teile[1]);
    }
    json_fehler(405, 'Für /tickets/{id} ist GET erlaubt.', [], ['Allow' => 'GET']);
} catch (Throwable $e) {
    // Einzelheiten ins Protokoll des Servers, nicht in die Antwort.
    error_log('API-Fehler: ' . $e->getMessage());
    json_fehler(500, 'Interner Fehler. Bitte später erneut versuchen.');
}
