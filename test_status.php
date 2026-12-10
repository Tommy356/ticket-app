<?php
declare(strict_types=1);
require __DIR__ . '/db.php';
require __DIR__ . '/aktionen.php';

/**
 * Testseite für den atomaren Statuswechsel (Tag 4, Zusatzaufgabe).
 * Aufruf: http://localhost/TicketSystem/test_status.php
 *
 * Die Seite ruft ticket_status_wechseln() auf und zeigt danach den Status und die Zahl der
 * Kommentare des Tickets. Mit dem Häkchen "Fehler erzwingen" wird eine Benutzer-Id benutzt, die
 * es nicht gibt (999). Dann scheitert der Kommentar, und der Status muss unverändert bleiben.
 * Diese Seite ist nur ein Hilfsmittel für den Kurs und gehört nicht zur fertigen Anwendung.
 */

$ergebnis = null;
$ticket   = (int) ($_POST['ticket'] ?? 9);
$status   = (string) ($_POST['status'] ?? 'Gefixt');
$fehler   = isset($_POST['fehler']);

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $benutzerId = $fehler ? 999 : 6;   // 6 = Paul Schmitt (Entwicklung)
    $ergebnis = ticket_status_wechseln(db(), $ticket, $status, $benutzerId, 'Statuswechsel über die Testseite.');
}

$zeile = db()->prepare('SELECT status, (SELECT COUNT(*) FROM kommentar WHERE ticket_id = ticket.id) AS kommentare FROM ticket WHERE id = ?');
$zeile->execute([$ticket]);
$aktuell = $zeile->fetch();
?>
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="utf-8">
    <title>Ticket-App – Test Statuswechsel</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 2rem; color: #222; }
        h1 { font-size: 1.4rem; }
        label { display: block; margin: .4rem 0; }
        .meldung { padding: .6rem .8rem; margin-top: 1rem; border: 1px solid; }
        .meldung.ok { background: #e8f5e9; border-color: #a5d6a7; }
        .meldung.nein { background: #fdecea; border-color: #f5b5ae; }
    </style>
</head>
<body>
<h1>Test: Statuswechsel mit Kommentar</h1>
<form method="post">
    <label>Ticketnummer <input type="number" name="ticket" value="<?= $ticket ?>"></label>
    <label>Neuer Status <input type="text" name="status" value="<?= h($status) ?>"></label>
    <label><input type="checkbox" name="fehler"<?= $fehler ? ' checked' : '' ?>> Fehler erzwingen (Benutzer 999 gibt es nicht)</label>
    <button type="submit">Status wechseln</button>
</form>
<?php if ($ergebnis !== null): ?>
    <p class="meldung <?= $ergebnis['ok'] ? 'ok' : 'nein' ?>"><?= h($ergebnis['meldung']) ?></p>
<?php endif; ?>
<?php if ($aktuell !== false): ?>
    <p>Ticket <?= $ticket ?>: Status <strong><?= h($aktuell['status']) ?></strong>, <?= (int) $aktuell['kommentare'] ?> Kommentare.</p>
<?php else: ?>
    <p>Das Ticket <?= $ticket ?> gibt es nicht.</p>
<?php endif; ?>
</body>
</html>
