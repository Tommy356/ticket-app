<?php
declare(strict_types=1);

/**
 * Aktionen der Ticket-App, die Daten ändern (Tag 4, ergänzt an Tag 5).
 *
 * Eine Aktion besteht oft aus mehreren Änderungen, die zusammengehören. Deshalb laufen sie
 * in einer Transaktion: Entweder gelingen alle Schritte (COMMIT) oder keiner (ROLLBACK).
 *
 * ZWISCHENLÖSUNG: Die Funktionen bekommen die Verwaltungsverbindung db() (Konto root). Die Konten der
 * Rollen dürfen nur lesen (Tag 3). Deshalb prüfen wir die Rolle hier selbst im Programm.
 * Ab Tag 6 übernehmen das gespeicherte Prozeduren, die jede Rolle mit eigenem Konto aufruft.
 *
 * Neu an Tag 5: Jede Funktion sagt der Datenbank zuerst, wer handelt (SET @benutzer_id = ...). Die Trigger
 * (sql/trigger.sql) lesen diese Sitzungsvariable und schreiben die Person in statushistorie und audit_log.
 * Weil jede Seite eine eigene Verbindung öffnet, gilt die Variable nur für diesen einen Seitenaufruf.
 *
 * Die Verbindung kommt als Parameter ($pdo). Dadurch kann die Funktion mit jeder Verbindung arbeiten.
 * Die Zeichen "?" in den SQL-Befehlen sind Platzhalter. Die Werte werden getrennt übergeben
 * (Prepared Statements, ausführlich an Tag 7).
 */

/**
 * Entwicklung übernimmt ein bestätigtes Ticket (Anforderung F-05).
 * Regeln: Das Ticket hat den Status "Bestätigt" und noch keinen Bearbeiter. Die Person hat die Rolle
 * "Entwicklung". Dann wird das Ticket der Person zugeordnet, der Status wechselt auf "In Arbeit"
 * und ein interner Kommentar wird geschrieben. Alles zusammen oder gar nichts.
 *
 * @return array{ok: bool, meldung: string}
 */
function ticket_uebernehmen(PDO $pdo, int $ticketNr, int $benutzerId): array
{
    // Tag 4, Aufgabe 1: Transaktion starten (beginTransaction) und das Ticket mit FOR UPDATE lesen,
    // damit niemand anderes es gleichzeitig ändern kann. Gelesen werden status und bearbeiter_id.
    $pdo->beginTransaction();
    try {
        // AUFGABE 6 (Tag 5): Sage der Datenbank, wer handelt. Die Trigger lesen die Sitzungsvariable @benutzer_id.
        // Setze sie mit SET @benutzer_id = ? (Platzhalter) auf $benutzerId, bevor die erste Änderung geschieht.

        $st = $pdo->prepare('SELECT status, bearbeiter_id FROM ticket WHERE id = ? FOR UPDATE');
        $st->execute([$ticketNr]);
        $ticket = $st->fetch();   // false, wenn es das Ticket nicht gibt

        $st = $pdo->prepare('SELECT rolle FROM benutzer WHERE id = ?');
        $st->execute([$benutzerId]);
        $rolle = $st->fetchColumn();   // false, wenn es die Person nicht gibt

        // Tag 4, Aufgabe 2: Prüfungen. Bei jedem Verstoß die Transaktion mit rollBack() beenden und mit
        // return ['ok' => false, 'meldung' => '...'] zurückkehren:
        //   - Es gibt das Ticket nicht.
        //   - Die Person hat nicht die Rolle "Entwicklung".
        //   - Das Ticket hat nicht mehr den Status "Bestätigt" oder hat schon einen Bearbeiter.
        if ($ticket === false) {
            $pdo->rollBack();
            return ['ok' => false, 'meldung' => "Das Ticket $ticketNr gibt es nicht."];
        }
        if ($rolle !== 'Entwicklung') {
            $pdo->rollBack();
            return ['ok' => false, 'meldung' => 'Nur die Entwicklung darf Tickets übernehmen.'];
        }
        if ($ticket['status'] !== 'Bestätigt' || $ticket['bearbeiter_id'] !== null) {
            $pdo->rollBack();
            return ['ok' => false, 'meldung' => "Das Ticket $ticketNr ist nicht mehr frei. Jemand anderes war schneller."];
        }

        // Tag 4, Aufgabe 3: Ticket zuordnen (bearbeiter_id), Status auf "In Arbeit" setzen und einen internen
        // Kommentar (intern = 1) mit dem Text "Ticket übernommen." schreiben. Danach commit().
        $st = $pdo->prepare("UPDATE ticket SET bearbeiter_id = ?, status = 'In Arbeit' WHERE id = ?");
        $st->execute([$benutzerId, $ticketNr]);
        $st = $pdo->prepare("INSERT INTO kommentar (ticket_id, benutzer_id, text, intern) VALUES (?, ?, 'Ticket übernommen.', 1)");
        $st->execute([$ticketNr, $benutzerId]);
        $pdo->commit();

        return ['ok' => true, 'meldung' => "Ticket $ticketNr übernommen."];
    } catch (Throwable $e) {
        // Bei jedem Fehler: alles zurückrollen, damit nichts Halbes in der Datenbank steht.
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        return ['ok' => false, 'meldung' => 'Fehler: ' . $e->getMessage()];
    }
}

/**
 * Wechselt den Status eines Tickets und schreibt dazu einen internen Kommentar (Anforderung F-06).
 * Beides gelingt zusammen oder gar nicht. Welche Wechsel erlaubt sind, prüfen wir erst an Tag 6.
 *
 * @return array{ok: bool, meldung: string}
 */
function ticket_status_wechseln(PDO $pdo, int $ticketNr, string $neuerStatus, int $benutzerId, string $kommentar): array
{
    $erlaubt = ['Neu', 'In Prüfung', 'Bestätigt', 'In Arbeit', 'Gefixt', 'Verifiziert', 'Geschlossen', 'Abgelehnt'];
    if (!in_array($neuerStatus, $erlaubt, true)) {
        return ['ok' => false, 'meldung' => "Unbekannter Status: $neuerStatus"];
    }

    $pdo->beginTransaction();
    try {
        // AUFGABE 6 (Tag 5, Zusatz): Auch hier sagen wir der Datenbank, wer handelt (wie in ticket_uebernehmen()).

        $st = $pdo->prepare('UPDATE ticket SET status = ? WHERE id = ?');
        $st->execute([$neuerStatus, $ticketNr]);
        if ($st->rowCount() === 0) {
            $pdo->rollBack();
            return ['ok' => false, 'meldung' => "Das Ticket $ticketNr gibt es nicht oder der Status ist schon \"$neuerStatus\"."];
        }
        $st = $pdo->prepare('INSERT INTO kommentar (ticket_id, benutzer_id, text, intern) VALUES (?, ?, ?, 1)');
        $st->execute([$ticketNr, $benutzerId, $kommentar]);
        $pdo->commit();
        return ['ok' => true, 'meldung' => "Ticket $ticketNr hat jetzt den Status \"$neuerStatus\"."];
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        return ['ok' => false, 'meldung' => 'Fehler, nichts wurde geändert: ' . $e->getMessage()];
    }
}
