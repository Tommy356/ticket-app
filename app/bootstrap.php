<?php
declare(strict_types=1);

/**
 * Gemeinsamer Start aller Seiten der Web-Anwendung (Tag 10).
 *
 * Aufgaben:
 *  - Sitzung starten (Cookie nur für HTTP, nicht für fremde Seiten)
 *  - Hilfsfunktionen: Anmeldung prüfen, CSRF-Schutz, Meldungen, Formatierung
 *  - Zuordnung Rolle -> View (welche Daten darf die Rolle sehen?)
 *
 * Die Datenbank entscheidet, was jede Rolle sieht und tut (Views, Procedures, Rechte).
 * Diese Datei ist PHP-7.4-kompatibel gehalten, weil auf den Kursrechnern unterschiedliche XAMPP-Versionen laufen.
 */

require_once __DIR__ . '/../db.php';
require_once __DIR__ . '/../aktionen.php';

/** Demo-Kennwort aller Kursbenutzer (siehe sql/tag10_anwendung.sql). Nur für den lokalen Kurs. */
const DEMO_PASSWORT = 'Kurs2026!';
/** Nach so vielen Minuten ohne Aktion wird die Sitzung beendet. */
const SITZUNG_MINUTEN = 30;
/** Die Status in der Reihenfolge des Workflows. */
const STATUS_LISTE = ['Neu', 'In Prüfung', 'Bestätigt', 'In Arbeit', 'Gefixt', 'Verifiziert', 'Geschlossen', 'Abgelehnt'];

// Welche View liefert der Rolle die Ticketliste, welche Views die Detailseite? Fest im Programm, nie aus der Adresszeile.
const VIEW_LISTE = [
    'Kunde'       => 'v_kunde_tickets',
    'Support'     => 'v_support_tickets',
    'Entwicklung' => 'v_entwicklung_tickets',
    'Admin'       => 'v_support_tickets',
];
const VIEW_DETAIL = [
    'Kunde'       => 'v_kunde_ticket_detail',
    'Support'     => 'v_ticket_detail',
    'Entwicklung' => 'v_ticket_detail',
    'Admin'       => 'v_ticket_detail',
];
const VIEW_KOMMENTARE = [
    'Kunde'       => 'v_kunde_kommentare',
    'Support'     => 'v_ticket_kommentare',
    'Entwicklung' => 'v_ticket_kommentare',
    'Admin'       => 'v_ticket_kommentare',
];

// ---------------------------------------------------------------------------------------------------------------------
// Sitzung
// ---------------------------------------------------------------------------------------------------------------------

if (session_status() !== PHP_SESSION_ACTIVE) {
    session_name('TICKETAPP');
    session_set_cookie_params([
        'lifetime' => 0,          // endet mit dem Schließen des Browsers
        'path'     => '/',
        'httponly' => true,       // JavaScript kommt nicht an das Cookie
        'samesite' => 'Lax',      // andere Seiten können keine Formulare in Deinem Namen abschicken
    ]);
    session_start();
}

/** Verbindung für die Anmeldung: das Konto u_login darf nur Anmeldedaten und Projektnamen lesen. */
function db_login(): PDO
{
    static $pdo = null;
    if ($pdo === null) {
        $pdo = db_konto('u_login');
    }
    return $pdo;
}

/** Leitet auf eine andere Seite um und beendet das Skript. */
function weiterleiten(string $ziel): void
{
    header('Location: ' . $ziel);
    exit;
}

/**
 * Die angemeldete Person oder null. Prüft bei jedem Aufruf in der Datenbank, ob es sie noch gibt,
 * und beendet die Sitzung nach SITZUNG_MINUTEN ohne Aktivität.
 *
 * @return array{id: int, name: string, rolle: string, db_konto: string, benutzername: string}|null
 */
function angemeldeter_benutzer(): ?array
{
    static $cache = false;
    if ($cache !== false) {
        return $cache;
    }
    $cache = null;
    if (!isset($_SESSION['benutzer_id'])) {
        return null;
    }
    if (time() - (int) ($_SESSION['zuletzt'] ?? 0) > SITZUNG_MINUTEN * 60) {
        $_SESSION = [];
        merke('nein', 'Du warst zu lange inaktiv und wurdest abgemeldet. Bitte melde Dich neu an.');
        return null;
    }
    try {
        $st = db_login()->prepare(
            'SELECT b.id, b.name, b.rolle, b.db_konto, l.benutzername
               FROM benutzer b JOIN benutzer_login l ON l.benutzer_id = b.id
              WHERE b.id = ?'
        );
        $st->execute([(int) $_SESSION['benutzer_id']]);
        $zeile = $st->fetch();
    } catch (PDOException $e) {
        return null;
    }
    if (!$zeile || $zeile['db_konto'] === null) {
        $_SESSION = [];
        return null;
    }
    $_SESSION['zuletzt'] = time();
    $cache = [
        'id'           => (int) $zeile['id'],
        'name'         => (string) $zeile['name'],
        'rolle'        => (string) $zeile['rolle'],
        'db_konto'     => (string) $zeile['db_konto'],
        'benutzername' => (string) $zeile['benutzername'],
    ];
    return $cache;
}

/** Seite nur für angemeldete Personen. Sonst Umleitung zur Anmeldung. */
function login_erforderlich(): array
{
    $b = angemeldeter_benutzer();
    if ($b === null) {
        weiterleiten('anmelden.php');
    }
    return $b;
}

/** Datenbankverbindung mit dem Konto der angemeldeten Person (Rechte und Sichten regelt die Datenbank). */
function konto_verbindung(array $benutzer): PDO
{
    static $pool = [];
    if (!isset($pool[$benutzer['db_konto']])) {
        $pool[$benutzer['db_konto']] = db_konto($benutzer['db_konto']);
    }
    return $pool[$benutzer['db_konto']];
}

// ---------------------------------------------------------------------------------------------------------------------
// CSRF-Schutz und Meldungen
// ---------------------------------------------------------------------------------------------------------------------

/** Geheimer Wert der Sitzung. Jedes Formular, das etwas ändert, schickt ihn mit (CSRF-Schutz). */
function csrf_token(): string
{
    if (empty($_SESSION['csrf'])) {
        $_SESSION['csrf'] = bin2hex(random_bytes(32));
    }
    return (string) $_SESSION['csrf'];
}

/** Verstecktes Formularfeld mit dem CSRF-Wert. */
function csrf_feld(): string
{
    return '<input type="hidden" name="csrf" value="' . h(csrf_token()) . '">';
}

/** Stimmt der mitgeschickte Wert? hash_equals vergleicht in gleichbleibender Zeit. */
function csrf_ok(): bool
{
    $gesendet = $_POST['csrf'] ?? '';
    return is_string($gesendet) && hash_equals(csrf_token(), $gesendet);
}

/** Merkt eine Meldung für den nächsten Seitenaufruf (Post-Redirect-Get). $art: 'ok', 'nein' oder 'info'. */
function merke(string $art, string $text): void
{
    $_SESSION['meldungen'][] = ['art' => $art, 'text' => $text];
}

/** Holt alle gemerkten Meldungen und löscht sie. */
function meldungen_holen(): array
{
    $m = $_SESSION['meldungen'] ?? [];
    unset($_SESSION['meldungen']);
    return $m;
}

// ---------------------------------------------------------------------------------------------------------------------
// Formatierung
// ---------------------------------------------------------------------------------------------------------------------

/** 2026-12-17 14:05:00 -> 17.12.2026 14:05 */
function datum(?string $zeit): string
{
    if ($zeit === null || $zeit === '') {
        return '–';
    }
    $t = strtotime($zeit);
    return $t === false ? $zeit : date('d.m.Y H:i', $t);
}

/** Kurzform für Tabellen: 17.12.2026 */
function nur_datum(?string $zeit): string
{
    if ($zeit === null || $zeit === '') {
        return '–';
    }
    $t = strtotime($zeit);
    return $t === false ? $zeit : date('d.m.Y', $t);
}

/** CSS-Klasse für einen Status ("In Prüfung" -> "in-pruefung"). */
function status_klasse(string $status): string
{
    $karte = [
        'Neu' => 'neu', 'In Prüfung' => 'pruefung', 'Bestätigt' => 'bestaetigt', 'In Arbeit' => 'arbeit',
        'Gefixt' => 'gefixt', 'Verifiziert' => 'verifiziert', 'Geschlossen' => 'geschlossen', 'Abgelehnt' => 'abgelehnt',
    ];
    return $karte[$status] ?? 'neu';
}

/** Farbiges Etikett für den Status (HTML, bereits maskiert). */
function status_badge(string $status): string
{
    return '<span class="badge st-' . status_klasse($status) . '">' . h($status) . '</span>';
}

/** Farbiges Etikett für den Schweregrad (HTML, bereits maskiert). */
function schwere_badge(string $grad): string
{
    $erlaubt = ['niedrig', 'mittel', 'hoch', 'kritisch'];
    $klasse = in_array($grad, $erlaubt, true) ? $grad : 'mittel';
    return '<span class="badge sg-' . $klasse . '">' . h($grad) . '</span>';
}

/** Etikett für den Typ (Fehler oder Wunsch). */
function typ_badge(string $typ): string
{
    return '<span class="badge typ-' . ($typ === 'Wunsch' ? 'wunsch' : 'fehler') . '">' . h($typ) . '</span>';
}

/** Vorname: erstes Wort des Namens. */
function vorname(string $name): string
{
    $teile = explode(' ', trim($name));
    return $teile[0];
}

/** Zeigt der Text einer Fehlermeldung auf eine noch nicht eingerichtete Datenbank (Tabelle oder Konto fehlt)? */
function setup_fehlt(Throwable $e): bool
{
    if (!($e instanceof PDOException)) {
        return false;
    }
    $code = (string) ($e->errorInfo[1] ?? '');
    // 1045 Zugriff verweigert (Konto fehlt), 1049 unbekannte Datenbank, 1146 Tabelle fehlt, 1142/1143 Recht fehlt, 1356 View ungültig
    return in_array($code, ['1045', '1049', '1146', '1142', '1143', '1356'], true);
}

/**
 * Kommentar zu einem Ticket anlegen. Alle Regeln stehen in sp_kommentar_anlegen (sql/tag10_anwendung.sql).
 *
 * @return array{ok: bool, meldung: string}
 */
function kommentar_anlegen(PDO $pdo, int $ticketNr, int $benutzerId, string $text, bool $intern): array
{
    try {
        $st = $pdo->prepare('CALL sp_kommentar_anlegen(?, ?, ?, ?)');
        $st->execute([$ticketNr, $benutzerId, $text, $intern ? 1 : 0]);
        $st->closeCursor();
        return ['ok' => true, 'meldung' => 'Kommentar gespeichert.'];
    } catch (PDOException $e) {
        return ['ok' => false, 'meldung' => fehlertext($e)];
    }
}
