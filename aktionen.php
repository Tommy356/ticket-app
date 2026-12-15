<?php
declare(strict_types=1);

/**
 * Aktionen der Ticket-App, die Daten ändern. Die Regeln stehen in den Procedures (sql/prozeduren.sql),
 * PHP ruft sie mit CALL auf. Ein Regelverstoß kommt als PDOException (SQLSTATE 45000) mit dem Text der Datenbank.
 */

/** Text für die Oberfläche: Regelverstöße der Procedures (45000) im Klartext, alles andere als Fehler. */
function fehlertext(PDOException $e): string
{
    $sqlstate = $e->errorInfo[0] ?? '';
    if ($sqlstate === '45000') {
        return (string) ($e->errorInfo[2] ?? $e->getMessage());
    }
    return 'Fehler: ' . $e->getMessage();
}

/**
 * Entwicklung übernimmt ein bestätigtes Ticket (F-05). Alle Prüfungen stehen in sp_ticket_uebernehmen.
 *
 * @return array{ok: bool, meldung: string}
 */
function ticket_uebernehmen(PDO $pdo, int $ticketNr, int $benutzerId): array
{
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
 * Wechselt den Status eines Tickets (F-06, F-09). Die Regeln stehen in sp_status_wechsel.
 *
 * @return array{ok: bool, meldung: string}
 */
function ticket_status_wechseln(PDO $pdo, int $ticketNr, string $neuerStatus, int $benutzerId, string $kommentar): array
{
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
 * Welche Statuswechsel darf diese Rolle bei diesem Status ausführen? Die Regeln stehen in status_uebergang.
 * "Bestätigt" nach "In Arbeit" gehört zum Knopf "Übernehmen" und fehlt hier.
 *
 * @return list<array{nach_status: string, kommentar_pflicht: int}>
 */
function erlaubte_wechsel(PDO $pdo, string $status, string $rolle): array
{
    // Fehlt die Tabelle oder das Leserecht, zeigt die Liste keine Statusknöpfe, statt abzubrechen.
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

// ---------------------------------------------------------------------------------------------------------------------
// Tag 7: Ticket anlegen (F-01). Gemeinsam für das Formular neu.php und die JSON-API.
// ---------------------------------------------------------------------------------------------------------------------

/** Erlaubte Werte (Allowlist), dieselben wie in ticket.typ und ticket.schweregrad. */
const TICKET_TYPEN        = ['Fehler', 'Wunsch'];
const TICKET_SCHWEREGRADE = ['niedrig', 'mittel', 'hoch', 'kritisch'];

/**
 * Prüft ungeprüfte Eingaben ($_POST oder JSON-Body) und bereinigt sie. Sammelt alle Fehler, nicht nur den ersten.
 * Regeln: projekt_id ganze Zahl > 0, titel 5 bis 200 Zeichen (nach trim), beschreibung höchstens 5000 Zeichen,
 * typ Fehler oder Wunsch (Standard Fehler), schweregrad niedrig, mittel, hoch oder kritisch (Standard mittel).
 *
 * @param array<string, mixed> $roh
 * @return array{fehler: list<string>, werte: array<string, mixed>}   werte ist nur vollständig, wenn fehler leer ist
 */
function ticket_pruefen(array $roh): array
{
    $fehler = [];
    $werte  = [];

    // Formular: "1" (Text), JSON: 1 (Zahl). Darum prüfen wir den Typ selbst (filter_var(true, ...) wäre 1).
    $projekt = $roh['projekt_id'] ?? null;
    if ((is_int($projekt) || (is_string($projekt) && ctype_digit($projekt))) && (int) $projekt > 0) {
        $werte['projekt_id'] = (int) $projekt;
    } else {
        $fehler[] = 'Bitte ein Projekt angeben (projekt_id, eine ganze Zahl größer 0).';
    }

    // mb_strlen zählt Zeichen (ein Umlaut ist eins), strlen zählt Bytes.
    $titel = $roh['titel'] ?? null;
    if (!is_string($titel)) {
        $fehler[] = 'Der Titel fehlt (titel, Text).';
    } else {
        $titel = trim($titel);
        $laenge = mb_strlen($titel);
        if ($laenge < 5) {
            $fehler[] = 'Der Titel muss mindestens 5 Zeichen lang sein.';
        } elseif ($laenge > 200) {
            $fehler[] = 'Der Titel darf höchstens 200 Zeichen lang sein.';
        } else {
            $werte['titel'] = $titel;
        }
    }

    $beschreibung = $roh['beschreibung'] ?? '';
    if (!is_string($beschreibung)) {
        $fehler[] = 'Die Beschreibung muss ein Text sein (beschreibung).';
    } else {
        $beschreibung = trim($beschreibung);
        if (mb_strlen($beschreibung) > 5000) {
            $fehler[] = 'Die Beschreibung darf höchstens 5000 Zeichen lang sein.';
        } else {
            $werte['beschreibung'] = $beschreibung;
        }
    }

    // Allowlist: in_array mit true als drittem Argument vergleicht streng.
    $typ = $roh['typ'] ?? 'Fehler';
    if (is_string($typ) && in_array($typ, TICKET_TYPEN, true)) {
        $werte['typ'] = $typ;
    } else {
        $fehler[] = 'Der Typ muss Fehler oder Wunsch sein (typ).';
    }

    $schweregrad = $roh['schweregrad'] ?? 'mittel';
    if (is_string($schweregrad) && in_array($schweregrad, TICKET_SCHWEREGRADE, true)) {
        $werte['schweregrad'] = $schweregrad;
    } else {
        $fehler[] = 'Der Schweregrad muss niedrig, mittel, hoch oder kritisch sein (schweregrad).';
    }

    return ['fehler' => $fehler, 'werte' => $werte];
}

/**
 * Legt ein Ticket über sp_ticket_anlegen an. Der Status ist immer "Neu", das entscheidet die Datenbank.
 * Die Procedure liefert die neue Ticketnummer als Ergebnis: fetchColumn() liest sie, closeCursor() gibt die Verbindung
 * danach wieder frei (sonst Fehler 2014). regelverstoss ist true, wenn die Procedure die Eingabe abgelehnt hat (45000).
 *
 * @param array<string, mixed> $werte aus ticket_pruefen()
 * @return array{ok: bool, meldung: string, ticket_nr?: int, regelverstoss?: bool}
 */
function ticket_anlegen(PDO $pdo, array $werte, int $erstellerId): array
{
    try {
        $st = $pdo->prepare('CALL sp_ticket_anlegen(?, ?, ?, ?, ?, ?)');
        $st->execute([
            $werte['projekt_id'], $erstellerId, $werte['titel'],
            $werte['beschreibung'], $werte['typ'], $werte['schweregrad'],
        ]);
        $nr = (int) $st->fetchColumn();
        $st->closeCursor();
        return ['ok' => true, 'meldung' => "Ticket $nr wurde angelegt.", 'ticket_nr' => $nr];
    } catch (PDOException $e) {
        return ['ok' => false, 'meldung' => fehlertext($e), 'regelverstoss' => ($e->errorInfo[0] ?? '') === '45000'];
    }
}
