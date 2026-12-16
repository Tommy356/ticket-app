<?php
declare(strict_types=1);
require __DIR__ . '/db.php';

/**
 * Übungen A bis E zu Prepared Statements (freiwillig, Tag 7). Aufruf: http://localhost/TicketSystem/uebung_prepared.php
 * Schreibe die fünf Funktionen. Die Seite prüft sie selbst (✓ richtig, ✗ falsch, offen).
 * Werte von außen kommen nie in den SQL-Text, sondern in Platzhalter: prepare('... WHERE id = ?') und execute([$wert]).
 */

// ÜBUNG A: Zeile (id, titel, status) des Tickets $nr, oder null. Tipp: fetch() liefert false, wenn es nichts gibt.
function uebung_a(PDO $pdo, int $nr): array|string|null
{
    $st = $pdo->prepare('SELECT id, titel, status FROM ticket WHERE id = ?');
    $st->execute([$nr]);
    return $st->fetch() ?: null;
}

// ÜBUNG B: Anzahl der Tickets mit Status $status und Schweregrad $schweregrad (benannte Platzhalter :status, :schweregrad).
function uebung_b(PDO $pdo, string $status, string $schweregrad): int|string
{
    $st = $pdo->prepare('SELECT COUNT(*) FROM ticket WHERE status = :status AND schweregrad = :schweregrad');
    $st->execute(['status' => $status, 'schweregrad' => $schweregrad]);
    return (int) $st->fetchColumn();
}

// ÜBUNG C: Ticketnummern (Liste, aufsteigend), deren Titel $suchtext enthält. Das % gehört in den Wert: '%' . $suchtext . '%'
function uebung_c(PDO $pdo, string $suchtext): array|string
{
    $st = $pdo->prepare('SELECT id FROM ticket WHERE titel LIKE ? ORDER BY id');
    $st->execute(['%' . $suchtext . '%']);
    return array_map('intval', $st->fetchAll(PDO::FETCH_COLUMN));
}

// ÜBUNG D: Die ersten 3 Ticketnummern, sortiert nach $sortierung: 'id_auf' (id ASC), 'id_ab' (id DESC), 'titel' (titel ASC, id ASC).
// Jeder andere Wert fällt auf 'id_ab' zurück. ORDER BY ? geht nicht: Allowlist (Array Schlüssel => SQL-Text) statt Platzhalter.
function uebung_d(PDO $pdo, string $sortierung): array|string
{
    $erlaubt = [
        'id_auf' => 'id ASC',
        'id_ab'  => 'id DESC',
        'titel'  => 'titel ASC, id ASC',
    ];
    $order = $erlaubt[$sortierung] ?? $erlaubt['id_ab'];    // unbekannter Schlüssel: Standard
    $zeilen = $pdo->query('SELECT id FROM ticket ORDER BY ' . $order . ' LIMIT 3')->fetchAll(PDO::FETCH_COLUMN);
    return array_map('intval', $zeilen);
}

// ÜBUNG E: $text in uebung_notiz (id, text) speichern (INSERT mit Platzhalter), Rückgabe ['id' => lastInsertId() als Zahl, 'html' => h($text)].
function uebung_e(PDO $pdo, string $text): array|string
{
    $st = $pdo->prepare('INSERT INTO uebung_notiz (text) VALUES (?)');
    $st->execute([$text]);
    return ['id' => (int) $pdo->lastInsertId(), 'html' => h($text)];
}

// Ab hier: die Prüfung. Nichts ändern.
$ergebnisse = [];
$fehlerSeite = null;

/** Führt eine Übung aus und vergleicht mit dem erwarteten Wert. */
function pruefe(string $titel, callable $fn, mixed $erwartet): array
{
    try {
        $ist = $fn();
    } catch (Throwable $e) {
        return [$titel, 'x', $erwartet, 'Fehler: ' . $e->getMessage()];
    }
    if ($ist === 'offen') {
        return [$titel, 'offen', $erwartet, $ist];
    }
    return [$titel, $ist === $erwartet ? 'ok' : 'x', $erwartet, $ist];
}

try {
    $pdo = db();
    $pdo->exec('CREATE TABLE IF NOT EXISTS uebung_notiz (id INT AUTO_INCREMENT PRIMARY KEY, text VARCHAR(500) NOT NULL) CHARACTER SET utf8mb4');

    // Erwartete Werte: mit festen Abfragen berechnet.
    $nr = (int) $pdo->query('SELECT id FROM ticket ORDER BY id LIMIT 1 OFFSET 6')->fetchColumn();
    $erwA = $pdo->query("SELECT id, titel, status FROM ticket WHERE id = $nr")->fetch();
    $erwB = (int) $pdo->query("SELECT COUNT(*) FROM ticket WHERE status = 'Neu' AND schweregrad = 'hoch'")->fetchColumn();
    $erwC = array_map('intval', $pdo->query("SELECT id FROM ticket WHERE titel LIKE '%Login%' ORDER BY id")->fetchAll(PDO::FETCH_COLUMN));
    $erwD1 = array_map('intval', $pdo->query('SELECT id FROM ticket ORDER BY id ASC LIMIT 3')->fetchAll(PDO::FETCH_COLUMN));
    $erwD2 = array_map('intval', $pdo->query('SELECT id FROM ticket ORDER BY titel ASC, id ASC LIMIT 3')->fetchAll(PDO::FETCH_COLUMN));
    $erwD3 = array_map('intval', $pdo->query('SELECT id FROM ticket ORDER BY id DESC LIMIT 3')->fetchAll(PDO::FETCH_COLUMN));
    $boese = "<script>alert('x')</script> & \"Anführungszeichen\"";
    $gefahr = "' OR '1'='1";

    $ergebnisse[] = pruefe("A1  Ticket $nr lesen", fn() => uebung_a($pdo, $nr), $erwA);
    $ergebnisse[] = pruefe('A2  Ticket 999999 gibt es nicht (null)', fn() => uebung_a($pdo, 999999), null);
    $ergebnisse[] = pruefe('B   Status Neu und Schweregrad hoch zählen', fn() => uebung_b($pdo, 'Neu', 'hoch'), $erwB);
    $ergebnisse[] = pruefe('C1  Suche nach "Login"', fn() => uebung_c($pdo, 'Login'), $erwC);
    $ergebnisse[] = pruefe("C2  Suche nach  $gefahr  findet nichts", fn() => uebung_c($pdo, $gefahr), []);
    $ergebnisse[] = pruefe('D1  Sortierung id_auf', fn() => uebung_d($pdo, 'id_auf'), $erwD1);
    $ergebnisse[] = pruefe('D2  Sortierung titel', fn() => uebung_d($pdo, 'titel'), $erwD2);
    $ergebnisse[] = pruefe('D3  Unbekannte Sortierung fällt auf id_ab zurück', fn() => uebung_d($pdo, 'id; DROP TABLE ticket'), $erwD3);

    $e = pruefe('E1  Speichern und lastInsertId', function () use ($pdo, $boese) {
        $r = uebung_e($pdo, $boese);
        if (!is_array($r)) {
            return $r;
        }
        $st = $pdo->prepare('SELECT text FROM uebung_notiz WHERE id = ?');
        $st->execute([$r['id'] ?? 0]);
        return $st->fetchColumn() === $boese ? 'gespeichert' : 'Text weicht ab oder id falsch';
    }, 'gespeichert');
    $ergebnisse[] = $e;
    $ergebnisse[] = pruefe('E2  Ausgabe mit h() geschützt', function () use ($pdo, $boese) {
        $r = uebung_e($pdo, $boese);
        return is_array($r) ? ($r['html'] ?? null) : $r;
    }, h($boese));
} catch (Throwable $e) {
    $fehlerSeite = $e->getMessage();
}
?>
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="utf-8">
    <title>Ticket-App – Übungen Prepared Statements</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 2rem; color: #222; max-width: 60rem; }
        h1 { font-size: 1.4rem; }
        table { border-collapse: collapse; width: 100%; }
        th, td { border: 1px solid #ccc; padding: .3rem .6rem; text-align: left; font-size: .9rem; vertical-align: top; }
        th { background: #f2f2f2; }
        .ok { color: #1a7f37; font-weight: bold; }
        .x { color: #b42318; font-weight: bold; }
        .offen { color: #8a6d00; font-weight: bold; }
        code { background: #f1f3f5; padding: 0 .2rem; }
        .fehler { background: #fdecea; border: 1px solid #f5b5ae; padding: .6rem .8rem; }
    </style>
</head>
<body>
<h1>Übungen Prepared Statements (A bis E)</h1>
<?php if ($fehlerSeite !== null): ?>
    <p class="fehler"><?= h($fehlerSeite) ?></p>
<?php else: ?>
    <p>Funktionen in <code>uebung_prepared.php</code> schreiben, speichern, Seite neu laden.</p>
    <table>
        <tr><th>Prüfung</th><th>Ergebnis</th><th>Erwartet</th><th>Dein Ergebnis</th></tr>
        <?php foreach ($ergebnisse as [$titel, $status, $erwartet, $ist]): ?>
            <tr>
                <td><?= h($titel) ?></td>
                <td class="<?= h($status) ?>"><?= $status === 'ok' ? '✓ richtig' : ($status === 'offen' ? 'offen' : '✗ falsch') ?></td>
                <td><code><?= h(json_encode($erwartet, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES)) ?></code></td>
                <td><?= $status === 'ok' ? '' : '<code>' . h(is_string($ist) ? $ist : json_encode($ist, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES)) . '</code>' ?></td>
            </tr>
        <?php endforeach; ?>
    </table>
<?php endif; ?>
</body>
</html>
