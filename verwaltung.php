<?php
declare(strict_types=1);
require __DIR__ . '/app/bootstrap.php';
require __DIR__ . '/app/layout.php';

/**
 * Verwaltung (nur Admin): Benutzer, Anmeldestatus, Ticketzahlen je Projekt und die letzten Einträge im Audit-Log.
 * Das Konto u_admin hat alle Rechte auf die Datenbank. Darum ist diese Seite für alle anderen Rollen gesperrt,
 * und zwar im Programm UND dadurch, dass deren Konten diese Tabellen gar nicht lesen dürften.
 */

$benutzer = login_erforderlich();
if ($benutzer['rolle'] !== 'Admin') {
    seite_abbruch(403, 'Keine Berechtigung', 'Die Verwaltung ist nur für den Administrator.', $benutzer);
}

$pdo = konto_verbindung($benutzer);

// --- Aktionen (POST): Sperre aufheben oder Kennwort auf das Demo-Kennwort zurücksetzen --------------------------------
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $ziel   = (int) ($_POST['benutzer'] ?? 0);
    $aktion = is_string($_POST['aktion'] ?? null) ? $_POST['aktion'] : '';
    if (!csrf_ok()) {
        merke('nein', 'Die Seite war zu lange offen. Bitte versuche es noch einmal.');
    } else {
        try {
            if ($aktion === 'entsperren') {
                $st = $pdo->prepare('UPDATE benutzer_login SET fehlversuche = 0, gesperrt_bis = NULL WHERE benutzer_id = ?');
                $st->execute([$ziel]);
                merke('ok', 'Die Sperre wurde aufgehoben.');
            } elseif ($aktion === 'zuruecksetzen') {
                $st = $pdo->prepare('UPDATE benutzer_login SET passwort_hash = ?, fehlversuche = 0, gesperrt_bis = NULL WHERE benutzer_id = ?');
                $st->execute([password_hash(DEMO_PASSWORT, PASSWORD_DEFAULT), $ziel]);
                merke('ok', 'Das Kennwort wurde auf das Demo-Kennwort zurückgesetzt.');
            } else {
                merke('nein', 'Diese Aktion gibt es nicht.');
            }
        } catch (Throwable $e) {
            merke('nein', 'Technischer Fehler: ' . $e->getMessage());
        }
    }
    weiterleiten('verwaltung.php');
}

$fehler = null;
$leute  = $projektZahlen = $audit = [];
try {
    $leute = $pdo->query(
        'SELECT b.id, b.name, b.rolle, b.db_konto, l.benutzername, l.letzter_login, l.fehlversuche,
                COALESCE(l.gesperrt_bis IS NOT NULL AND l.gesperrt_bis > NOW(), 0) AS gesperrt
           FROM benutzer b LEFT JOIN benutzer_login l ON l.benutzer_id = b.id
          ORDER BY b.id'
    )->fetchAll();

    $projektZahlen = $pdo->query(
        'SELECT p.name AS projekt, t.status, COUNT(*) AS n
           FROM ticket t JOIN projekt p ON p.id = t.projekt_id
          GROUP BY p.name, t.status ORDER BY p.name'
    )->fetchAll();

    $audit = $pdo->query(
        'SELECT a.zeitpunkt, a.tabelle, a.datensatz_id, a.aktion, b.name AS person, a.details
           FROM audit_log a LEFT JOIN benutzer b ON b.id = a.benutzer_id
          ORDER BY a.id DESC LIMIT 10'
    )->fetchAll();
} catch (Throwable $e) {
    $fehler = 'Die Daten konnten nicht gelesen werden: ' . $e->getMessage();
}

// Tabelle Projekt x Status vorbereiten
$matrix = [];
foreach ($projektZahlen as $z) {
    $matrix[$z['projekt']][$z['status']] = (int) $z['n'];
}

seite_kopf('Verwaltung', $benutzer, 'verwaltung');
?>
<div class="seitenkopf">
    <div>
        <h1>Verwaltung</h1>
        <p class="untertitel">Benutzer, Anmeldestatus und ein Blick ins Protokoll. Nur für den Administrator.</p>
    </div>
</div>

<?php if ($fehler !== null): ?>
    <p class="meldung nein"><?= h($fehler) ?></p>
<?php else: ?>

<section class="karte">
    <h2>Benutzer</h2>
    <div class="tabelle-rahmen">
        <table class="tabelle">
            <thead><tr><th>Name</th><th>Benutzername</th><th>Rolle</th><th>Datenbankkonto</th><th>Letzte Anmeldung</th><th>Status</th><th>Aktionen</th></tr></thead>
            <tbody>
                <?php foreach ($leute as $p): ?>
                    <tr>
                        <td><?= h((string) $p['name']) ?></td>
                        <td><?= $p['benutzername'] === null ? '<span class="leer">kein Zugang</span>' : '<code>' . h((string) $p['benutzername']) . '</code>' ?></td>
                        <td><span class="badge rolle-<?= h(mb_strtolower((string) $p['rolle'])) ?>"><?= h((string) $p['rolle']) ?></span></td>
                        <td><code><?= h((string) ($p['db_konto'] ?? '–')) ?></code></td>
                        <td><?= h(datum($p['letzter_login'] === null ? null : (string) $p['letzter_login'])) ?></td>
                        <td>
                            <?php if ($p['benutzername'] === null): ?>
                                <span class="leer">–</span>
                            <?php elseif ((int) $p['gesperrt'] === 1): ?>
                                <span class="badge st-abgelehnt">gesperrt</span>
                            <?php else: ?>
                                <span class="badge st-verifiziert">aktiv</span>
                                <?php if ((int) $p['fehlversuche'] > 0): ?><span class="klein"><?= (int) $p['fehlversuche'] ?> Fehlversuche</span><?php endif; ?>
                            <?php endif; ?>
                        </td>
                        <td class="aktion-zelle">
                            <?php if ($p['benutzername'] !== null): ?>
                                <?php if ((int) $p['gesperrt'] === 1 || (int) $p['fehlversuche'] > 0): ?>
                                    <form method="post" action="verwaltung.php" class="inline">
                                        <?= csrf_feld() ?>
                                        <input type="hidden" name="benutzer" value="<?= (int) $p['id'] ?>">
                                        <button type="submit" name="aktion" value="entsperren" class="knopf klein-knopf hell">Entsperren</button>
                                    </form>
                                <?php endif; ?>
                                <form method="post" action="verwaltung.php" class="inline"
                                      onsubmit="return confirm('Kennwort dieser Person auf das Demo-Kennwort zurücksetzen?');">
                                    <?= csrf_feld() ?>
                                    <input type="hidden" name="benutzer" value="<?= (int) $p['id'] ?>">
                                    <button type="submit" name="aktion" value="zuruecksetzen" class="knopf klein-knopf hell">Kennwort zurücksetzen</button>
                                </form>
                            <?php endif; ?>
                        </td>
                    </tr>
                <?php endforeach; ?>
            </tbody>
        </table>
    </div>
</section>

<div class="zwei-spalten">
    <section class="karte">
        <h2>Tickets je Projekt und Status</h2>
        <?php if ($matrix === []): ?>
            <p class="leer">Keine Tickets.</p>
        <?php else: ?>
            <div class="tabelle-rahmen">
                <table class="tabelle">
                    <thead><tr><th>Projekt</th><?php foreach (STATUS_LISTE as $s): ?><th class="zahl-spalte"><?= status_badge($s) ?></th><?php endforeach; ?><th class="zahl-spalte">Summe</th></tr></thead>
                    <tbody>
                        <?php foreach ($matrix as $projekt => $je): ?>
                            <tr>
                                <td><?= h((string) $projekt) ?></td>
                                <?php foreach (STATUS_LISTE as $s): ?><td class="zahl-spalte"><?= isset($je[$s]) ? $je[$s] : '<span class="leer">0</span>' ?></td><?php endforeach; ?>
                                <td class="zahl-spalte"><strong><?= array_sum($je) ?></strong></td>
                            </tr>
                        <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>
    </section>

    <section class="karte">
        <h2>Letzte Einträge im Audit-Log</h2>
        <?php if ($audit === []): ?>
            <p class="leer">Das Protokoll ist leer.</p>
        <?php else: ?>
            <ul class="zeitstrahl">
                <?php foreach ($audit as $a): ?>
                    <li>
                        <span class="zeit"><?= h(datum((string) $a['zeitpunkt'])) ?></span>
                        <span class="was"><?= h((string) $a['aktion']) ?> auf <code><?= h((string) $a['tabelle']) ?></code> #<?= (int) $a['datensatz_id'] ?></span>
                        <span class="klein">von <?= h((string) ($a['person'] ?? 'unbekannt')) ?><?= $a['details'] === null ? '' : ' · ' . h((string) $a['details']) ?></span>
                    </li>
                <?php endforeach; ?>
            </ul>
        <?php endif; ?>
    </section>
</div>
<?php endif; ?>
<?php seite_fuss(); ?>
