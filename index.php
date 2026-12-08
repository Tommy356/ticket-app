<?php
declare(strict_types=1);
require __DIR__ . '/db.php';

// Startseite der Ticket-App
// Oben: kurze Übersicht und Ticketliste. Unten: Setup-Prüfung wie bisher.
// Die Seite liest nur aus der Datenbank, sie ändert nichts.

// ---------- Setup-Prüfung ----------
$tabellen = ['benutzer', 'projekt', 'ticket', 'kommentar', 'testfall'];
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

// Die Übersicht zeigen wir nur, wenn alle Tabellen da sind.
$alleDa = $fehler === null && !in_array(null, $zeilen, true);

// ---------- Daten für die Übersicht ----------
$offenBedingung = "t.status NOT IN ('Geschlossen', 'Abgelehnt')";

$zahlen = [];
$statusListe = [];
$projekte = [];
$tickets = [];
$kunden = [];
$ticket = null;
$kommentare = [];

// Filter aus der Adresse, z. B. index.php?projekt=1&status=Neu
$filterProjekt = (int) ($_GET['projekt'] ?? 0);
$filterStatus = is_string($_GET['status'] ?? null) ? $_GET['status'] : '';
$nurOffen = isset($_GET['offen']);
$ticketId = (int) ($_GET['id'] ?? 0);

if ($alleDa) {
    // Kennzahlen
    $zahlen = $pdo->query(
        "SELECT COUNT(*) AS gesamt,
                SUM($offenBedingung) AS offen,
                SUM($offenBedingung AND t.bearbeiter_id IS NULL) AS ohne_bearbeiter
         FROM ticket t"
    )->fetch();

    // Tickets je Status
    $statusListe = $pdo->query(
        "SELECT status, COUNT(*) AS anzahl FROM ticket GROUP BY status ORDER BY anzahl DESC"
    )->fetchAll();

    // Projekte für das Auswahlfeld
    $projekte = $pdo->query("SELECT id, name FROM projekt ORDER BY name")->fetchAll();

    // Ticketliste mit Filter
    $where = [];
    $werte = [];
    if ($filterProjekt > 0) {
        $where[] = 't.projekt_id = :projekt';
        $werte[':projekt'] = $filterProjekt;
    }
    if ($filterStatus !== '') {
        $where[] = 't.status = :status';
        $werte[':status'] = $filterStatus;
    }
    if ($nurOffen) {
        $where[] = $offenBedingung;
    }
    $sql = "SELECT t.id, t.titel, p.name AS projekt, t.status, t.schweregrad,
                   e.name AS ersteller, b.name AS bearbeiter
            FROM ticket t
            JOIN projekt p ON p.id = t.projekt_id
            JOIN benutzer e ON e.id = t.ersteller_id
            LEFT JOIN benutzer b ON b.id = t.bearbeiter_id";
    if ($where) {
        $sql .= ' WHERE ' . implode(' AND ', $where);
    }
    $sql .= ' ORDER BY t.id DESC LIMIT 50';
    $stmt = $pdo->prepare($sql);
    $stmt->execute($werte);
    $tickets = $stmt->fetchAll();

    // Wie viele Tickets passen insgesamt zum Filter? (Liste zeigt höchstens 50)
    $stmt = $pdo->prepare('SELECT COUNT(*) FROM ticket t' . ($where ? ' WHERE ' . implode(' AND ', $where) : ''));
    $stmt->execute($werte);
    $treffer = (int) $stmt->fetchColumn();

    // Kunden für die Report-Links
    $kunden = $pdo->query("SELECT id, name FROM benutzer WHERE rolle = 'Kunde' ORDER BY id")->fetchAll();

    // Ein einzelnes Ticket mit Kommentaren, z. B. index.php?id=10
    if ($ticketId > 0) {
        $stmt = $pdo->prepare(
            "SELECT t.*, p.name AS projekt, e.name AS ersteller, b.name AS bearbeiter
             FROM ticket t
             JOIN projekt p ON p.id = t.projekt_id
             JOIN benutzer e ON e.id = t.ersteller_id
             LEFT JOIN benutzer b ON b.id = t.bearbeiter_id
             WHERE t.id = :id"
        );
        $stmt->execute([':id' => $ticketId]);
        $ticket = $stmt->fetch() ?: null;

        $stmt = $pdo->prepare(
            "SELECT k.text, k.intern, k.erstellt_am, b.name
             FROM kommentar k
             JOIN benutzer b ON b.id = k.benutzer_id
             WHERE k.ticket_id = :id
             ORDER BY k.erstellt_am"
        );
        $stmt->execute([':id' => $ticketId]);
        $kommentare = $stmt->fetchAll();
    }
}
?>
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="utf-8">
    <title>Ticket-App</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 0; background: #f2f2f2; color: #222; }
        header { background: #2f3e55; color: #fff; padding: 14px 24px; }
        header h1 { margin: 0; font-size: 1.3rem; }
        header a { color: #fff; margin-right: 16px; }
        main { max-width: 1050px; margin: 20px auto; padding: 0 16px; }
        .box { background: #fff; border: 1px solid #ccc; padding: 12px 18px; margin-bottom: 20px; }
        h2 { font-size: 1.1rem; margin: 6px 0 12px; }
        table { border-collapse: collapse; width: 100%; }
        th, td { border: 1px solid #ccc; padding: .4rem .6rem; text-align: left; vertical-align: top; }
        th { background: #f2f2f2; }
        .zahlen { display: flex; gap: 14px; margin-bottom: 20px; }
        .zahlen div { flex: 1; background: #fff; border: 1px solid #ccc; padding: 10px 14px; }
        .zahlen b { display: block; font-size: 1.6rem; }
        .nebeneinander { display: flex; gap: 20px; }
        .nebeneinander .box { flex: 1; }
        .ok { color: #1a7f37; font-weight: bold; }
        .fehlt { color: #b42318; font-weight: bold; }
        .grau { color: #777; }
        .intern { background: #f3f3f3; }
        .hinweis { background: #fff8e1; border: 1px solid #f0d58c; padding: .6rem .8rem; }
        form { margin-bottom: 12px; }
        select, button { padding: 4px 6px; }
    </style>
</head>
<body>

<header>
    <h1>Ticket-App</h1>
    <a href="#tickets">Tickets</a>
    <a href="#reports">Kundenreports</a>
    <a href="#setup">Setup-Prüfung</a>
</header>

<main>

<?php if ($alleDa): ?>

    <!-- Kennzahlen -->
    <div class="zahlen">
        <div>Tickets gesamt <b><?= (int) $zahlen['gesamt'] ?></b></div>
        <div>Offen <b><?= (int) $zahlen['offen'] ?></b></div>
        <div>Offen ohne Bearbeiter <b><?= (int) $zahlen['ohne_bearbeiter'] ?></b></div>
        <div>Kommentare <b><?= $zeilen['kommentar'] ?></b></div>
        <div>Testfälle <b><?= $zeilen['testfall'] ?></b></div>
    </div>

    <?php if ($ticketId > 0): ?>
        <!-- Ein Ticket im Detail -->
        <div class="box">
            <?php if ($ticket === null): ?>
                <p>Ticket Nr. <?= $ticketId ?> gibt es nicht.</p>
            <?php else: ?>
                <h2>Ticket <?= (int) $ticket['id'] ?>: <?= h($ticket['titel']) ?></h2>
                <p>
                    Projekt: <?= h($ticket['projekt']) ?> |
                    Typ: <?= h($ticket['typ']) ?> |
                    Schweregrad: <?= h($ticket['schweregrad']) ?> |
                    Status: <?= h($ticket['status']) ?><br>
                    Erstellt von <?= h($ticket['ersteller']) ?> am <?= date('d.m.Y', strtotime($ticket['erstellt_am'])) ?> |
                    Bearbeiter: <?= $ticket['bearbeiter'] !== null ? h($ticket['bearbeiter']) : '<span class="grau">keiner</span>' ?>
                </p>
                <p><b>Beschreibung:</b> <?= h($ticket['beschreibung']) ?></p>

                <b>Kommentare (<?= count($kommentare) ?>)</b>
                <?php if ($kommentare): ?>
                    <table>
                        <tr><th>Von</th><th>Datum</th><th>Text</th></tr>
                        <?php foreach ($kommentare as $k): ?>
                            <tr<?= $k['intern'] ? ' class="intern"' : '' ?>>
                                <td><?= h($k['name']) ?><?= $k['intern'] ? ' <span class="grau">(intern)</span>' : '' ?></td>
                                <td><?= date('d.m.Y H:i', strtotime($k['erstellt_am'])) ?></td>
                                <td><?= h($k['text']) ?></td>
                            </tr>
                        <?php endforeach; ?>
                    </table>
                <?php else: ?>
                    <p class="grau">Keine Kommentare.</p>
                <?php endif; ?>
            <?php endif; ?>
            <p><a href="index.php">Schließen</a></p>
        </div>
    <?php endif; ?>

    <div class="nebeneinander">
        <!-- Tickets je Status -->
        <div class="box">
            <h2>Tickets je Status</h2>
            <table>
                <tr><th>Status</th><th>Anzahl</th></tr>
                <?php foreach ($statusListe as $s): ?>
                    <tr>
                        <td><a href="?status=<?= urlencode($s['status']) ?>#tickets"><?= h($s['status']) ?></a></td>
                        <td><?= (int) $s['anzahl'] ?></td>
                    </tr>
                <?php endforeach; ?>
            </table>
        </div>

        <!-- Kundenreports -->
        <div class="box" id="reports">
            <h2>Kundenreports (CSV)</h2>
            <ul>
                <?php foreach ($kunden as $k): ?>
                    <li><a href="kundenreport.php?kunde=<?= (int) $k['id'] ?>"><?= h($k['name']) ?></a></li>
                <?php endforeach; ?>
            </ul>
            <p class="hinweis">Achtung: Der Report geht noch ohne Anmeldung.</p>
        </div>
    </div>

    <!-- Ticketliste -->
    <div class="box" id="tickets">
        <h2>Tickets</h2>
        <form method="get" action="index.php#tickets">
            Projekt:
            <select name="projekt">
                <option value="0">alle</option>
                <?php foreach ($projekte as $p): ?>
                    <option value="<?= (int) $p['id'] ?>"<?= $filterProjekt === (int) $p['id'] ? ' selected' : '' ?>><?= h($p['name']) ?></option>
                <?php endforeach; ?>
            </select>
            Status:
            <select name="status">
                <option value="">alle</option>
                <?php foreach ($statusListe as $s): ?>
                    <option<?= $filterStatus === $s['status'] ? ' selected' : '' ?>><?= h($s['status']) ?></option>
                <?php endforeach; ?>
            </select>
            <label><input type="checkbox" name="offen"<?= $nurOffen ? ' checked' : '' ?>> nur offene</label>
            <button type="submit">Anzeigen</button>
            <a href="index.php#tickets">zurücksetzen</a>
        </form>

        <p class="grau"><?= $treffer ?> Tickets gefunden<?= $treffer > 50 ? ', die neuesten 50 werden angezeigt' : '' ?>.</p>

        <table>
            <tr><th>Nr.</th><th>Titel</th><th>Projekt</th><th>Status</th><th>Schweregrad</th><th>Erstellt von</th><th>Bearbeiter</th></tr>
            <?php foreach ($tickets as $t): ?>
                <tr>
                    <td><?= (int) $t['id'] ?></td>
                    <td><a href="?id=<?= (int) $t['id'] ?>"><?= h($t['titel']) ?></a></td>
                    <td><?= h($t['projekt']) ?></td>
                    <td><?= h($t['status']) ?></td>
                    <td><?= h($t['schweregrad']) ?></td>
                    <td><?= h($t['ersteller']) ?></td>
                    <td><?= $t['bearbeiter'] !== null ? h($t['bearbeiter']) : '<span class="grau">–</span>' ?></td>
                </tr>
            <?php endforeach; ?>
        </table>
    </div>

<?php endif; ?>

    <!-- Setup-Prüfung (wie bisher) -->
    <div class="box" id="setup">
        <h2>Setup-Prüfung</h2>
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
            <?php if (in_array(null, $zeilen, true)): ?>
                <p class="hinweis">Mindestens eine Tabelle fehlt noch. Ergänze sie in <code>sql/reset.sql</code> und führe die Datei erneut aus.</p>
            <?php endif; ?>
        <?php endif; ?>
    </div>

</main>
</body>
</html>
