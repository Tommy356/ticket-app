<?php
declare(strict_types=1);
require __DIR__ . '/db.php';

/**
 * Vorführung SQL-Injection (Tag 7), nur auf dem eigenen Rechner (localhost). Suche nach Titelwort, UNSICHER (Text im SQL)
 * und SICHER (Platzhalter): http://localhost/TicketSystem/demo_injection.php?modus=unsicher&suche=Login
 * Verbindung: u_support. Rechte begrenzen den Schaden, ersetzen aber nicht die Platzhalter.
 * Baue so eine unsichere Abfrage niemals in ein echtes Programm ein.
 */

$lokal = in_array($_SERVER['REMOTE_ADDR'] ?? '', ['127.0.0.1', '::1'], true);
$modus = ($_GET['modus'] ?? 'unsicher') === 'sicher' ? 'sicher' : 'unsicher';
$suche = (string) ($_GET['suche'] ?? '');
$sql   = '';
$zeilen = [];
$fehler = null;

if ($lokal && isset($_GET['suche'])) {
    try {
        $pdo = db_konto('u_support');
        if ($modus === 'unsicher') {
            // UNSICHER: Der Suchtext landet unverändert im SQL. Das ist der Fehler.
            $sql = "SELECT ticket_nr, titel, status FROM v_support_tickets WHERE titel LIKE '%" . $suche . "%' ORDER BY ticket_nr LIMIT 20";
            $zeilen = $pdo->query($sql)->fetchAll();
        } else {
            // SICHER: Das SQL steht fest, der Suchtext reist getrennt als Wert.
            $sql = 'SELECT ticket_nr, titel, status FROM v_support_tickets WHERE titel LIKE ? ORDER BY ticket_nr LIMIT 20';
            $st = $pdo->prepare($sql);
            $st->execute(['%' . $suche . '%']);
            $zeilen = $st->fetchAll();
        }
    } catch (Throwable $e) {
        $fehler = $e->getMessage();
    }
}
?>
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="utf-8">
    <title>Ticket-App – Vorführung SQL-Injection</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 2rem; color: #222; max-width: 60rem; }
        h1 { font-size: 1.4rem; }
        table { border-collapse: collapse; margin-top: 1rem; }
        th, td { border: 1px solid #ccc; padding: .3rem .6rem; text-align: left; font-size: .9rem; }
        th { background: #f2f2f2; }
        pre { background: #f1f3f5; padding: .6rem .8rem; white-space: pre-wrap; word-break: break-all; }
        .fehler { background: #fdecea; border: 1px solid #f5b5ae; padding: .6rem .8rem; margin-top: 1rem; }
        .warn { background: #fff8e1; border: 1px solid #f0d58c; padding: .6rem .8rem; }
        input[type=text] { width: 28rem; }
    </style>
</head>
<body>
<h1>Vorführung SQL-Injection</h1>
<?php if (!$lokal): ?>
    <p class="fehler">Diese Seite läuft nur auf dem eigenen Rechner (localhost).</p>
<?php else: ?>
    <p class="warn">Nur zur Vorführung. Der Modus „unsicher“ zeigt einen Fehler, den man nie in ein Programm einbauen darf.</p>
    <form method="get">
        <label>Modus:
            <select name="modus">
                <option value="unsicher"<?= $modus === 'unsicher' ? ' selected' : '' ?>>unsicher (Text ins SQL geklebt)</option>
                <option value="sicher"<?= $modus === 'sicher' ? ' selected' : '' ?>>sicher (Platzhalter)</option>
            </select>
        </label>
        <label>Suchtext: <input type="text" name="suche" value="<?= h($suche) ?>"></label>
        <button type="submit">Suchen</button>
    </form>
    <?php if ($sql !== ''): ?>
        <p>Gebautes SQL:</p>
        <pre><?= h($sql) ?></pre>
        <?php if ($modus === 'sicher'): ?><p>Der Suchtext (<code><?= h('%' . $suche . '%') ?></code>) wird getrennt als Wert übergeben.</p><?php endif; ?>
    <?php endif; ?>
    <?php if ($fehler !== null): ?>
        <p class="fehler"><?= h($fehler) ?></p>
    <?php elseif ($sql !== ''): ?>
        <p><?= count($zeilen) ?> Zeile(n):</p>
        <?php if ($zeilen !== []): ?>
            <table>
                <tr><?php foreach (array_keys($zeilen[0]) as $s): ?><th><?= h((string) $s) ?></th><?php endforeach; ?></tr>
                <?php foreach ($zeilen as $z): ?>
                    <tr><?php foreach ($z as $w): ?><td><?= h($w === null ? '' : (string) $w) ?></td><?php endforeach; ?></tr>
                <?php endforeach; ?>
            </table>
        <?php endif; ?>
    <?php endif; ?>
<?php endif; ?>
</body>
</html>
