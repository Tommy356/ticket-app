<?php
declare(strict_types=1);

/**
 * Aktionen der Ticket-App, die Daten ändern (ab Tag 4).
 *
 * Eine Aktion besteht oft aus mehreren Änderungen, die zusammengehören. Deshalb laufen sie
 * in einer Transaktion: Entweder gelingen alle Schritte (COMMIT) oder keiner (ROLLBACK).
 *
 * ZWISCHENLÖSUNG: Die Funktionen bekommen die Verwaltungsverbindung db() (Konto root). Die Konten der
 * Rollen dürfen nur lesen (Tag 3). Deshalb prüfen wir die Rolle hier selbst im Programm.
 * Ab Tag 6 übernehmen das gespeicherte Prozeduren, die jede Rolle mit eigenem Konto aufruft.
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
    // AUFGABE 5a: Starte hier die Transaktion mit $pdo->beginTransaction();
    // Alles Weitere steht im try-Block. Tritt dort ein Fehler auf, rollt der catch-Block am Ende alles zurück.
    try {
        // AUFGABE 5b: Lies das Ticket mit FOR UPDATE, damit niemand anderes es gleichzeitig ändern kann.
        // Gelesen werden status und bearbeiter_id. Lies auch die Rolle der Person.
        // Tipp: $st = $pdo->prepare('SELECT ... FROM ticket WHERE id = ? FOR UPDATE');
        //       $st->execute([$ticketNr]);  $ticket = $st->fetch();   // false, wenn es das Ticket nicht gibt
        //       Die Rolle: SELECT rolle FROM benutzer WHERE id = ?  und  fetchColumn()

        // AUFGABE 5c: Prüfungen. Bei jedem Verstoß die Transaktion mit $pdo->rollBack() beenden und mit
        // return ['ok' => false, 'meldung' => '...']; zurückkehren:
        //   - Es gibt das Ticket nicht (fetch() liefert false).
        //   - Die Person hat nicht die Rolle "Entwicklung".
        //   - Das Ticket hat nicht mehr den Status "Bestätigt" oder hat schon einen Bearbeiter.

        // AUFGABE 5d: Ticket zuordnen (bearbeiter_id), Status auf "In Arbeit" setzen und einen internen
        // Kommentar (intern = 1) mit dem Text "Ticket übernommen." schreiben. Danach $pdo->commit().

        return ['ok' => false, 'meldung' => 'ticket_uebernehmen() ist noch nicht fertig (siehe AUFGABE 5a bis 5d).'];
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
    // ZUSATZ D: Baue die Funktion wie ticket_uebernehmen(), nur kürzer:
    //   1. Prüfe, ob $neuerStatus in der Liste der bekannten Status steht (in_array mit true als drittem Parameter).
    //   2. Starte eine Transaktion.
    //   3. UPDATE ticket SET status = ? WHERE id = ?   (Gibt es das Ticket nicht, ist rowCount() gleich 0: rollBack und Meldung.)
    //   4. INSERT INTO kommentar (ticket_id, benutzer_id, text, intern) VALUES (?, ?, ?, 1)
    //   5. commit(). Bei jedem Fehler (catch): rollBack() und die Fehlermeldung zurückgeben.
    // Die Bekannten Status: Neu, In Prüfung, Bestätigt, In Arbeit, Gefixt, Verifiziert, Geschlossen, Abgelehnt.
    // Testen kannst Du mit test_status.php.
    return ['ok' => false, 'meldung' => 'ticket_status_wechseln() ist noch nicht gebaut (Zusatz D).'];
}
