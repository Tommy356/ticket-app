<?php
declare(strict_types=1);
require __DIR__ . '/db.php';
require __DIR__ . '/aktionen.php';

/**
 * Neues Ticket anlegen (Tag 7). Aufruf: http://localhost/TicketSystem/neu.php?benutzer=1
 * Ablauf (Post-Redirect-Get): GET zeigt das Formular. POST prüft mit ticket_pruefen(), legt mit ticket_anlegen() an
 * und leitet zur Liste weiter, damit ein Neuladen (F5) kein zweites Ticket erzeugt.
 * Wer anlegen darf, entscheidet die Datenbank (EXECUTE auf sp_ticket_anlegen), nicht diese Seite.
 */

$personId = (int) ($_GET['benutzer'] ?? 0);
$person   = null;
$projekte = [];
$fehler   = [];       // Texte aus ticket_pruefen()
$meldung  = null;     // Ablehnung durch die Procedure
$eingabe  = ['projekt_id' => '', 'titel' => '', 'beschreibung' => '', 'typ' => 'Fehler', 'schweregrad' => 'mittel'];

try {
    $st = db()->prepare('SELECT id, name, rolle, db_konto FROM benutzer WHERE id = ?');
    $st->execute([$personId]);
    $person   = $st->fetch() ?: null;
    $projekte = db()->query('SELECT id, name FROM projekt ORDER BY name')->fetchAll();
} catch (Throwable $e) {
    $fehler[] = $e->getMessage();
}

if ($person !== null && $_SERVER['REQUEST_METHOD'] === 'POST') {
    $eingabe = array_merge($eingabe, array_intersect_key($_POST, $eingabe));   // nur erwartete Felder, bleiben bei Fehlern im Formular stehen
    $pruefung = ticket_pruefen($_POST);
    if ($pruefung['fehler'] !== []) {
        $fehler = $pruefung['fehler'];
    } else {
        $konto  = db_konto($person['db_konto']);   // mit dem Konto der Person
        $ergebnis = ticket_anlegen($konto, $pruefung['werte'], (int) $person['id']);
        if ($ergebnis['ok']) {
            // Post-Redirect-Get
            header('Location: liste.php?benutzer=' . (int) $person['id'] . '&neu=' . (int) $ergebnis['ticket_nr']);
            exit;
        }
        $meldung = $ergebnis['meldung'];
    }
}

$typen        = TICKET_TYPEN;
$schweregrade = TICKET_SCHWEREGRADE;
?>
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="utf-8">
    <title>Ticket-App – Neues Ticket</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 2rem; color: #222; max-width: 40rem; }
        h1 { font-size: 1.4rem; }
        label { display: block; margin-top: .8rem; font-weight: bold; }
        input[type=text], select, textarea { width: 100%; padding: .35rem; box-sizing: border-box; }
        textarea { height: 7rem; }
        .fehler { background: #fdecea; border: 1px solid #f5b5ae; padding: .6rem .8rem; margin-top: 1rem; }
        .hinweis { color: #555; }
        button { margin-top: 1rem; padding: .4rem 1rem; }
    </style>
</head>
<body>
<h1>Ticket-App – Neues Ticket</h1>

<?php if ($person === null): ?>
    <p class="fehler">Bitte zuerst eine Person wählen: <a href="liste.php">zur Ticketliste</a>. Das Formular braucht <code>?benutzer=</code> in der Adresse.</p>
<?php else: ?>
    <p class="hinweis">
        Angemeldet als <strong><?= h($person['name']) ?></strong> (<?= h($person['rolle']) ?>, Konto <code><?= h($person['db_konto']) ?></code>).
        <a href="liste.php?benutzer=<?= (int) $person['id'] ?>">Zur Ticketliste</a>
    </p>

    <?php if ($fehler !== []): ?>
        <div class="fehler">
            <strong>Das Ticket wurde nicht gespeichert:</strong>
            <ul>
                <?php foreach ($fehler as $f): ?>
                    <li><?= h($f) ?></li>
                <?php endforeach; ?>
            </ul>
        </div>
    <?php endif; ?>
    <?php if ($meldung !== null): ?>
        <p class="fehler"><strong>Die Datenbank hat das Ticket abgelehnt:</strong> <?= h($meldung) ?></p>
    <?php endif; ?>

    <form method="post" action="neu.php?benutzer=<?= (int) $person['id'] ?>">
        <label for="projekt_id">Projekt</label>
        <select name="projekt_id" id="projekt_id" required>
            <option value="">– bitte wählen –</option>
            <?php foreach ($projekte as $p): ?>
                <option value="<?= (int) $p['id'] ?>"<?= (string) $p['id'] === (string) $eingabe['projekt_id'] ? ' selected' : '' ?>><?= h($p['name']) ?></option>
            <?php endforeach; ?>
        </select>

        <label for="titel">Titel (5 bis 200 Zeichen)</label>
        <input type="text" name="titel" id="titel" maxlength="200" required value="<?= h((string) $eingabe['titel']) ?>">

        <label for="beschreibung">Beschreibung (freiwillig)</label>
        <textarea name="beschreibung" id="beschreibung"><?= h((string) $eingabe['beschreibung']) ?></textarea>

        <label for="typ">Typ</label>
        <select name="typ" id="typ">
            <?php foreach ($typen as $t): ?>
                <option value="<?= h($t) ?>"<?= $t === $eingabe['typ'] ? ' selected' : '' ?>><?= h($t) ?></option>
            <?php endforeach; ?>
        </select>

        <label for="schweregrad">Schweregrad</label>
        <select name="schweregrad" id="schweregrad">
            <?php foreach ($schweregrade as $s): ?>
                <option value="<?= h($s) ?>"<?= $s === $eingabe['schweregrad'] ? ' selected' : '' ?>><?= h($s) ?></option>
            <?php endforeach; ?>
        </select>

        <button type="submit">Ticket anlegen</button>
    </form>
<?php endif; ?>
</body>
</html>
