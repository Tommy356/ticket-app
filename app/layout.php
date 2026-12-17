<?php
declare(strict_types=1);

/**
 * Gemeinsames Aussehen aller Seiten: Kopf mit Menü, Meldungen, Fuß.
 * Jede Seite ruft seite_kopf() am Anfang und seite_fuss() am Ende auf.
 */

/**
 * Menüpunkte je Rolle: [Datei, Beschriftung, Schlüssel für "aktive Seite"].
 *
 * @return list<array{0: string, 1: string, 2: string}>
 */
function menue_fuer(string $rolle): array
{
    $punkte = [
        ['start.php',   'Start',   'start'],
        ['tickets.php', 'Tickets', 'tickets'],
    ];
    if ($rolle === 'Kunde' || $rolle === 'Support') {
        $punkte[] = ['ticket_neu.php', 'Neues Ticket', 'neu'];
    }
    if ($rolle === 'Entwicklung') {
        $punkte[] = ['tickets.php?meine=1', 'Meine Tickets', 'meine'];
    }
    if ($rolle === 'Admin') {
        $punkte[] = ['verwaltung.php', 'Verwaltung', 'verwaltung'];
    }
    $punkte[] = ['architektur.php', 'Unter der Haube', 'architektur'];
    return $punkte;
}

/**
 * Beginn der Seite: <head>, Kopfleiste, Menü und gemerkte Meldungen.
 *
 * @param array|null $benutzer die angemeldete Person (null auf der Anmeldeseite)
 * @param string     $aktiv    Schlüssel des Menüpunkts, der hervorgehoben wird
 */
function seite_kopf(string $titel, ?array $benutzer = null, string $aktiv = ''): void
{
    ?>
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title><?= h($titel) ?> – Ticket-App</title>
    <link rel="stylesheet" href="assets/app.css">
</head>
<body class="<?= $benutzer === null ? 'ohne-menue' : 'mit-menue' ?>">
<?php if ($benutzer !== null): ?>
<header class="kopf">
    <div class="kopf-innen">
        <a class="marke" href="start.php" aria-label="Ticket-App, zur Startseite">
            <svg width="28" height="28" viewBox="0 0 28 28" aria-hidden="true">
                <rect x="2" y="6" width="24" height="16" rx="3" fill="#f2a900"/>
                <circle cx="2" cy="14" r="3.2" fill="#0e3b43"/>
                <circle cx="26" cy="14" r="3.2" fill="#0e3b43"/>
                <path d="M9 11h10M9 14h10M9 17h6" stroke="#0e3b43" stroke-width="1.6" stroke-linecap="round"/>
            </svg>
            <span>Ticket-App</span>
        </a>
        <nav class="menue" aria-label="Hauptmenü">
            <?php foreach (menue_fuer($benutzer['rolle']) as [$datei, $text, $schluessel]): ?>
                <a href="<?= h($datei) ?>"<?= $schluessel === $aktiv ? ' class="aktiv" aria-current="page"' : '' ?>><?= h($text) ?></a>
            <?php endforeach; ?>
        </nav>
        <details class="person">
            <summary>
                <span class="avatar" aria-hidden="true"><?= h(mb_strtoupper(mb_substr($benutzer['name'], 0, 1))) ?></span>
                <span class="person-text">
                    <strong><?= h($benutzer['name']) ?></strong>
                    <small><?= h($benutzer['rolle']) ?></small>
                </span>
            </summary>
            <div class="person-menue">
                <p class="klein">Datenbankkonto <code><?= h($benutzer['db_konto']) ?></code></p>
                <a href="profil.php">Mein Profil und Kennwort</a>
                <form method="post" action="abmelden.php">
                    <?= csrf_feld() ?>
                    <button type="submit" class="link-knopf">Abmelden</button>
                </form>
            </div>
        </details>
    </div>
</header>
<?php endif; ?>
<main class="inhalt">
<?php if ($benutzer !== null): ?>
    <?php foreach (meldungen_holen() as $m): ?>
        <p class="meldung <?= h($m['art']) ?>" role="status"><?= h($m['text']) ?></p>
    <?php endforeach; ?>
<?php endif; ?>
<?php
}

/** Ende der Seite. */
function seite_fuss(): void
{
    ?>
</main>
<footer class="fuss">
    <span>Ticket-App · Kursprojekt „Datenbanken und Programmieren“ · alle Daten sind erfunden</span>
</footer>
</body>
</html>
<?php
}

/** Zeigt eine Fehlerseite (zum Beispiel "keine Berechtigung") und beendet das Skript. */
function seite_abbruch(int $httpCode, string $titel, string $text, ?array $benutzer, string $aktiv = ''): void
{
    http_response_code($httpCode);
    seite_kopf($titel, $benutzer, $aktiv);
    ?>
    <section class="karte schmal">
        <h1><?= h($titel) ?></h1>
        <p><?= h($text) ?></p>
        <p><a class="knopf" href="<?= $benutzer === null ? 'anmelden.php' : 'start.php' ?>">Zur Startseite</a></p>
    </section>
    <?php
    seite_fuss();
    exit;
}
