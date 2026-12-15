<?php
declare(strict_types=1);

/** Hilfsfunktionen für die JSON-API (Tag 7): Antworten senden, Pfad und JSON-Body lesen, Konto der API. */

/** Sendet eine JSON-Antwort mit Statuscode und beendet das Skript. */
function json_antwort(int $status, mixed $daten, array $kopfzeilen = []): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    foreach ($kopfzeilen as $name => $wert) {
        header("$name: $wert");
    }
    echo json_encode($daten, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PRETTY_PRINT | JSON_THROW_ON_ERROR);
    exit;
}

/** Sendet eine Fehlerantwort im immer gleichen Aufbau: {"fehler": "...", "details": [...]}. */
function json_fehler(int $status, string $meldung, array $details = [], array $kopfzeilen = []): never
{
    $antwort = ['fehler' => $meldung];
    if ($details !== []) {
        $antwort['details'] = $details;
    }
    json_antwort($status, $antwort, $kopfzeilen);
}

/** Pfad hinter dem api-Ordner in Teilen: /api/tickets/5 und /api/index.php/tickets/5 ergeben ['tickets', '5']. */
function api_pfad(): array
{
    $pfad = (string) parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH);
    $basis = rtrim(str_replace('\\', '/', dirname($_SERVER['SCRIPT_NAME'] ?? '')), '/');   // z. B. /TicketSystem/api
    if ($basis !== '' && str_starts_with($pfad, $basis)) {
        $pfad = substr($pfad, strlen($basis));
    }
    if (str_starts_with($pfad, '/index.php')) {
        $pfad = substr($pfad, strlen('/index.php'));
    }
    $teile = array_values(array_filter(explode('/', $pfad), static fn(string $t): bool => $t !== ''));
    return array_map('rawurldecode', $teile);
}

/** Liest den Body als JSON-Objekt. Fehler beantwortet die Funktion selbst: 415 (kein JSON gesendet), 400 (kaputtes JSON). */
function json_eingabe(): array
{
    $typ = strtolower((string) ($_SERVER['CONTENT_TYPE'] ?? ''));
    if (!str_starts_with($typ, 'application/json')) {
        json_fehler(415, 'Bitte JSON senden und den Header "Content-Type: application/json" setzen.');
    }
    $text = file_get_contents('php://input');
    try {
        $daten = json_decode((string) $text, true, 8, JSON_THROW_ON_ERROR);
    } catch (JsonException $e) {
        json_fehler(400, 'Der Body ist kein gültiges JSON: ' . $e->getMessage());
    }
    if (!is_array($daten) || ($daten !== [] && array_is_list($daten))) {
        json_fehler(400, 'Der Body muss ein JSON-Objekt sein, zum Beispiel {"titel": "..."}.');
    }
    return $daten;
}

/** Datenbankkonto der API: u_api (sql/rechte.sql). */
function api_konto(): PDO
{
    return db_konto('u_api');
}

/** benutzer.id des Testsystems: ihm gehören alle über die API angelegten Tickets. */
function api_person_id(): int
{
    $st = db()->prepare('SELECT id FROM benutzer WHERE db_konto = ?');
    $st->execute(['u_api']);
    $id = $st->fetchColumn();
    if ($id === false) {
        throw new RuntimeException('Es gibt keinen Benutzer mit dem Konto u_api (AUFGABE 1a in sql/reset.sql).');
    }
    return (int) $id;
}
