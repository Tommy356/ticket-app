<?php
declare(strict_types=1);
require __DIR__ . '/app/bootstrap.php';
require __DIR__ . '/app/layout.php';

/**
 * Profil und Kennwort ändern. Das neue Kennwort wird mit password_hash() gespeichert (bcrypt mit Salz, nie im Klartext).
 */

$benutzer = login_erforderlich();
$fehler   = [];
$info     = null;

try {
    $st = db_login()->prepare('SELECT letzter_login FROM benutzer_login WHERE benutzer_id = ?');
    $st->execute([$benutzer['id']]);
    $letzter = $st->fetchColumn();
} catch (Throwable $e) {
    $letzter = false;
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $alt    = is_string($_POST['alt'] ?? null) ? $_POST['alt'] : '';
    $neu    = is_string($_POST['neu'] ?? null) ? $_POST['neu'] : '';
    $wieder = is_string($_POST['wieder'] ?? null) ? $_POST['wieder'] : '';

    if (!csrf_ok()) {
        $fehler[] = 'Die Seite war zu lange offen. Bitte versuche es noch einmal.';
    } else {
        try {
            $pdo = db_login();
            $st  = $pdo->prepare('SELECT passwort_hash FROM benutzer_login WHERE benutzer_id = ?');
            $st->execute([$benutzer['id']]);
            $hash = (string) $st->fetchColumn();

            if (!password_verify($alt, $hash)) {
                $fehler[] = 'Das bisherige Kennwort stimmt nicht.';
            }
            if (mb_strlen($neu) < 8) {
                $fehler[] = 'Das neue Kennwort muss mindestens 8 Zeichen lang sein.';
            }
            if ($neu !== $wieder) {
                $fehler[] = 'Die Wiederholung stimmt nicht mit dem neuen Kennwort überein.';
            }
            if ($neu !== '' && $neu === $alt) {
                $fehler[] = 'Das neue Kennwort muss sich vom bisherigen unterscheiden.';
            }
            if ($fehler === []) {
                $upd = $pdo->prepare('UPDATE benutzer_login SET passwort_hash = ? WHERE benutzer_id = ?');
                $upd->execute([password_hash($neu, PASSWORD_DEFAULT), $benutzer['id']]);
                session_regenerate_id(true);
                merke('ok', 'Dein Kennwort wurde geändert.');
                weiterleiten('profil.php');
            }
        } catch (Throwable $e) {
            $fehler[] = 'Technischer Fehler: ' . $e->getMessage();
        }
    }
}

seite_kopf('Mein Profil', $benutzer);
?>
<div class="seitenkopf">
    <div>
        <h1>Mein Profil</h1>
    </div>
</div>

<div class="zwei-spalten">
    <section class="karte">
        <h2>Angaben</h2>
        <dl class="eigenschaften">
            <dt>Name</dt><dd><?= h($benutzer['name']) ?></dd>
            <dt>Benutzername</dt><dd><code><?= h($benutzer['benutzername']) ?></code></dd>
            <dt>Rolle</dt><dd><?= h($benutzer['rolle']) ?></dd>
            <dt>Datenbankkonto</dt><dd><code><?= h($benutzer['db_konto']) ?></code></dd>
            <dt>Letzte Anmeldung</dt><dd><?= h(datum($letzter === false || $letzter === null ? null : (string) $letzter)) ?></dd>
        </dl>
        <p class="klein">Mit diesem Datenbankkonto liest und ändert die Anwendung alles für Dich. Was Dein Konto nicht darf, geht auch hier nicht.</p>
    </section>

    <section class="karte">
        <h2>Kennwort ändern</h2>
        <?php if ($fehler !== []): ?>
            <div class="meldung nein" role="alert">
                <ul><?php foreach ($fehler as $f): ?><li><?= h($f) ?></li><?php endforeach; ?></ul>
            </div>
        <?php endif; ?>
        <form method="post" action="profil.php">
            <?= csrf_feld() ?>
            <label for="alt">Bisheriges Kennwort</label>
            <input type="password" name="alt" id="alt" autocomplete="current-password" required>
            <label for="neu">Neues Kennwort <span class="klein">(mindestens 8 Zeichen)</span></label>
            <input type="password" name="neu" id="neu" autocomplete="new-password" minlength="8" required>
            <label for="wieder">Neues Kennwort wiederholen</label>
            <input type="password" name="wieder" id="wieder" autocomplete="new-password" minlength="8" required>
            <div class="zeile"><button type="submit" class="knopf">Kennwort ändern</button></div>
        </form>
    </section>
</div>
<?php seite_fuss(); ?>
