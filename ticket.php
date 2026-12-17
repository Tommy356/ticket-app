<?php
declare(strict_types=1);
require __DIR__ . '/app/bootstrap.php';
require __DIR__ . '/app/layout.php';

/**
 * Detailseite eines Tickets: Daten, Statusleiste, Aktionen, Kommentare, Verlauf. Aufruf: ticket.php?id=6
 *
 * Gelesen wird nur über Views mit dem Datenbankkonto der Rolle. Ein Kunde bekommt für ein fremdes Ticket genauso
 * "nicht gefunden" wie für eine Nummer, die es nicht gibt. So verrät die Seite nicht, welche Tickets existieren.
 * Geändert wird nur über die Procedures (CALL), mit Post-Redirect-Get: nach dem Speichern leitet die Seite auf sich selbst
 * um, damit ein Neuladen (F5) nichts doppelt ausführt.
 */

$benutzer  = login_erforderlich();
$rolle     = $benutzer['rolle'];
$ticketNr  = (int) ($_GET['id'] ?? 0);
$adresse   = 'ticket.php?id=' . $ticketNr;

if ($ticketNr <= 0) {
    seite_abbruch(404, 'Ticket nicht gefunden', 'Die Adresse braucht eine Ticketnummer, zum Beispiel ticket.php?id=6.', $benutzer, 'tickets');
}

try {
    $pdo = konto_verbindung($benutzer);

    // --- Aktionen (POST) -------------------------------------------------------------------------------------------
    if ($_SERVER['REQUEST_METHOD'] === 'POST') {
        if (!csrf_ok()) {
            merke('nein', 'Die Seite war zu lange offen. Bitte versuche es noch einmal.');
            weiterleiten($adresse);
        }
        $aktion = is_string($_POST['aktion'] ?? null) ? $_POST['aktion'] : '';
        if ($aktion === 'uebernehmen') {
            $erg = ticket_uebernehmen($pdo, $ticketNr, $benutzer['id']);
        } elseif ($aktion === 'status') {
            $erg = ticket_status_wechseln(
                $pdo, $ticketNr, is_string($_POST['neuer_status'] ?? null) ? $_POST['neuer_status'] : '',
                $benutzer['id'], is_string($_POST['kommentar'] ?? null) ? $_POST['kommentar'] : ''
            );
        } elseif ($aktion === 'kommentar') {
            $erg = kommentar_anlegen(
                $pdo, $ticketNr, $benutzer['id'], is_string($_POST['text'] ?? null) ? $_POST['text'] : '', isset($_POST['intern'])
            );
        } else {
            $erg = ['ok' => false, 'meldung' => 'Diese Aktion gibt es nicht.'];
        }
        merke($erg['ok'] ? 'ok' : 'nein', $erg['meldung']);
        weiterleiten($adresse);
    }

    // --- Lesen (GET) -----------------------------------------------------------------------------------------------
    $st = $pdo->prepare('SELECT * FROM ' . VIEW_DETAIL[$rolle] . ' WHERE ticket_nr = ?');
    $st->execute([$ticketNr]);
    $t = $st->fetch();

    if (!$t) {
        seite_abbruch(404, 'Ticket nicht gefunden', 'Dieses Ticket gibt es nicht, oder Du darfst es mit Deiner Rolle nicht sehen.', $benutzer, 'tickets');
    }

    $st = $pdo->prepare('SELECT * FROM ' . VIEW_KOMMENTARE[$rolle] . ' WHERE ticket_nr = ? ORDER BY erstellt_am, kommentar_nr');
    $st->execute([$ticketNr]);
    $kommentare = $st->fetchAll();

    $st = $pdo->prepare('SELECT zeitpunkt, alter_status, neuer_status, person FROM v_verlauf WHERE ticket_nr = ? ORDER BY zeitpunkt, eintrag_nr');
    $st->execute([$ticketNr]);
    $verlauf = $st->fetchAll();

    // Welche Statuswechsel darf diese Rolle jetzt ausführen? (Regeln: Tabelle status_uebergang)
    $wechsel = ($rolle === 'Support' || $rolle === 'Entwicklung') ? erlaubte_wechsel($pdo, (string) $t['status'], $rolle) : [];
} catch (Throwable $e) {
    seite_abbruch(500, 'Das hat nicht geklappt', 'Fehler beim Lesen: ' . $e->getMessage(), $benutzer, 'tickets');
}

$darfUebernehmen = $rolle === 'Entwicklung' && $t['status'] === 'Bestätigt' && $t['bearbeiter'] === null;
$darfKommentieren = $rolle !== 'Admin';
$istMitarbeiter   = $rolle === 'Support' || $rolle === 'Entwicklung';

// Der normale Weg eines Tickets für die Statusleiste. "Abgelehnt" ist ein Seitenweg und wird extra gezeigt.
$weg      = ['Neu', 'In Prüfung', 'Bestätigt', 'In Arbeit', 'Gefixt', 'Verifiziert', 'Geschlossen'];
$aktuell  = array_search($t['status'], $weg, true);

seite_kopf('Ticket #' . $ticketNr, $benutzer, 'tickets');
?>
<p class="brosamen"><a href="tickets.php">← Alle Tickets</a></p>

<div class="seitenkopf">
    <div>
        <h1><span class="nr-gross">#<?= (int) $t['ticket_nr'] ?></span> <?= h((string) $t['titel']) ?></h1>
        <p class="untertitel"><?= typ_badge((string) $t['typ']) ?> <?= schwere_badge((string) $t['schweregrad']) ?> <?= status_badge((string) $t['status']) ?>
            · Projekt <strong><?= h((string) $t['projekt']) ?></strong></p>
    </div>
</div>

<?php if ($t['status'] === 'Abgelehnt'): ?>
    <p class="meldung info">Dieses Ticket wurde abgelehnt. Den Grund findest Du in den Kommentaren.</p>
<?php else: ?>
    <ol class="statusleiste" aria-label="Fortschritt">
        <?php foreach ($weg as $i => $s): ?>
            <li class="<?= $aktuell !== false && $i < $aktuell ? 'fertig' : ($i === $aktuell ? 'jetzt' : '') ?>"><?= h($s) ?></li>
        <?php endforeach; ?>
    </ol>
<?php endif; ?>

<div class="detail-raster">
    <div class="haupt">
        <section class="karte">
            <h2>Beschreibung</h2>
            <?php if (trim((string) $t['beschreibung']) === ''): ?>
                <p class="leer">Keine Beschreibung angegeben.</p>
            <?php else: ?>
                <p class="text-block"><?= nl2br(h((string) $t['beschreibung'])) ?></p>
            <?php endif; ?>
        </section>

        <section class="karte">
            <h2>Kommentare <span class="zaehler"><?= count($kommentare) ?></span></h2>
            <?php if ($kommentare === []): ?>
                <p class="leer">Noch keine Kommentare.</p>
            <?php else: ?>
                <ul class="kommentare">
                    <?php foreach ($kommentare as $k): ?>
                        <?php $intern = isset($k['intern']) && (int) $k['intern'] === 1; ?>
                        <li class="<?= $intern ? 'intern' : '' ?>">
                            <div class="kommentar-kopf">
                                <strong><?= h((string) $k['autor']) ?></strong>
                                <?php if (isset($k['autor_rolle'])): ?><span class="klein"><?= h((string) $k['autor_rolle']) ?></span><?php endif; ?>
                                <?php if ($intern): ?><span class="badge intern-marke" title="Nur für Support und Entwicklung sichtbar">intern</span><?php endif; ?>
                                <span class="klein rechts"><?= h(datum((string) $k['erstellt_am'])) ?></span>
                            </div>
                            <p><?= nl2br(h((string) $k['text'])) ?></p>
                        </li>
                    <?php endforeach; ?>
                </ul>
            <?php endif; ?>

            <?php if ($darfKommentieren): ?>
                <form method="post" action="<?= h($adresse) ?>" class="kommentar-formular">
                    <?= csrf_feld() ?>
                    <input type="hidden" name="aktion" value="kommentar">
                    <label for="text">Neuer Kommentar</label>
                    <textarea name="text" id="text" rows="3" maxlength="2000" required placeholder="Was möchtest Du ergänzen?"></textarea>
                    <div class="zeile">
                        <?php if ($istMitarbeiter): ?>
                            <label class="haken-label"><input type="checkbox" name="intern" value="1"> nur intern (Kunden sehen es nicht)</label>
                        <?php endif; ?>
                        <button type="submit" class="knopf">Kommentar speichern</button>
                    </div>
                </form>
            <?php endif; ?>
        </section>
    </div>

    <aside class="seite">
        <?php if ($darfUebernehmen || $wechsel !== []): ?>
            <section class="karte aktionen">
                <h2>Aktionen</h2>
                <?php if ($darfUebernehmen): ?>
                    <form method="post" action="<?= h($adresse) ?>">
                        <?= csrf_feld() ?>
                        <input type="hidden" name="aktion" value="uebernehmen">
                        <button type="submit" class="knopf voll">Ticket übernehmen</button>
                    </form>
                <?php endif; ?>
                <?php foreach ($wechsel as $w): ?>
                    <form method="post" action="<?= h($adresse) ?>" class="status-formular">
                        <?= csrf_feld() ?>
                        <input type="hidden" name="aktion" value="status">
                        <input type="hidden" name="neuer_status" value="<?= h((string) $w['nach_status']) ?>">
                        <label for="k-<?= h(status_klasse((string) $w['nach_status'])) ?>">
                            Nach <strong><?= h((string) $w['nach_status']) ?></strong>
                            <?= (int) $w['kommentar_pflicht'] === 1 ? '<span class="pflicht">Kommentar ist Pflicht</span>' : '' ?>
                        </label>
                        <input type="text" name="kommentar" id="k-<?= h(status_klasse((string) $w['nach_status'])) ?>" maxlength="500"
                               placeholder="Kommentar<?= (int) $w['kommentar_pflicht'] === 1 ? ' (Pflicht)' : ' (freiwillig)' ?>"
                               <?= (int) $w['kommentar_pflicht'] === 1 ? 'required' : '' ?>>
                        <button type="submit" class="knopf hell voll">→ <?= h((string) $w['nach_status']) ?></button>
                    </form>
                <?php endforeach; ?>
            </section>
        <?php endif; ?>

        <section class="karte">
            <h2>Details</h2>
            <dl class="eigenschaften">
                <dt>Projekt</dt><dd><?= h((string) $t['projekt']) ?></dd>
                <dt>Typ</dt><dd><?= typ_badge((string) $t['typ']) ?></dd>
                <dt>Schweregrad</dt><dd><?= schwere_badge((string) $t['schweregrad']) ?></dd>
                <dt>Status</dt><dd><?= status_badge((string) $t['status']) ?></dd>
                <?php if (array_key_exists('ersteller', $t) && $t['ersteller'] !== null): ?>
                    <dt>Gemeldet von</dt><dd><?= h((string) $t['ersteller']) ?></dd>
                <?php endif; ?>
                <dt>Bearbeiter</dt><dd><?= $t['bearbeiter'] === null ? '<span class="leer">noch niemand</span>' : h((string) $t['bearbeiter']) ?></dd>
                <dt>Erstellt</dt><dd><?= h(datum((string) $t['erstellt_am'])) ?></dd>
                <dt>Geändert</dt><dd><?= h(datum((string) $t['geaendert_am'])) ?></dd>
            </dl>
        </section>

        <section class="karte">
            <h2>Verlauf</h2>
            <?php if ($verlauf === []): ?>
                <p class="leer">Noch keine Statuswechsel aufgezeichnet.</p>
            <?php else: ?>
                <ol class="zeitstrahl">
                    <?php foreach ($verlauf as $v): ?>
                        <li>
                            <span class="zeit"><?= h(datum((string) $v['zeitpunkt'])) ?></span>
                            <span class="was">
                                <?= $v['alter_status'] === null ? 'angelegt als' : h((string) $v['alter_status']) . ' →' ?>
                                <?= status_badge((string) $v['neuer_status']) ?>
                            </span>
                            <span class="klein">von <?= h((string) ($v['person'] ?? 'unbekannt')) ?></span>
                        </li>
                    <?php endforeach; ?>
                </ol>
            <?php endif; ?>
        </section>
    </aside>
</div>
<?php seite_fuss(); ?>
