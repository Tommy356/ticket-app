<?php
declare(strict_types=1);
require __DIR__ . '/db.php';

/**
- Ticketliste je Rolle (Tag 3).
- Aufruf: http://localhost/TicketSystem/liste.php  (Benutzer oben auswählen)
 *
- Ablauf:
- 1. Die Benutzerliste holen wir mit der Verwaltungsverbindung (db()), das ist unsere "Anmeldung" ohne Passwort.
- 2. Mit dem Datenbankkonto des gewählten Benutzers (db_konto) öffnen wir eine zweite Verbindung.
- 3. Über diese Verbindung lesen wir nur die View der Rolle. Alles Weitere regelt die Datenbank.
 */

// AUFGABE 1: Welche View gehört zu welcher Rolle? Die Namen stehen fest im Programm,
// nie aus der Adresszeile. Ergänze die drei fehlenden Zeilen (Kunde ist als Beispiel fertig).
// Der Administrator liest wie der Support die Ansicht v_support_tickets.
$viewJeRolle = [
    'Kunde'       => 'v_kunde_tickets',
    'Support'     => 'v_support_tickets',
    'Entwicklung' => 'v_entwicklung_tickets',
    'Admin'       => 'v_support_tickets',
];

$fehler   = null;
$alle     = [];
$benutzer = null;
$zeilen   = [];
$gesamt   = 0;

try {
    $alle = db()->query('SELECT id, name, rolle, db_konto FROM benutzer ORDER BY id')->fetchAll();

    $gewaehlt = (int) ($_GET['benutzer'] ?? 0);
    foreach ($alle as $b) {
        if ((int) $b['id'] === $gewaehlt) {
            $benutzer = $b;
        }
    }

    if ($benutzer !== null) {
        // AUFGABE 2: Öffne mit db_konto(...) eine Verbindung mit dem Datenbankkonto des Benutzers
        // und lies darüber die View seiner Rolle.
        //   - $view   : die View aus $viewJeRolle
        //   - $konto  : die Verbindung, die db_konto($benutzer['db_konto']) liefert
        //   - $gesamt : Zahl der Zeilen der View (SELECT COUNT(*) FROM <view>, mit fetchColumn())
        //   - $zeilen : die neuesten 50 Tickets (ORDER BY ticket_nr DESC LIMIT 50, mit fetchAll())
        // Tipp: Mit $konto->query("SELECT ... FROM $view ...") und den Funktionen aus kundenreport.php.
        $rolle = (string) ($benutzer['rolle'] ?? '');
        if (!isset($viewJeRolle[$rolle])) {
            throw new RuntimeException('Keine View für die Rolle "' . $rolle . '" hinterlegt.');
        }

        $view   = $viewJeRolle[$rolle];
        $dbKonto = (string) ($benutzer['db_konto'] ?? '');
        if ($dbKonto === '') {
            throw new RuntimeException('Für diesen Benutzer ist kein Datenbankkonto (db_konto) hinterlegt.');
        }

        $konto  = db_konto($dbKonto);
        $gesamt = (int) $konto->query("SELECT COUNT(*) FROM {$view}")->fetchColumn();
        $zeilen = $konto->query("SELECT * FROM {$view} ORDER BY ticket_nr DESC LIMIT 50")->fetchAll();
    }
} catch (Throwable $e) {
    $fehler = $e->getMessage();
}
?>
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="utf-8">
    <title>Ticket-App – Ticketliste</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 2rem; color: #222; }
        h1 { font-size: 1.4rem; }
        table { border-collapse: collapse; margin-top: 1rem; }
        th, td { border: 1px solid #ccc; padding: .3rem .6rem; text-align: left; font-size: .9rem; }
        th { background: #f2f2f2; }
        .fehler { background: #fdecea; border: 1px solid #f5b5ae; padding: .6rem .8rem; margin-top: .1rem; }
        .hinweis { color: #555; }
    </style>
</head>
<body>
<h1>Ticket-App – Ticketliste</h1>

<form method="get">
    <label for="benutzer">Benutzer:</label>
    <select name="benutzer" id="benutzer" onchange="this.form.submit()">
        <option value="0">– bitte wählen –</option>
        <?php foreach ($alle as $b): ?>
            <option value="<?= (int) $b['id'] ?>"<?= $benutzer !== null && (int) $b['id'] === (int) $benutzer['id'] ? ' selected' : '' ?>>
                <?= h($b['name']) ?> (<?= h($b['rolle']) ?>)
            </option>
        <?php endforeach; ?>
    </select>
    <noscript><button type="submit">Anzeigen</button></noscript>
</form>

<?php if ($fehler !== null): ?>
    <p class="fehler"><?= h($fehler) ?></p>
<?php elseif ($benutzer === null): ?>
    <p class="hinweis">Wähle oben einen Benutzer.</p>
<?php else: ?>
    <p class="hinweis">
        Angemeldet als <strong><?= h($benutzer['name']) ?></strong>, Rolle <?= h($benutzer['rolle']) ?>,
        Datenbankkonto <code><?= h($benutzer['db_konto']) ?></code>, Ansicht <code><?= h($viewJeRolle[$benutzer['rolle']] ?? '(noch nicht eingetragen)') ?></code>.
        Diese Ansicht enthält <strong><?= $gesamt ?></strong> Tickets, angezeigt werden höchstens die neuesten 50.
    </p>
    <?php if (count($zeilen) === 0): ?>
        <p>Keine Tickets.</p>
    <?php else: ?>
        <table>
            <tr>
                <?php foreach (array_keys($zeilen[0]) as $spalte): ?>
                    <th><?= h($spalte) ?></th>
                <?php endforeach; ?>
            </tr>
            <?php foreach ($zeilen as $zeile): ?>
                <tr>
                    <?php foreach ($zeile as $wert): ?>
                        <td><?= h($wert === null ? '' : (string) $wert) ?></td>
                    <?php endforeach; ?>
                </tr>
            <?php endforeach; ?>
        </table>
    <?php endif; ?>
<?php endif; ?>
</body>
</html>