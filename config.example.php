<?php
// Vorlage für die Datenbank-Zugangsdaten.
// 1. Diese Datei kopieren und die Kopie "config.php" nennen.
// 2. Werte bei Bedarf anpassen. Die Datei config.php kommt nie ins Repository (siehe .gitignore).
//
// Bei einer frischen XAMPP-Installation passt das so:
// Benutzer "root" ohne Passwort, Datenbank auf dem eigenen Rechner.
return [
    'host'    => '127.0.0.1',
    'port'    => 3306,
    'dbname'  => 'ticketsystem',
    'user'    => 'root',
    'pass'    => '',
    'charset' => 'utf8mb4',
];
