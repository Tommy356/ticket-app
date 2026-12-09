<?php
declare(strict_types=1);

/**
 * Hilfsfunktionen für die Ticket-App.
 * Diese Datei bekommst du fertig. Sie wird in allen Kurstagen weiterverwendet.
 */

/** Liest die Zugangsdaten aus config.php. */
function config(): array
{
    static $cfg = null;
    if ($cfg === null) {
        $datei = __DIR__ . '/config.php';
        if (!is_file($datei)) {
            throw new RuntimeException('Die Datei config.php fehlt. Kopiere config.example.php nach config.php.');
        }
        $cfg = require $datei;
    }
    return $cfg;
}

/** Öffnet die Verbindung zur Datenbank (einmal pro Seitenaufruf). */
function db(): PDO
{
    static $pdo = null;
    if ($pdo === null) {
        $c = config();
        $dsn = sprintf('mysql:host=%s;port=%d;dbname=%s;charset=%s', $c['host'], $c['port'], $c['dbname'], $c['charset']);
        $pdo = new PDO($dsn, $c['user'], $c['pass'], [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES   => false,
        ]);
    }
    return $pdo;
}

/**
 * Öffnet eine Verbindung mit einem bestimmten Datenbankkonto (ab Tag 3).
 * Jede Rolle der Ticket-App hat ihr eigenes Konto mit eigenen Rechten (siehe sql/rechte.sql).
 * Das Kennwort der Kurskonten steht in config.php unter 'konto_passwort' (Standard: kurs_pw).
 */
function db_konto(string $konto): PDO
{
    $c = config();
    $dsn = sprintf('mysql:host=%s;port=%d;dbname=%s;charset=%s', $c['host'], $c['port'], $c['dbname'], $c['charset']);
    return new PDO($dsn, $konto, $c['konto_passwort'] ?? 'kurs_pw', [
        PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES   => false,
    ]);
}

/** Macht Text für die Ausgabe im Browser unschädlich (Escaping). */
function h(?string $text): string
{
    return htmlspecialchars($text ?? '', ENT_QUOTES, 'UTF-8');
}
