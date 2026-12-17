<?php
declare(strict_types=1);
require __DIR__ . '/app/bootstrap.php';
require __DIR__ . '/app/layout.php';

/**
 * Neues Ticket anlegen (Kunde und Support). Die Prüfung der Eingaben (ticket_pruefen) und das Speichern über
 * sp_ticket_anlegen kennst Du aus Tag 7. Neu ist nur: Die Person kommt aus der Anmeldung, nicht mehr aus der Adresszeile.
 * Wer anlegen darf, entscheidet am Ende die Datenbank (EXECUTE-Recht auf die Procedure).
 */

$benutzer = login_erforderlich();
if (!in_array($benutzer['rolle'], ['Kunde', 'Support'], true)) {
    seite_abbruch(403, 'Keine Berechtigung', 'Tickets anlegen dürfen nur Kunden und der Support.', $benutzer);
}

$fehler   = [];
$meldung  = null;
$projekte = [];
$eingabe  = ['projekt_id' => '', 'titel' => '', 'beschreibung' => '', 'typ' => 'Fehler', 'schweregrad' => 'mittel'];

try {
    $projekte = db_login()->query('SELECT id, name FROM projekt ORDER BY name')->fetchAll();
} catch (Throwable $e) {
    $fehler[] = 'Die Projekte konnten nicht gelesen werden: ' . $e->getMessage();
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $eingabe = array_merge($eingabe, array_intersect_key($_POST, $eingabe));   // nur erwartete Felder
    if (!csrf_ok()) {
        $fehler[] = 'Die Seite war zu lange offen. Bitte sende das Formular noch einmal ab.';
    } else {
        $pruefung = ticket_pruefen($_POST);
        if ($pruefung['fehler'] !== []) {
            $fehler = $pruefung['fehler'];
        } else {
            $ergebnis = ticket_anlegen(konto_verbindung($benutzer), $pruefung['werte'], $benutzer['id']);
            if ($ergebnis['ok']) {
                merke('ok', 'Ticket #' . (int) $ergebnis['ticket_nr'] . ' wurde angelegt.');
                weiterleiten('ticket.php?id=' . (int) $ergebnis['ticket_nr']);
            }
            $meldung = $ergebnis['meldung'];
        }
    }
}

seite_kopf('Neues Ticket', $benutzer, 'neu');
?>
<div class="seitenkopf">
    <div>
        <h1>Neues Ticket</h1>
        <p class="untertitel">Beschreibe den Fehler oder Deinen Wunsch so, dass jemand anderes ihn ohne Rückfrage versteht.</p>
    </div>
</div>

<section class="karte schmal">
    <?php if ($fehler !== []): ?>
        <div class="meldung nein" role="alert">
            <strong>Das Ticket wurde nicht gespeichert:</strong>
            <ul>
                <?php foreach ($fehler as $f): ?><li><?= h($f) ?></li><?php endforeach; ?>
            </ul>
        </div>
    <?php endif; ?>
    <?php if ($meldung !== null): ?>
        <p class="meldung nein" role="alert"><strong>Die Datenbank hat das Ticket abgelehnt:</strong> <?= h($meldung) ?></p>
    <?php endif; ?>

    <form method="post" action="ticket_neu.php">
        <?= csrf_feld() ?>
        <label for="projekt_id">Projekt</label>
        <select name="projekt_id" id="projekt_id" required>
            <option value="">– bitte wählen –</option>
            <?php foreach ($projekte as $p): ?>
                <option value="<?= (int) $p['id'] ?>"<?= (string) $p['id'] === (string) $eingabe['projekt_id'] ? ' selected' : '' ?>><?= h((string) $p['name']) ?></option>
            <?php endforeach; ?>
        </select>

        <label for="titel">Titel <span class="klein">(5 bis 200 Zeichen)</span></label>
        <input type="text" name="titel" id="titel" maxlength="200" required value="<?= h((string) $eingabe['titel']) ?>">

        <label for="beschreibung">Beschreibung <span class="klein">(freiwillig, was ist passiert, was hast Du erwartet?)</span></label>
        <textarea name="beschreibung" id="beschreibung" rows="6" maxlength="5000"><?= h((string) $eingabe['beschreibung']) ?></textarea>

        <div class="zwei-felder">
            <div>
                <label for="typ">Typ</label>
                <select name="typ" id="typ">
                    <?php foreach (TICKET_TYPEN as $t): ?>
                        <option value="<?= h($t) ?>"<?= $t === $eingabe['typ'] ? ' selected' : '' ?>><?= h($t) ?></option>
                    <?php endforeach; ?>
                </select>
            </div>
            <div>
                <label for="schweregrad">Schweregrad</label>
                <select name="schweregrad" id="schweregrad">
                    <?php foreach (TICKET_SCHWEREGRADE as $s): ?>
                        <option value="<?= h($s) ?>"<?= $s === $eingabe['schweregrad'] ? ' selected' : '' ?>><?= h($s) ?></option>
                    <?php endforeach; ?>
                </select>
            </div>
        </div>

        <div class="zeile">
            <a class="knopf hell" href="tickets.php">Abbrechen</a>
            <button type="submit" class="knopf">Ticket anlegen</button>
        </div>
    </form>
</section>
<?php seite_fuss(); ?>
