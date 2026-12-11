<?php
declare(strict_types=1);
require __DIR__ . '/db.php';

/**
 * Verlauf eines Tickets: alle Statuswechsel mit Person und Zeitpunkt (Tag 5, Anforderung F-07).
 * Aufruf: http://localhost/TicketSystem/verlauf.php?ticket=6&benutzer=6
 * Den Link dazu baust Du in liste.php (AUFGABE 9, Tag 5).
 *
 * Ablauf wie in liste.php:
 * 1. Mit der Verwaltungsverbindung (db()) suchen wir die gewählte Person. Das ist unsere "Anmeldung" ohne Passwort.
 * 2. Mit dem Datenbankkonto dieser Person öffnen wir eine zweite Verbindung.
 * 3. Über diese Verbindung lesen wir nur die View v_verlauf. Wer welche Zeilen sehen darf, entscheidet die View.
 */

$fehler    = null;
$benutzer  = null;
$ticketNr  = (int) ($_GET['ticket'] ?? 0);
$zeilen    = [];

try {
    $st = db()->prepare('SELECT id, name, rolle, db_konto FROM benutzer WHERE id = ?');
    $st->execute([(int) ($_GET['benutzer'] ?? 0)]);
    $benutzer = $st->fetch() ?: null;

    if ($benutzer !== null && $ticketNr > 0) {
        $konto = db_konto($benutzer['db_konto']);

        // AUFGABE 8 (Tag 5): Lies den Verlauf des Tickets aus der View v_verlauf.   Richtzeit: 15 Minuten
        // Die Seite ist bis auf diese Abfrage fertig. $konto ist die Verbindung mit dem Datenbankkonto der gewählten
        // Person. Du liest NUR über die View, nie aus statushistorie: Die View entscheidet, welche Zeilen diese Person sieht.
        // Aufgabe: Schreibe eine Abfrage mit einem Platzhalter ? für die Ticketnummer ($ticketNr):
        //   - Spalten: zeitpunkt, alter_status, neuer_status, person
        //   - nur die Zeilen des Tickets: WHERE ticket_nr = ?
        //   - älteste Zeile zuerst: ORDER BY zeitpunkt, eintrag_nr
        //   Das Ergebnis speicherst Du in $zeilen.
        // ... hier Deine Abfrage. Tipp: $konto->prepare(...), execute([$ticketNr]), fetchAll() (wie in ticket_uebernehmen()).
        // Prüfen (erst nach Aufgabe 1 bis 7 und dem Übernehmen von Ticket 6):
        //   verlauf.php?ticket=6&benutzer=6  Paul Schmitt sieht die Zeile Bestätigt -> In Arbeit (Person Paul Schmitt)
        //   verlauf.php?ticket=6&benutzer=3  Sofia Klein hat das Ticket angelegt und sieht dieselbe Zeile
        //   verlauf.php?ticket=6&benutzer=1  Lena Brandt sieht "keinen Verlauf, den Du sehen darfst", denn Ticket 6 gehört
        //                                    einer anderen Person
        $st = $konto->prepare('SELECT eintrag_nr, titel, zeitpunkt, alter_status, neuer_status, person FROM v_verlauf WHERE ticket_nr = ? ORDER BY zeitpunkt, eintrag_nr');
        $st->execute([$ticketNr]);
        $zeilen = $st->fetchAll();
    }
} catch (Throwable $e) {
    $fehler = $e->getMessage();
}
?>
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="utf-8">
    <title>Ticket-App – Verlauf</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 2rem; color: #222; }
        h1 { font-size: 1.4rem; }
        table { border-collapse: collapse; margin-top: 1rem; }
        th, td { border: 1px solid #ccc; padding: .3rem .6rem; text-align: left; font-size: .9rem; }
        th { background: #f2f2f2; }
        .fehler { background: #fdecea; border: 1px solid #f5b5ae; padding: .6rem .8rem; margin-top: 1rem; }
        .hinweis { color: #555; }
    </style>
</head>
<body>
<h1>Ticket-App – Verlauf von Ticket <?= $ticketNr ?></h1>

<?php if ($fehler !== null): ?>
    <p class="fehler"><?= h($fehler) ?></p>
<?php elseif ($benutzer === null || $ticketNr <= 0): ?>
    <p class="hinweis">Diese Seite braucht eine Ticketnummer und eine Person, zum Beispiel <code>verlauf.php?ticket=6&amp;benutzer=6</code>.
        Am einfachsten kommst Du über den Link „Verlauf“ in der <a href="liste.php">Ticketliste</a>.</p>
<?php else: ?>
    <p class="hinweis">
        Angemeldet als <strong><?= h($benutzer['name']) ?></strong>, Rolle <?= h($benutzer['rolle']) ?>,
        Datenbankkonto <code><?= h($benutzer['db_konto']) ?></code>, Ansicht <code>v_verlauf</code>.
    </p>
    <?php if (count($zeilen) === 0): ?>
        <p>Für dieses Ticket gibt es keinen Verlauf, den Du sehen darfst. Entweder hat sich der Status noch nie geändert
            (Trigger schreiben nur ab dem Moment, in dem es sie gibt), oder das Ticket gehört einem anderen Kunden.</p>
    <?php else: ?>
        <p>Ticket <?= $ticketNr ?>: <strong><?= h($zeilen[0]['titel']) ?></strong></p>
        <table>
            <tr><th>Nr.</th><th>Zeitpunkt</th><th>Von</th><th>Nach</th><th>Person</th></tr>
            <?php foreach ($zeilen as $z): ?>
                <tr>
                    <td><?= (int) $z['eintrag_nr'] ?></td>
                    <td><?= h($z['zeitpunkt']) ?></td>
                    <td><?= h($z['alter_status'] ?? '(neu angelegt)') ?></td>
                    <td><?= h($z['neuer_status']) ?></td>
                    <td><?= h($z['person'] ?? 'unbekannt') ?></td>
                </tr>
            <?php endforeach; ?>
        </table>
    <?php endif; ?>
    <p><a href="liste.php?benutzer=<?= (int) $benutzer['id'] ?>">Zurück zur Ticketliste</a></p>
<?php endif; ?>
</body>
</html>
