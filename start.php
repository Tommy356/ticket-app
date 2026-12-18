<?php
declare(strict_types=1);
require __DIR__ . '/app/bootstrap.php';
require __DIR__ . '/app/layout.php';

/**
 * Startseite (Dashboard). Zeigt je Rolle Kennzahlen, was als Nächstes ansteht und die neuesten Tickets.
 * Alle Zahlen kommen aus der View der Rolle, gelesen mit dem Datenbankkonto der Rolle:
 * Wer weniger sehen darf, bekommt auch kleinere Zahlen, ohne dass diese Seite etwas filtert.
 */

$benutzer = login_erforderlich();
$rolle    = $benutzer['rolle'];
$view     = VIEW_LISTE[$rolle];
$fehler   = null;
$anzahl   = [];     // Status => Anzahl
$frei     = 0;      // Entwicklung: bestätigt und noch ohne Bearbeiter
$meine    = 0;      // Entwicklung: von mir in Arbeit
$neueste  = [];

try {
    $pdo = konto_verbindung($benutzer);
    // Eine Abfrage für alle Kennzahlen: Anzahl je Status und Bearbeiter. Den Rest rechnet PHP.
    $zeilen = $pdo->query("SELECT status, bearbeiter, COUNT(*) AS n FROM $view GROUP BY status, bearbeiter")->fetchAll();
    foreach ($zeilen as $z) {
        $anzahl[$z['status']] = ($anzahl[$z['status']] ?? 0) + (int) $z['n'];
        if ($z['status'] === 'Bestätigt' && $z['bearbeiter'] === null) {
            $frei += (int) $z['n'];
        }
        if ($z['status'] === 'In Arbeit' && $z['bearbeiter'] === $benutzer['name']) {
            $meine += (int) $z['n'];
        }
    }
    $neueste = $pdo->query("SELECT ticket_nr, titel, projekt, schweregrad, status FROM $view ORDER BY ticket_nr DESC LIMIT 6")->fetchAll();
} catch (Throwable $e) {
    $fehler = setup_fehlt($e)
        ? 'Die Datenbank ist noch nicht ganz eingerichtet (Konten, Views oder Rechte fehlen). Führe sql/alles.sql und danach sql/tag10_anwendung.sql aus.'
        : 'Die Daten konnten nicht gelesen werden: ' . $e->getMessage();
}

$gesamt = array_sum($anzahl);
$offen  = $gesamt - ($anzahl['Geschlossen'] ?? 0) - ($anzahl['Abgelehnt'] ?? 0);

// Kennzahlen-Kacheln je Rolle: [Beschriftung, Zahl, Link, Stil]
$kacheln = [];
if ($rolle === 'Kunde') {
    $kacheln = [
        ['Meine Tickets',  $gesamt, 'tickets.php', ''],
        ['Noch offen',     $offen, 'tickets.php', 'warn'],
        ['Erledigt',       ($anzahl['Geschlossen'] ?? 0) + ($anzahl['Verifiziert'] ?? 0), 'tickets.php?status=Geschlossen', 'gut'],
    ];
} elseif ($rolle === 'Support') {
    $kacheln = [
        ['Zu prüfen (Neu)',        $anzahl['Neu'] ?? 0, 'tickets.php?status=Neu', 'warn'],
        ['In Prüfung',             $anzahl['In Prüfung'] ?? 0, 'tickets.php?status=' . rawurlencode('In Prüfung'), ''],
        ['Zu verifizieren (Gefixt)', $anzahl['Gefixt'] ?? 0, 'tickets.php?status=Gefixt', 'warn'],
        ['Alle Tickets',           $gesamt, 'tickets.php', ''],
    ];
} elseif ($rolle === 'Entwicklung') {
    $kacheln = [
        ['Frei zur Übernahme', $frei, 'tickets.php?status=' . rawurlencode('Bestätigt'), 'warn'],
        ['Von mir in Arbeit',  $meine, 'tickets.php?meine=1', 'gut'],
        ['In Arbeit gesamt',   $anzahl['In Arbeit'] ?? 0, 'tickets.php?status=' . rawurlencode('In Arbeit'), ''],
    ];
} else {
    $kacheln = [
        ['Alle Tickets',  $gesamt, 'tickets.php', ''],
        ['Noch offen',    $offen, 'tickets.php', 'warn'],
        ['Geschlossen',   $anzahl['Geschlossen'] ?? 0, 'tickets.php?status=Geschlossen', 'gut'],
        ['Abgelehnt',     $anzahl['Abgelehnt'] ?? 0, 'tickets.php?status=Abgelehnt', ''],
    ];
}

$stunde = (int) date('G');
$gruss  = $stunde < 11 ? 'Guten Morgen' : ($stunde < 18 ? 'Guten Tag' : 'Guten Abend');
$maximum = max(1, $anzahl === [] ? 1 : max($anzahl));

seite_kopf('Start', $benutzer, 'start');
?>
<div class="seitenkopf">
    <div>
        <h1><?= h($gruss) ?>, <?= h(vorname($benutzer['name'])) ?>.</h1>
        <p class="untertitel">Du bist als <strong><?= h($rolle) ?></strong> angemeldet.
            <?php if ($rolle === 'Kunde'): ?>Du siehst Deine eigenen Tickets.
            <?php elseif ($rolle === 'Support'): ?>Du siehst alle Tickets und führst sie durch den Workflow.
            <?php elseif ($rolle === 'Entwicklung'): ?>Du siehst bestätigte Tickets und die, die in Arbeit sind.
            <?php else: ?>Du siehst alle Tickets und verwaltest die Benutzer.<?php endif; ?>
        </p>
    </div>
    <?php if ($rolle === 'Kunde' || $rolle === 'Support'): ?>
        <a class="knopf" href="ticket_neu.php">+ Neues Ticket</a>
    <?php endif; ?>
</div>

<?php if ($fehler !== null): ?>
    <p class="meldung nein"><?= h($fehler) ?></p>
<?php else: ?>

<section class="kacheln" aria-label="Kennzahlen">
    <?php foreach ($kacheln as [$text, $zahl, $link, $stil]): ?>
        <a class="kachel <?= h($stil) ?>" href="<?= h($link) ?>">
            <span class="zahl"><?= (int) $zahl ?></span>
            <span class="text"><?= h($text) ?></span>
        </a>
    <?php endforeach; ?>
</section>

<div class="zwei-spalten">
    <section class="karte">
        <h2>Tickets nach Status</h2>
        <?php if ($gesamt === 0): ?>
            <p class="leer">Es gibt noch keine Tickets.</p>
        <?php else: ?>
            <ul class="balken">
                <?php foreach (STATUS_LISTE as $s): ?>
                    <?php $n = $anzahl[$s] ?? 0; ?>
                    <?php if ($n === 0 && !isset($anzahl[$s])) { continue; } ?>
                    <li>
                        <a href="tickets.php?status=<?= h(rawurlencode($s)) ?>">
                            <span class="balken-name"><?= h($s) ?></span>
                            <span class="balken-spur"><span class="balken-fuell st-<?= h(status_klasse($s)) ?>" style="width: <?= (int) round($n / $maximum * 100) ?>%"></span></span>
                            <span class="balken-zahl"><?= $n ?></span>
                        </a>
                    </li>
                <?php endforeach; ?>
            </ul>
        <?php endif; ?>
    </section>

    <section class="karte">
        <h2>Neueste Tickets</h2>
        <?php if ($neueste === []): ?>
            <p class="leer">Keine Tickets sichtbar.</p>
        <?php else: ?>
            <ul class="ticketliste">
                <?php foreach ($neueste as $t): ?>
                    <li>
                        <a href="ticket.php?id=<?= (int) $t['ticket_nr'] ?>">
                            <span class="nr">#<?= (int) $t['ticket_nr'] ?></span>
                            <span class="titel"><?= h($t['titel']) ?></span>
                            <span class="meta"><?= h($t['projekt']) ?> · <?= schwere_badge((string) $t['schweregrad']) ?> <?= status_badge((string) $t['status']) ?></span>
                        </a>
                    </li>
                <?php endforeach; ?>
            </ul>
            <p><a href="tickets.php">Alle Tickets anzeigen →</a></p>
        <?php endif; ?>
    </section>
</div>

<?php endif; ?>
<?php seite_fuss(); ?>
