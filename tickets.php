<?php
declare(strict_types=1);
require __DIR__ . '/app/bootstrap.php';
require __DIR__ . '/app/layout.php';

/**
 * Ticketliste mit Suche, Filtern, Sortierung und Seiten (Tag 10).
 *
 * Alle Eingaben kommen aus der Adresszeile ($_GET) und sind damit ungeprüft. Darum gilt:
 *  - Status, Typ, Schweregrad, Sortierung: nur Werte aus einer festen Liste (Allowlist)
 *  - Suchtext: als Platzhalter (?) übergeben, nie in den SQL-Text eingebaut
 *  - Seitennummer: in eine Zahl umgewandelt
 * Welche Tickets zur Rolle gehören, entscheidet die View, nicht diese Seite.
 */

$benutzer = login_erforderlich();
$rolle    = $benutzer['rolle'];
$view     = VIEW_LISTE[$rolle];
$proSeite = 15;

// --- Eingaben prüfen -------------------------------------------------------------------------------------------------
$status  = in_array($_GET['status'] ?? '', STATUS_LISTE, true) ? (string) $_GET['status'] : '';
$typ     = in_array($_GET['typ'] ?? '', TICKET_TYPEN, true) ? (string) $_GET['typ'] : '';
$grad    = in_array($_GET['grad'] ?? '', TICKET_SCHWEREGRADE, true) ? (string) $_GET['grad'] : '';
$suche   = is_string($_GET['q'] ?? null) ? trim(mb_substr($_GET['q'], 0, 100)) : '';
$meine   = ($_GET['meine'] ?? '') === '1' && $rolle !== 'Kunde';   // nur Tickets, die mir zugewiesen sind
$seite   = max(1, (int) ($_GET['seite'] ?? 1));

// Sortierung: Schlüssel aus der Adresszeile -> fester SQL-Ausdruck
$sortierung = [
    'nr'     => 'ticket_nr',
    'titel'  => 'titel',
    'grad'   => "FIELD(schweregrad, 'kritisch', 'hoch', 'mittel', 'niedrig')",
    'status' => 'status',
    'datum'  => 'erstellt_am',
];
$sort = array_key_exists($_GET['sort'] ?? '', $sortierung) ? (string) $_GET['sort'] : 'nr';
$richtung = ($_GET['richtung'] ?? 'ab') === 'auf' ? 'auf' : 'ab';

// --- WHERE-Teil bauen: Bedingungen mit Platzhaltern ---------------------------------------------------------------
$bedingungen = [];
$werte       = [];
if ($status !== '') {
    $bedingungen[] = 'status = ?';
    $werte[]       = $status;
}
if ($typ !== '') {
    $bedingungen[] = 'typ = ?';
    $werte[]       = $typ;
}
if ($grad !== '') {
    $bedingungen[] = 'schweregrad = ?';
    $werte[]       = $grad;
}
if ($meine) {
    $bedingungen[] = 'bearbeiter = ?';
    $werte[]       = $benutzer['name'];
}
if ($suche !== '') {
    if (ctype_digit($suche)) {
        $bedingungen[] = '(ticket_nr = ? OR titel LIKE ?)';
        $werte[]       = (int) $suche;
    } else {
        $bedingungen[] = 'titel LIKE ?';
    }
    // % und _ im Suchtext sind Platzhalter in LIKE: mit Backslash entwerten
    $werte[] = '%' . addcslashes($suche, '%_\\') . '%';
}
$where = $bedingungen === [] ? '' : ' WHERE ' . implode(' AND ', $bedingungen);

$fehler = null;
$gesamt = 0;
$zeilen = [];
try {
    $pdo = konto_verbindung($benutzer);
    $st  = $pdo->prepare("SELECT COUNT(*) FROM $view$where");
    $st->execute($werte);
    $gesamt = (int) $st->fetchColumn();

    $seitenZahl = max(1, (int) ceil($gesamt / $proSeite));
    $seite      = min($seite, $seitenZahl);
    $versatz    = ($seite - 1) * $proSeite;   // Zahlen, die wir selbst gerechnet haben

    $order = $sortierung[$sort] . ($richtung === 'auf' ? ' ASC' : ' DESC') . ', ticket_nr DESC';
    $st = $pdo->prepare("SELECT * FROM $view$where ORDER BY $order LIMIT $proSeite OFFSET $versatz");
    $st->execute($werte);
    $zeilen = $st->fetchAll();
} catch (Throwable $e) {
    $fehler = 'Die Tickets konnten nicht gelesen werden: ' . $e->getMessage();
    $seitenZahl = 1;
}

/** Adresse dieser Seite mit geänderten Parametern (leere Werte fallen weg). */
function liste_url(array $aenderung): string
{
    global $status, $typ, $grad, $suche, $meine, $sort, $richtung, $seite;
    $p = array_merge([
        'status' => $status, 'typ' => $typ, 'grad' => $grad, 'q' => $suche,
        'meine' => $meine ? '1' : '', 'sort' => $sort, 'richtung' => $richtung, 'seite' => $seite,
    ], $aenderung);
    if ($p['sort'] === 'nr') { $p['sort'] = ''; }
    if ($p['richtung'] === 'ab') { $p['richtung'] = ''; }
    if ((int) $p['seite'] <= 1) { $p['seite'] = ''; }
    $p = array_filter($p, function ($wert) {
        return (string) $wert !== '';
    });
    return $p === [] ? 'tickets.php' : 'tickets.php?' . http_build_query($p);
}

/** Spaltenkopf, der zum Sortieren anklickbar ist. */
function sortier_kopf(string $schluessel, string $text): string
{
    global $sort, $richtung;
    $aktiv    = $sort === $schluessel;
    $naechste = $aktiv && $richtung === 'ab' ? 'auf' : 'ab';
    $pfeil    = $aktiv ? ($richtung === 'ab' ? ' ▼' : ' ▲') : '';
    return '<a class="sortlink' . ($aktiv ? ' aktiv' : '') . '" href="' . h(liste_url(['sort' => $schluessel, 'richtung' => $naechste, 'seite' => 1])) . '">' . h($text) . $pfeil . '</a>';
}

$filterAktiv = $status !== '' || $typ !== '' || $grad !== '' || $suche !== '' || $meine;
$zeigeErsteller = $zeilen !== [] && array_key_exists('ersteller', $zeilen[0]);

seite_kopf('Tickets', $benutzer, $meine ? 'meine' : 'tickets');
?>
<div class="seitenkopf">
    <div>
        <h1><?= $meine ? 'Meine Tickets' : 'Tickets' ?></h1>
        <p class="untertitel"><?= $gesamt ?> <?= $gesamt === 1 ? 'Ticket' : 'Tickets' ?><?= $filterAktiv ? ' mit diesen Filtern' : '' ?>
            · Ansicht <code><?= h($view) ?></code></p>
    </div>
    <?php if ($rolle === 'Kunde' || $rolle === 'Support'): ?>
        <a class="knopf" href="ticket_neu.php">+ Neues Ticket</a>
    <?php endif; ?>
</div>

<form method="get" action="tickets.php" class="filter" role="search">
    <div class="feld breit">
        <label for="q">Suche in Titel oder Nummer</label>
        <input type="search" name="q" id="q" value="<?= h($suche) ?>" maxlength="100" placeholder="zum Beispiel Login oder 12">
    </div>
    <div class="feld">
        <label for="status">Status</label>
        <select name="status" id="status">
            <option value="">alle</option>
            <?php foreach (STATUS_LISTE as $s): ?>
                <option value="<?= h($s) ?>"<?= $s === $status ? ' selected' : '' ?>><?= h($s) ?></option>
            <?php endforeach; ?>
        </select>
    </div>
    <div class="feld">
        <label for="typ">Typ</label>
        <select name="typ" id="typ">
            <option value="">alle</option>
            <?php foreach (TICKET_TYPEN as $t): ?>
                <option value="<?= h($t) ?>"<?= $t === $typ ? ' selected' : '' ?>><?= h($t) ?></option>
            <?php endforeach; ?>
        </select>
    </div>
    <div class="feld">
        <label for="grad">Schweregrad</label>
        <select name="grad" id="grad">
            <option value="">alle</option>
            <?php foreach (TICKET_SCHWEREGRADE as $g): ?>
                <option value="<?= h($g) ?>"<?= $g === $grad ? ' selected' : '' ?>><?= h($g) ?></option>
            <?php endforeach; ?>
        </select>
    </div>
    <?php if ($rolle !== 'Kunde'): ?>
        <div class="feld haken">
            <label><input type="checkbox" name="meine" value="1"<?= $meine ? ' checked' : '' ?>> nur meine</label>
        </div>
    <?php endif; ?>
    <div class="feld knoepfe">
        <button type="submit" class="knopf">Filtern</button>
        <?php if ($filterAktiv): ?><a class="knopf hell" href="tickets.php">Zurücksetzen</a><?php endif; ?>
    </div>
</form>

<?php if ($fehler !== null): ?>
    <p class="meldung nein"><?= h($fehler) ?></p>
<?php elseif ($zeilen === []): ?>
    <section class="karte leer-karte">
        <p class="leer"><?= $filterAktiv ? 'Keine Tickets mit diesen Filtern.' : 'Hier sind noch keine Tickets.' ?></p>
        <?php if ($filterAktiv): ?><p><a href="tickets.php">Filter zurücksetzen</a></p><?php endif; ?>
    </section>
<?php else: ?>
    <div class="tabelle-rahmen">
        <table class="tabelle">
            <thead>
                <tr>
                    <th><?= sortier_kopf('nr', 'Nr.') ?></th>
                    <th><?= sortier_kopf('titel', 'Titel') ?></th>
                    <th>Projekt</th>
                    <th>Typ</th>
                    <th><?= sortier_kopf('grad', 'Schweregrad') ?></th>
                    <th><?= sortier_kopf('status', 'Status') ?></th>
                    <?php if ($zeigeErsteller): ?><th>Gemeldet von</th><?php endif; ?>
                    <th>Bearbeiter</th>
                    <th><?= sortier_kopf('datum', 'Erstellt') ?></th>
                    <th class="zahl-spalte" title="Anzahl Kommentare">💬</th>
                </tr>
            </thead>
            <tbody>
                <?php foreach ($zeilen as $z): ?>
                    <tr>
                        <td class="nr"><a href="ticket.php?id=<?= (int) $z['ticket_nr'] ?>">#<?= (int) $z['ticket_nr'] ?></a></td>
                        <td class="titel"><a href="ticket.php?id=<?= (int) $z['ticket_nr'] ?>"><?= h((string) $z['titel']) ?></a></td>
                        <td><?= h((string) $z['projekt']) ?></td>
                        <td><?= typ_badge((string) $z['typ']) ?></td>
                        <td><?= schwere_badge((string) $z['schweregrad']) ?></td>
                        <td><?= status_badge((string) $z['status']) ?></td>
                        <?php if ($zeigeErsteller): ?><td><?= h((string) $z['ersteller']) ?></td><?php endif; ?>
                        <td><?= $z['bearbeiter'] === null ? '<span class="leer">–</span>' : h((string) $z['bearbeiter']) ?></td>
                        <td><?= h(nur_datum((string) $z['erstellt_am'])) ?></td>
                        <td class="zahl-spalte"><?= (int) $z['kommentare'] ?></td>
                    </tr>
                <?php endforeach; ?>
            </tbody>
        </table>
    </div>

    <?php if ($seitenZahl > 1): ?>
        <nav class="seiten" aria-label="Seiten">
            <?php if ($seite > 1): ?><a href="<?= h(liste_url(['seite' => $seite - 1])) ?>">← Zurück</a><?php endif; ?>
            <span>Seite <?= $seite ?> von <?= $seitenZahl ?></span>
            <?php if ($seite < $seitenZahl): ?><a href="<?= h(liste_url(['seite' => $seite + 1])) ?>">Weiter →</a><?php endif; ?>
        </nav>
    <?php endif; ?>
<?php endif; ?>
<?php seite_fuss(); ?>
