<?php
declare(strict_types=1);

/**
 * Aktionen der Ticket-App, die Daten ändern (Tag 4, Tag 5, ab Tag 6 mit Stored Procedures).
 *
 * Ab Tag 6 steckt die Logik in der Datenbank: Die Procedures sp_ticket_uebernehmen und sp_status_wechsel
 * (sql/prozeduren.sql) prüfen Rolle und Workflow, öffnen die Transaktion, schreiben Status und Kommentar und
 * setzen @benutzer_id für die Trigger. PHP ruft sie nur noch mit CALL auf und zeigt die Meldung an.
 *
 * Die Zwischenlösung von Tag 4 und 5 (Verwaltungskonto root, Rollenprüfung im PHP-Code) ist damit beendet:
 * Die Funktionen bekommen jetzt die Verbindung des Kontos der Rolle (db_konto(...)). Dieses Konto darf
 * nicht direkt in ticket schreiben, aber die Procedure ausführen (GRANT EXECUTE, sql/rechte_procedures.sql).
 *
 * Fehler: Die Procedures melden Regelverstöße mit SIGNAL SQLSTATE '45000' und einem Text. PDO macht daraus eine
 * PDOException. $e->errorInfo[0] ist der SQLSTATE, $e->errorInfo[2] der Text der Datenbank.
 *
 * Die Zeichen "?" in den SQL-Befehlen sind Platzhalter (Prepared Statements, ausführlich an Tag 7).
 */

/**
 * Macht aus einer Ausnahme der Datenbank einen Text für die Oberfläche.
 * Eigene Regelverstöße der Procedures (SQLSTATE 45000) zeigen wir im Klartext, alles andere als Fehler.
 */
function fehlertext(PDOException $e): string
{
    $sqlstate = $e->errorInfo[0] ?? '';
    if ($sqlstate === '45000') {
        return (string) ($e->errorInfo[2] ?? $e->getMessage());
    }
    return 'Fehler: ' . $e->getMessage();
}

/**
 * Entwicklung übernimmt ein bestätigtes Ticket (Anforderung F-05).
 * Alle Prüfungen (Rolle, Status, frei?) und die Transaktion stehen in sp_ticket_uebernehmen.
 *
 * @return array{ok: bool, meldung: string}
 */
function ticket_uebernehmen(PDO $pdo, int $ticketNr, int $benutzerId): array
{
    // Tag 6, Aufgabe 5: Rufe die Procedure auf: CALL sp_ticket_uebernehmen(?, ?) mit Ticketnummer und Person.
    // Bei Erfolg: ['ok' => true, ...]. Bei einer PDOException: ['ok' => false, 'meldung' => fehlertext($e)].
    try {
        $st = $pdo->prepare('CALL sp_ticket_uebernehmen(?, ?)');
        $st->execute([$ticketNr, $benutzerId]);
        $st->closeCursor();
        return ['ok' => true, 'meldung' => "Ticket $ticketNr übernommen."];
    } catch (PDOException $e) {
        return ['ok' => false, 'meldung' => fehlertext($e)];
    }
}

/**
 * Wechselt den Status eines Tickets (Anforderungen F-06 und F-09).
 * Ob der Wechsel erlaubt ist, wer ihn ausführen darf und ob ein Kommentar nötig ist, entscheidet sp_status_wechsel.
 *
 * @return array{ok: bool, meldung: string}
 */
function ticket_status_wechseln(PDO $pdo, int $ticketNr, string $neuerStatus, int $benutzerId, string $kommentar): array
{
    // Tag 6, Aufgabe 5: CALL sp_status_wechsel(?, ?, ?, ?) mit Ticketnummer, neuem Status, Person und Kommentar.
    try {
        $st = $pdo->prepare('CALL sp_status_wechsel(?, ?, ?, ?)');
        $st->execute([$ticketNr, $neuerStatus, $benutzerId, $kommentar]);
        $st->closeCursor();
        return ['ok' => true, 'meldung' => "Ticket $ticketNr hat jetzt den Status \"$neuerStatus\"."];
    } catch (PDOException $e) {
        return ['ok' => false, 'meldung' => fehlertext($e)];
    }
}

/**
 * Welche Statuswechsel darf diese Rolle bei diesem Status ausführen? (Tag 6, Aufgabe 6)
 * Die Regeln stehen in der Tabelle status_uebergang, die Oberfläche liest sie nur und kennt sie nicht auswendig.
 * Der Wechsel von "Bestätigt" nach "In Arbeit" ist hier nicht dabei: Er läuft über den Knopf "Übernehmen".
 *
 * @return list<array{nach_status: string, kommentar_pflicht: int}>
 */
function erlaubte_wechsel(PDO $pdo, string $status, string $rolle): array
{
    // Gibt es die Tabelle noch nicht (Aufgabe 1 fehlt) oder darf das Konto sie noch nicht lesen (rechte_procedures.sql),
    // zeigt die Liste einfach keine Statusknöpfe, statt mit einem Fehler abzubrechen.
    try {
        $st = $pdo->prepare(
            "SELECT nach_status, kommentar_pflicht FROM status_uebergang
              WHERE von_status = ? AND rolle = ?
                AND NOT (von_status = 'Bestätigt' AND nach_status = 'In Arbeit')
              ORDER BY nach_status"
        );
        $st->execute([$status, $rolle]);
        return $st->fetchAll();
    } catch (PDOException $e) {
        return [];
    }
}
