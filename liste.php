<?php
declare(strict_types=1);
require __DIR__ . '/db.php';
require __DIR__ . '/aktionen.php';

/**
 * Ticketliste je Rolle (Tag 3) mit der Aktion "Übernehmen" für die Entwicklung (Tag 4)
 * und dem Link zum Verlauf eines Tickets (Tag 5).
 * Aufruf: http://localhost/TicketSystem/liste.php  (Benutzer oben auswählen)
 *
 * Ablauf:
 * 1. Die Benutzerliste holen wir mit der Verwaltungsverbindung (db()), das ist unsere "Anmeldung" ohne Passwort.
 * 2. Mit dem Datenbankkonto des gewählten Benutzers (db_konto) öffnen wir eine zweite Verbindung.
 * 3. Über diese Verbindung lesen wir nur die View der Rolle. Alles Weitere regelt die Datenbank.
 */

// Welche View gehört zu welcher Rolle? Die Namen stehen fest im Programm, nie aus der Adresszeile.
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
$ergebnis = null;   // Ergebnis einer Aktion: ['ok' => bool, 'meldung' => string]

try {
    $alle = db()->query('SELECT id, name, rolle, db_konto FROM benutzer ORDER BY id')->fetchAll();

    $gewaehlt = (int) ($_GET['benutzer'] ?? 0);
    foreach ($alle as $b) {
        if ((int) $b['id'] === $gewaehlt) {
            $benutzer = $b;
        }
    }

    // Tag 4, Aufgabe 4: Wurde die Seite mit POST aufgerufen (Klick auf "Übernehmen"), dann rufe
    // ticket_uebernehmen() auf. Sie braucht die Verbindung db(), die Ticketnummer ($_POST['ticket'])
    // und die Id des gewählten Benutzers. Das Ergebnis speicherst Du in $ergebnis.
    // Mache das, bevor die Liste gelesen wird, damit sie den neuen Stand zeigt.
    if ($benutzer !== null && $_SERVER['REQUEST_METHOD'] === 'POST') {
        $ergebnis = ticket_uebernehmen(db(), (int) ($_POST['ticket'] ?? 0), (int) $benutzer['id']);
    }

    if ($benutzer !== null) {
        $view   = $viewJeRolle[$benutzer['rolle']];
        $konto  = db_konto($benutzer['db_konto']);
        $gesamt = (int) $konto->query("SELECT COUNT(*) FROM $view")->fetchColumn();
        $zeilen = $konto->query("SELECT * FROM $view ORDER BY ticket_nr DESC LIMIT 50")->fetchAll();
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
        .fehler { background: #fdecea; border: 1px solid #f5b5ae; padding: .6rem .8rem; margin-top: 1rem; }
        .hinweis { color: #555; }
        .meldung { padding: .6rem .8rem; margin-top: 1rem; border: 1px solid; }
        .meldung.ok { background: #e8f5e9; border-color: #a5d6a7; }
        .meldung.nein { background: #fdecea; border-color: #f5b5ae; }
        form.aktion { margin: 0; }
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
    <?php if ($ergebnis !== null): ?>
        <p class="meldung <?= $ergebnis['ok'] ? 'ok' : 'nein' ?>"><?= h($ergebnis['meldung']) ?></p>
    <?php endif; ?>
    <?php if (count($zeilen) === 0): ?>
        <p>Keine Tickets.</p>
    <?php else: ?>
        <table>
            <tr>
                <?php foreach (array_keys($zeilen[0]) as $spalte): ?>
                    <th><?= h($spalte) ?></th>
                <?php endforeach; ?>
                <?php if ($benutzer['rolle'] === 'Entwicklung'): ?><th>Aktion</th><?php endif; ?>
                <th>Verlauf</th>
            </tr>
            <?php foreach ($zeilen as $zeile): ?>
                <tr>
                    <?php foreach ($zeile as $wert): ?>
                        <td><?= h($wert === null ? '' : (string) $wert) ?></td>
                    <?php endforeach; ?>
                    <?php if ($benutzer['rolle'] === 'Entwicklung'): ?>
                        <td>
                            <?php // Tag 4, Aufgabe 5: Zeige den Knopf nur, wenn das Ticket den Status "Bestätigt" hat und noch keinen Bearbeiter. ?>
                            <?php if ($zeile['status'] === 'Bestätigt' && $zeile['bearbeiter'] === null): ?>
                                <form class="aktion" method="post" action="liste.php?benutzer=<?= (int) $benutzer['id'] ?>">
                                    <input type="hidden" name="ticket" value="<?= (int) $zeile['ticket_nr'] ?>">
                                    <button type="submit">Übernehmen</button>
                                </form>
                            <?php endif; ?>
                        </td>
                    <?php endif; ?>
                    <td>
                        <?php // AUFGABE 9 (Tag 5): Link zur Verlaufsseite mit der Ticketnummer und der gewählten Person.   Richtzeit: 10 Minuten ?>
                        <?php // Der Link soll so aussehen: verlauf.php?ticket=NUMMER&benutzer=ID. Tipp: wie der Knopf (Formular) oben, aber ein einfacher Link <a href="..."> mit dem Text "Verlauf". ?>
                        <?php // Die Nummer steht in $zeile['ticket_nr'], die Person in $benutzer['id']. Schreibe (int) davor und im HTML &amp; statt &. ?>
                        <?php // Prüfen: liste.php?benutzer=6 öffnen. Jede Zeile hat einen Link "Verlauf". Ein Klick bei Ticket 6 zeigt den Verlauf. ?>
                    </td>
                </tr>
            <?php endforeach; ?>
        </table>
    <?php endif; ?>
<?php endif; ?>
</body>
</html>
