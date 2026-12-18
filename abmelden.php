<?php
declare(strict_types=1);
require __DIR__ . '/app/bootstrap.php';

/**
 * Abmelden. Nur per POST mit CSRF-Wert, damit eine fremde Seite Dich nicht per Bild-Link abmelden kann.
 */
if ($_SERVER['REQUEST_METHOD'] !== 'POST' || !csrf_ok()) {
    weiterleiten('start.php');
}

$_SESSION = [];
if (ini_get('session.use_cookies')) {
    $p = session_get_cookie_params();
    setcookie(session_name(), '', time() - 3600, $p['path'], $p['domain'], (bool) $p['secure'], (bool) $p['httponly']);
}
session_regenerate_id(true);
merke('ok', 'Du bist abgemeldet.');
weiterleiten('anmelden.php');
