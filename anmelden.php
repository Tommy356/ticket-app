<?php
declare(strict_types=1);
require __DIR__ . '/app/bootstrap.php';
require __DIR__ . '/app/layout.php';

/**
 * Anmeldung (Tag 10). Aufruf: http://localhost/TicketSystem/anmelden.php
 *
 * Ablauf:
 *  1. Das Formular schickt Benutzername und Kennwort per POST (nie per GET, sonst stünde das Kennwort in der Adresszeile).
 *  2. Mit dem Konto u_login lesen wir den gespeicherten Hash zu diesem Benutzernamen.
 *  3. password_verify() vergleicht das Kennwort mit dem Hash. Das Kennwort selbst steht nirgends in der Datenbank.
 *  4. Nach 5 Fehlversuchen ist das Konto 5 Minuten gesperrt (Schutz vor Durchprobieren).
 *  5. Bei Erfolg bekommt die Sitzung eine neue ID (session_regenerate_id), damit keine alte Sitzungs-ID weiterlebt.
 */

if (angemeldeter_benutzer() !== null) {
    weiterleiten('start.php');
}

const MAX_FEHLVERSUCHE = 5;
const SPERRE_MINUTEN   = 5;

$benutzername = '';
$fehler       = null;
$setupHinweis = false;
$demoNutzer   = [];
try {
    $demoAnzeigen = (config()['demo_zugaenge'] ?? true) !== false;
} catch (Throwable $e) {
    $demoAnzeigen = false;   // config.php fehlt: die Fehlermeldung kommt gleich beim Verbinden
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $benutzername = is_string($_POST['benutzername'] ?? null) ? mb_strtolower(trim($_POST['benutzername'])) : '';
    $kennwort     = is_string($_POST['kennwort'] ?? null) ? $_POST['kennwort'] : '';

    if (!csrf_ok()) {
        $fehler = 'Die Seite war zu lange offen. Bitte versuche es noch einmal.';
    } elseif ($benutzername === '' || $kennwort === '') {
        $fehler = 'Bitte Benutzername und Kennwort eingeben.';
    } else {
        try {
            $pdo = db_login();
            $st  = $pdo->prepare(
                'SELECT benutzer_id, passwort_hash, fehlversuche,
                        (gesperrt_bis IS NOT NULL AND gesperrt_bis > NOW()) AS gesperrt
                   FROM benutzer_login WHERE benutzername = ?'
            );
            $st->execute([$benutzername]);
            $zeile = $st->fetch();

            if (!$zeile) {
                // Unbekannter Name: trotzdem einen Hash prüfen, damit die Antwortzeit nicht verrät, ob es den Namen gibt.
                password_verify($kennwort, '$2y$10$Ji7Vd0oXmeYT6omAbgm/AOCjjosuSh25hWO.hxUEZeE.C3lloK0Qy');
                $fehler = 'Benutzername oder Kennwort ist falsch.';
            } elseif ((int) $zeile['gesperrt'] === 1) {
                $fehler = 'Zu viele Fehlversuche. Das Konto ist für ' . SPERRE_MINUTEN . ' Minuten gesperrt.';
            } elseif (!password_verify($kennwort, (string) $zeile['passwort_hash'])) {
                // Fehlversuch zählen. Die erste Zuweisung sieht noch den alten Wert von fehlversuche.
                // MAX_FEHLVERSUCHE und SPERRE_MINUTEN sind feste Zahlen aus diesem Programm, keine Eingaben von außen.
                $upd = $pdo->prepare(
                    'UPDATE benutzer_login
                        SET gesperrt_bis = IF(fehlversuche + 1 >= ' . MAX_FEHLVERSUCHE . ', DATE_ADD(NOW(), INTERVAL ' . SPERRE_MINUTEN . ' MINUTE), gesperrt_bis),
                            fehlversuche = IF(fehlversuche + 1 >= ' . MAX_FEHLVERSUCHE . ', 0, fehlversuche + 1)
                      WHERE benutzer_id = ?'
                );
                $upd->execute([(int) $zeile['benutzer_id']]);
                $fehler = 'Benutzername oder Kennwort ist falsch.';
            } else {
                // Erfolg. Hash bei Bedarf auf den aktuellen Standard bringen, Zähler zurücksetzen, Zeitpunkt merken.
                if (password_needs_rehash((string) $zeile['passwort_hash'], PASSWORD_DEFAULT)) {
                    $neu = $pdo->prepare('UPDATE benutzer_login SET passwort_hash = ? WHERE benutzer_id = ?');
                    $neu->execute([password_hash($kennwort, PASSWORD_DEFAULT), (int) $zeile['benutzer_id']]);
                }
                $ok = $pdo->prepare('UPDATE benutzer_login SET fehlversuche = 0, gesperrt_bis = NULL, letzter_login = NOW() WHERE benutzer_id = ?');
                $ok->execute([(int) $zeile['benutzer_id']]);

                session_regenerate_id(true);
                $_SESSION['benutzer_id'] = (int) $zeile['benutzer_id'];
                $_SESSION['zuletzt']     = time();
                $_SESSION['csrf']        = bin2hex(random_bytes(32));
                weiterleiten('start.php');
            }
        } catch (Throwable $e) {
            if (setup_fehlt($e)) {
                $setupHinweis = true;
            } else {
                $fehler = 'Technischer Fehler: ' . $e->getMessage();
            }
        }
    }
}

// Demo-Zugänge für den Kurs (abschaltbar mit 'demo_zugaenge' => false in config.php)
if ($demoAnzeigen && !$setupHinweis) {
    try {
        $demoNutzer = db_login()->query(
            'SELECT l.benutzername, b.name, b.rolle FROM benutzer_login l JOIN benutzer b ON b.id = l.benutzer_id ORDER BY b.id'
        )->fetchAll();
    } catch (Throwable $e) {
        if (setup_fehlt($e)) {
            $setupHinweis = true;
        }
    }
}

seite_kopf('Anmelden');
?>
<div class="anmeldung">
    <section class="karte anmelde-karte">
        <div class="logo-gross" aria-hidden="true">
            <svg width="56" height="56" viewBox="0 0 28 28">
                <rect x="2" y="6" width="24" height="16" rx="3" fill="#f2a900"/>
                <circle cx="2" cy="14" r="3.2" fill="#f7f4ec"/>
                <circle cx="26" cy="14" r="3.2" fill="#f7f4ec"/>
                <path d="M9 11h10M9 14h10M9 17h6" stroke="#0e3b43" stroke-width="1.6" stroke-linecap="round"/>
            </svg>
        </div>
        <h1>Ticket-App</h1>
        <p class="untertitel">Fehler melden, prüfen, beheben.</p>

        <?php foreach (meldungen_holen() as $m): ?>
            <p class="meldung <?= h($m['art']) ?>" role="status"><?= h($m['text']) ?></p>
        <?php endforeach; ?>

        <?php if ($setupHinweis): ?>
            <div class="meldung nein">
                <strong>Die Anmeldung ist noch nicht eingerichtet.</strong><br>
                Führe in der mysql-Konsole als root aus: <code>SOURCE sql/tag10_anwendung.sql;</code><br>
                (Danach ist alles bereit. Der Rest steht in <code>docs/tag10_anwendung.md</code>.)
            </div>
        <?php else: ?>
            <?php if ($fehler !== null): ?>
                <p class="meldung nein" role="alert"><?= h($fehler) ?></p>
            <?php endif; ?>
            <form method="post" action="anmelden.php" autocomplete="on" id="anmeldeformular">
                <?= csrf_feld() ?>
                <label for="benutzername">Benutzername</label>
                <input type="text" name="benutzername" id="benutzername" value="<?= h($benutzername) ?>"
                       autocomplete="username" autocapitalize="none" spellcheck="false" required autofocus>
                <label for="kennwort">Kennwort</label>
                <input type="password" name="kennwort" id="kennwort" autocomplete="current-password" required>
                <button type="submit" class="knopf gross">Anmelden</button>
            </form>
        <?php endif; ?>
    </section>

    <?php if ($demoNutzer !== []): ?>
        <aside class="karte demo-karte">
            <h2>Demo-Zugänge für den Kurs</h2>
            <p class="klein">Ein Klick füllt das Formular aus. Alle Kennwörter lauten <code><?= h(DEMO_PASSWORT) ?></code>.
                In einer echten Anwendung gäbe es diese Liste nicht.</p>
            <ul class="demo-liste">
                <?php foreach ($demoNutzer as $d): ?>
                    <li>
                        <button type="button" class="demo-fuellen" data-benutzer="<?= h($d['benutzername']) ?>" data-passwort="<?= h(DEMO_PASSWORT) ?>">
                            <span class="demo-name"><?= h($d['name']) ?></span>
                            <span class="badge rolle-<?= h(mb_strtolower($d['rolle'])) ?>"><?= h($d['rolle']) ?></span>
                        </button>
                    </li>
                <?php endforeach; ?>
            </ul>
        </aside>
        <script src="assets/app.js"></script>
    <?php endif; ?>
</div>
<?php seite_fuss(); ?>
