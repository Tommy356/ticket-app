<?php
declare(strict_types=1);
require __DIR__ . '/db.php';

// Setup-Prüfung: Läuft die Verbindung? Gibt es die Tabellen? Sind Daten da?
$tabellen = ['benutzer', 'projekt', 'ticket', 'kommentar', 'testfall', 'statushistorie', 'audit_log'];
$fehler = null;
$zeilen = [];

try {
    $pdo = db();
    foreach ($tabellen as $t) {
        try {
            $zeilen[$t] = (int) $pdo->query("SELECT COUNT(*) FROM `$t`")->fetchColumn();
        } catch (PDOException $e) {
            $zeilen[$t] = null; // Tabelle fehlt
        }
    }
} catch (Throwable $e) {
    $fehler = $e->getMessage();
}
?>
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="utf-8">
    <title>Ticket-App – Setup-Prüfung</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 2rem; max-width: 40rem; color: #222; }
        h1 { font-size: 1.4rem; }
        table { border-collapse: collapse; width: 100%; }
        th, td { border: 1px solid #ccc; padding: .4rem .6rem; text-align: left; }
        th { background: #f2f2f2; }
        .ok { color: #1a7f37; font-weight: bold; }
        .fehlt { color: #b42318; font-weight: bold; }
        .hinweis { background: #fff8e1; border: 1px solid #f0d58c; padding: .6rem .8rem; margin-top: 1rem; }
    </style>
</head>
<body>
<h1>Ticket-App – Setup-Prüfung</h1>

<?php if ($fehler !== null): ?>
    <p class="fehlt">Keine Verbindung zur Datenbank.</p>
    <p class="hinweis"><?= h($fehler) ?></p>
    <p>Prüfe, ob MariaDB in XAMPP läuft und ob <code>config.php</code> stimmt. Führe danach <code>sql/reset.sql</code> aus.</p>
<?php else: ?>
    <p class="ok">Verbindung zur Datenbank „<?= h(config()['dbname']) ?>“ steht.</p>
    <table>
        <tr><th>Tabelle</th><th>Status</th><th>Zeilen</th></tr>
        <?php foreach ($zeilen as $name => $anzahl): ?>
            <tr>
                <td><?= h($name) ?></td>
                <?php if ($anzahl === null): ?>
                    <td class="fehlt">fehlt</td><td>–</td>
                <?php else: ?>
                    <td class="ok">vorhanden</td><td><?= $anzahl ?></td>
                <?php endif; ?>
            </tr>
        <?php endforeach; ?>
    </table>
    <p><a href="anmelden.php">Zur Anwendung (Anmeldung)</a> – ab Tag 10, nach <code>SOURCE sql/tag10_anwendung.sql;</code></p>
    <?php if (in_array(null, $zeilen, true)): ?>
        <p class="hinweis">Mindestens eine Tabelle fehlt noch. Ergänze sie in <code>sql/reset.sql</code> und führe die Datei erneut aus.</p>
    <?php endif; ?>
<?php endif; ?>
</body>
</html>
