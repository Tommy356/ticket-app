<?php
declare(strict_types=1);
require __DIR__ . '/db.php';
require __DIR__ . '/aktionen.php';

/**
 * Ticketliste je Rolle. Aufruf: http://localhost/TicketSystem/liste.php (Benutzer oben auswählen).
 * Die Liste liest die View der Rolle über das Datenbankkonto des Benutzers. Aktionen laufen als CALL auf die Procedures.
 * Was die Rolle darf, regelt die Datenbank.
 */

// Welche View gehört zu welcher Rolle? Fest im Programm, nie aus der Adresszeile.
$viewJeRolle = [
    'Kunde'       => 'v_kunde_tickets',
    'Support'     => 'v_support_tickets',
    'Entwicklung' => 'v_entwicklung_tickets',
    'Admin'       => 'v_support_tickets',
];

// Filter nach Status (Allowlist)
$statusListe = ['Neu', 'In Prüfung', 'Bestätigt', 'In Arbeit', 'Gefixt', 'Verifiziert', 'Geschlossen', 'Abgelehnt'];
$statusFilter = in_array($_GET['status'] ?? '', $statusListe, true) ? $_GET['status'] : '';

$fehler   = null;
$alle     = [];
$benutzer = null;
$zeilen   = [];
$gesamt   = 0;
$ergebnis = null;   // Ergebnis einer Aktion: ['ok' => bool, 'meldung' => string]

// Tag 7: neu.php leitet hierher weiter (?neu=241). Eingabe von außen: als Zahl lesen.
$neuesTicket = (int) ($_GET['neu'] ?? 0);

try {
    $alle = db()->query('SELECT id, name, rolle, db_konto FROM benutzer ORDER BY id')->fetchAll();

    $gewaehlt = (int) ($_GET['benutzer'] ?? 0);
    foreach ($alle as $b) {
        if ((int) $b['id'] === $gewaehlt) {
            $benutzer = $b;
        }
    }

    if ($benutzer !== null) {
        $view  = $viewJeRolle[$benutzer['rolle']];
        $konto = db_konto($benutzer['db_konto']);   // Tag 6: auch die Aktionen laufen mit dem Konto der Rolle

        // POST (Klick auf eine Schaltfläche): Aktion ausführen, bevor die Liste gelesen wird.
        if ($_SERVER['REQUEST_METHOD'] === 'POST') {
            $ticketNr = (int) ($_POST['ticket'] ?? 0);
            if (isset($_POST['neuer_status'])) {
                $ergebnis = ticket_status_wechseln(
                    $konto, $ticketNr, (string) $_POST['neuer_status'], (int) $benutzer['id'], (string) ($_POST['kommentar'] ?? '')
                );
            } else {
                $ergebnis = ticket_uebernehmen($konto, $ticketNr, (int) $benutzer['id']);
            }
        }

        $gesamt = (int) $konto->query("SELECT COUNT(*) FROM $view")->fetchColumn();
        $st = $konto->prepare("SELECT * FROM $view" . ($statusFilter !== '' ? ' WHERE status = ?' : '') . ' ORDER BY ticket_nr DESC LIMIT 50');
        $st->execute($statusFilter !== '' ? [$statusFilter] : []);
        $zeilen = $st->fetchAll();
    }
} catch (Throwable $e) {
    $fehler = $e->getMessage();
}

// Link zu neu.php für Kunden und Support (die Datenbank prüft es trotzdem)
$darfAnlegen = $benutzer !== null && in_array($benutzer['rolle'], ['Kunde', 'Support'], true);
// Nur Support und Entwicklung haben Aktionen (Kunde und Administrator nicht).
$hatAktionen = $benutzer !== null && in_array($benutzer['rolle'], ['Support', 'Entwicklung'], true);
// Adresse der Seite für die Formulare (bewahrt Benutzer und Statusfilter):
$basis = $benutzer === null ? 'liste.php' : 'liste.php?benutzer=' . (int) $benutzer['id'] . ($statusFilter !== '' ? '&status=' . rawurlencode($statusFilter) : '');
?>
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="utf-8">
    <title>Ticket-App – Ticketliste</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 2rem; color: #222; }
        h1 { font-size: 1.4rem; }
        table { border-collapse: collapse; margin-top: 1rem; }
        th, td { border: 1px solid #ccc; padding: .3rem .6rem; text-align: left; font-size: .9rem; }
        th { background: #f2f2f2; }
        .fehler { background: #fdecea; border: 1px solid #f5b5ae; padding: .6rem .8rem; margin-top: 1rem; }
        .hinweis { color: #555; }
        .meldung { padding: .6rem .8rem; margin-top: 1rem; border: 1px solid; }
        .meldung.ok { background: #e8f5e9; border-color: #a5d6a7; }
        .meldung.nein { background: #fdecea; border-color: #f5b5ae; }
        form.aktion { margin: 0 0 .2rem 0; white-space: nowrap; }
    </style>
</head>
<body>
<h1>Ticket-App – Ticketliste</h1>

<form method="get">
    <label for="benutzer">Benutzer:</label>
    <select name="benutzer" id="benutzer" onchange="this.form.submit()">
        <option value="0">– bitte wählen –</option>
        <?php foreach ($alle as $b): ?>
            <option value="<?= (int) $b['id'] ?>"<?= $benutzer !== null && (int) $b['id'] === (int) $benutzer['id'] ? ' selected' : '' ?>>
                <?= h($b['name']) ?> (<?= h($b['rolle']) ?>)
            </option>
        <?php endforeach; ?>
    </select>
    <label for="status">Status:</label>
    <select name="status" id="status" onchange="this.form.submit()">
        <option value="">– alle –</option>
        <?php foreach ($statusListe as $sl): ?>
            <option value="<?= h($sl) ?>"<?= $sl === $statusFilter ? ' selected' : '' ?>><?= h($sl) ?></option>
        <?php endforeach; ?>
    </select>
    <noscript><button type="submit">Anzeigen</button></noscript>
</form>

<?php if ($fehler !== null): ?>
    <p class="fehler"><?= h($fehler) ?></p>
<?php elseif ($benutzer === null): ?>
    <p class="hinweis">Wähle oben einen Benutzer.</p>
<?php else: ?>
    <p class="hinweis">
        Angemeldet als <strong><?= h($benutzer['name']) ?></strong>, Rolle <?= h($benutzer['rolle']) ?>,
        Datenbankkonto <code><?= h($benutzer['db_konto']) ?></code>, Ansicht <code><?= h($viewJeRolle[$benutzer['rolle']] ?? '(noch nicht eingetragen)') ?></code>.
        Diese Ansicht enthält <strong><?= $gesamt ?></strong> Tickets, angezeigt werden höchstens die neuesten 50.
    </p>
    <?php if ($darfAnlegen): ?>
        <p><a href="neu.php?benutzer=<?= (int) $benutzer['id'] ?>">+ Neues Ticket anlegen</a></p>
    <?php endif; ?>
    <?php if ($neuesTicket > 0): ?>
        <p class="meldung ok">Ticket <?= $neuesTicket ?> wurde angelegt.</p>
    <?php endif; ?>
    <?php if ($ergebnis !== null): ?>
        <p class="meldung <?= $ergebnis['ok'] ? 'ok' : 'nein' ?>"><?= h($ergebnis['meldung']) ?></p>
    <?php endif; ?>
    <?php if (count($zeilen) === 0): ?>
        <p>Keine Tickets.</p>
    <?php else: ?>
        <table>
            <tr>
                <?php foreach (array_keys($zeilen[0]) as $spalte): ?>
                    <th><?= h($spalte) ?></th>
                <?php endforeach; ?>
                <?php if ($hatAktionen): ?><th>Aktion</th><?php endif; ?>
                <th>Verlauf</th>
            </tr>
            <?php foreach ($zeilen as $zeile): ?>
                <tr>
                    <?php foreach ($zeile as $wert): ?>
                        <td><?= h($wert === null ? '' : (string) $wert) ?></td>
                    <?php endforeach; ?>
                    <?php if ($hatAktionen): ?>
                        <td>
                            <?php // "Übernehmen": nur Status "Bestätigt" ohne Bearbeiter, nur Entwicklung ?>
                            <?php if ($benutzer['rolle'] === 'Entwicklung' && $zeile['status'] === 'Bestätigt' && $zeile['bearbeiter'] === null): ?>
                                <form class="aktion" method="post" action="<?= h($basis) ?>">
                                    <input type="hidden" name="ticket" value="<?= (int) $zeile['ticket_nr'] ?>">
                                    <button type="submit">Übernehmen</button>
                                </form>
                            <?php endif; ?>
                            <?php // je erlaubtem Wechsel ein kleines Formular (erlaubte_wechsel()) ?>
                            <?php foreach (erlaubte_wechsel($konto, $zeile['status'], $benutzer['rolle']) as $w): ?>
                                <form class="aktion" method="post" action="<?= h($basis) ?>">
                                    <input type="hidden" name="ticket" value="<?= (int) $zeile['ticket_nr'] ?>">
                                    <input type="hidden" name="neuer_status" value="<?= h($w['nach_status']) ?>">
                                    <input type="text" name="kommentar" size="18" placeholder="Kommentar<?= (int) $w['kommentar_pflicht'] === 1 ? ' (Pflicht)' : '' ?>">
                                    <button type="submit">→ <?= h($w['nach_status']) ?></button>
                                </form>
                            <?php endforeach; ?>
                        </td>
                    <?php endif; ?>
                    <td>
                        <?php // Link zur Verlaufsseite ?>
                        <a href="verlauf.php?ticket=<?= (int) $zeile['ticket_nr'] ?>&amp;benutzer=<?= (int) $benutzer['id'] ?>">Verlauf</a>
                    </td>
                </tr>
            <?php endforeach; ?>
        </table>
    <?php endif; ?>
<?php endif; ?>
</body>
</html>
