<?php
declare(strict_types=1);
require __DIR__ . '/app/bootstrap.php';
require __DIR__ . '/app/layout.php';

/**
 * "Unter der Haube": zeigt, welche Datenbankobjekte hinter jeder Seite stehen.
 * Gedacht für die Besprechung am Tag 10: Die Datenbank der Kursgruppe trägt die ganze Anwendung.
 */

$benutzer = login_erforderlich();

// [Seite, Zweck, Datenbankkonto, Datenbankobjekte]
$seiten = [
    ['anmelden.php',   'Anmeldung prüfen',                 'u_login',          'Tabelle benutzer_login (Hash, Sperre), Tabelle benutzer'],
    ['start.php',      'Kennzahlen und neueste Tickets',   'Konto der Rolle',  'v_kunde_tickets, v_support_tickets oder v_entwicklung_tickets'],
    ['tickets.php',    'Suchen, filtern, sortieren',       'Konto der Rolle',  'dieselben Views wie die Startseite'],
    ['ticket.php',     'Ticket lesen',                     'Konto der Rolle',  'v_kunde_ticket_detail oder v_ticket_detail, v_kunde_kommentare oder v_ticket_kommentare, v_verlauf'],
    ['ticket.php',     'Ticket übernehmen',                'u_entwicklung',    'Procedure sp_ticket_uebernehmen, Trigger schreiben Verlauf und Audit-Log'],
    ['ticket.php',     'Status wechseln',                  'u_support, u_entwicklung', 'Procedure sp_status_wechsel, Tabelle status_uebergang (der Workflow als Daten)'],
    ['ticket.php',     'Kommentar schreiben',              'Konto der Rolle',  'Procedure sp_kommentar_anlegen (neu an Tag 10)'],
    ['ticket_neu.php', 'Ticket anlegen',                   'u_kunde_x, u_support', 'Procedure sp_ticket_anlegen, Tabelle projekt für die Auswahl'],
    ['verwaltung.php', 'Benutzer und Protokoll',           'u_admin',          'Tabellen benutzer, benutzer_login, ticket, projekt, audit_log'],
];

seite_kopf('Unter der Haube', $benutzer, 'architektur');
?>
<div class="seitenkopf">
    <div>
        <h1>Unter der Haube</h1>
        <p class="untertitel">Die Oberfläche ist neu. Alles, was zählt, kommt aus der Datenbank, die Ihr in neun Tagen gebaut habt.</p>
    </div>
</div>

<section class="karte">
    <h2>Der Weg einer Anfrage</h2>
    <ol class="schichten">
        <li><strong>Browser</strong><span>schickt ein Formular oder einen Link an eine PHP-Seite</span></li>
        <li><strong>PHP-Seite</strong><span>prüft die Eingabe (Allowlist, Länge, Typ) und den CSRF-Wert, kennt die angemeldete Person aus der Sitzung</span></li>
        <li><strong>Datenbankkonto der Rolle</strong><span>PHP verbindet sich mit dem Konto, das zur Rolle gehört (zum Beispiel <code><?= h($benutzer['db_konto']) ?></code> für Dich)</span></li>
        <li><strong>View oder Procedure</strong><span>lesen nur über Views, ändern nur über Procedures mit Prüfungen und Transaktion</span></li>
        <li><strong>Trigger und Tabellen</strong><span>Verlauf und Audit-Log entstehen automatisch, die Daten liegen sicher in InnoDB</span></li>
    </ol>
    <p class="klein">Darum ist es egal, ob jemand die Adresszeile verändert: Was das Konto nicht darf, scheitert in der Datenbank.</p>
</section>

<section class="karte">
    <h2>Welche Seite benutzt was?</h2>
    <div class="tabelle-rahmen">
        <table class="tabelle">
            <thead><tr><th>Seite</th><th>Was sie tut</th><th>Datenbankkonto</th><th>Datenbankobjekte</th></tr></thead>
            <tbody>
                <?php foreach ($seiten as [$datei, $zweck, $konto, $objekte]): ?>
                    <tr>
                        <td><code><?= h($datei) ?></code></td>
                        <td><?= h($zweck) ?></td>
                        <td><code><?= h($konto) ?></code></td>
                        <td><?= h($objekte) ?></td>
                    </tr>
                <?php endforeach; ?>
            </tbody>
        </table>
    </div>
</section>

<div class="zwei-spalten">
    <section class="karte">
        <h2>Ausprobieren</h2>
        <ul class="tipps">
            <li>Melde Dich als <strong>Lena</strong> (Kunde) an und lege ein Ticket an. Melde Dich dann als <strong>Jonas</strong> (Support) an und bringe es auf „Bestätigt“.</li>
            <li>Melde Dich als <strong>Paul</strong> (Entwicklung) an und übernimm das Ticket. Ein zweiter Entwickler kommt zu spät.</li>
            <li>Schreibe als Support einen <em>internen</em> Kommentar. Lena sieht ihn nicht.</li>
            <li>Rufe als Lena die Nummer eines fremden Tickets in der Adresszeile auf: Die View filtert.</li>
            <li>Gib fünfmal ein falsches Kennwort ein. Danach ist das Konto fünf Minuten gesperrt, und Alex hebt die Sperre in der Verwaltung auf.</li>
        </ul>
    </section>
    <section class="karte">
        <h2>Was in einer echten Anwendung noch dazukäme</h2>
        <ul class="tipps">
            <li>HTTPS, damit Kennwörter nicht im Klartext durchs Netz gehen</li>
            <li>E-Mail-Benachrichtigungen und „Kennwort vergessen“</li>
            <li>Dateianhänge, Screenshots und Suche im Beschreibungstext</li>
            <li>Automatische Tests und ein Zugang pro Person statt einer Demo-Liste</li>
            <li>Ein eigenes Entwicklerteam für die Oberfläche, so wie es hier die Datenbanker mit dem virtuellen UI-Team erlebt haben</li>
        </ul>
    </section>
</div>
<?php seite_fuss(); ?>
