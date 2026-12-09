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
    // Ab Tag 3: Kennwort der Datenbankkonten u_kunde_1, u_support usw. (siehe sql/rechte.sql).
    // Das ist ein Testwert nur für den lokalen Kurs. Echte Kennwörter gehören nie in ein Repository.
    'konto_passwort' => 'kurs_pw',
];
