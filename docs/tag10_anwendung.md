# Tag 10: Die Web-Anwendung zum Ticket-System

Das Ticket-System hat jetzt eine richtige Oberfläche mit Anmeldung, Menü und Seiten für jede Rolle.
Ihr müsst dafür nichts bauen. Das „UI-Team“ hat die Anwendung auf Eure Datenbank gesetzt, und Ihr dürft sie ausprobieren.

## Einrichten (einmalig, ca. 5 Minuten)

1. Im Projektordner den Branch holen und wechseln:
   ```
   git fetch
   git switch Tag10
   ```
2. Apache und MySQL in XAMPP laufen lassen.
3. In der mysql-Konsole als root im Projektordner:
   ```
   SOURCE sql/tag10_anwendung.sql;
   ```
   Das Skript legt die Anmeldedaten, zwei Views, eine Procedure und die Rechte an. Es ändert keine bestehende Tabelle
   und darf beliebig oft laufen. Wer die Datenbank mit `sql/alles.sql` neu aufbaut, bekommt es automatisch mit.
4. Im Browser öffnen: `http://localhost/TicketSystem/anmelden.php`

Auf der Anmeldeseite stehen die Demo-Zugänge. Ein Klick füllt das Formular aus. Alle Kennwörter lauten `Kurs2026!`.

| Benutzername | Person | Rolle |
|---|---|---|
| lena, tobias, sofia | Lena Brandt, Tobias Weiss, Sofia Klein | Kunde |
| jonas, elif | Jonas Maier, Elif Demir | Support |
| paul, nina, felix | Paul Schmitt, Nina Roth, Felix Braun | Entwicklung |
| alex | Alex Sommer | Admin |

## Was die Seiten können

| Seite | Zweck |
|---|---|
| `anmelden.php` | Anmeldung mit Benutzername und Kennwort, Sperre nach 5 Fehlversuchen für 5 Minuten |
| `start.php` | Kennzahlen, Tickets nach Status, neueste Tickets (je Rolle andere Kacheln) |
| `tickets.php` | Liste mit Suche, Filtern (Status, Typ, Schweregrad, „nur meine“), Sortierung und Seiten |
| `ticket.php` | Details, Statusleiste, Kommentare, Verlauf, Aktionen (Übernehmen, Status wechseln, Kommentar) |
| `ticket_neu.php` | Ticket anlegen (Kunde und Support) |
| `profil.php` | Angaben und Kennwort ändern |
| `verwaltung.php` | nur Admin: Benutzer, Sperren aufheben, Kennwort zurücksetzen, Ticketzahlen, Audit-Log |
| `architektur.php` | „Unter der Haube“: welche Seite welche Datenbankobjekte benutzt |

Die Seiten aus den früheren Tagen (`liste.php`, `neu.php`, `verlauf.php`, `kundenreport.php` und so weiter) bleiben unverändert.
Sie laufen ohne Anmeldung und dienen weiter als Lernbeispiele.

## Was ist in der Datenbank neu?

`sql/tag10_anwendung.sql` enthält genau diese Teile:

- Tabelle `benutzer_login`: Benutzername, Kennwort-**Hash**, Fehlversuche, Sperre, letzte Anmeldung. Das Kennwort selbst steht nirgends.
- Konto `u_login`: darf nur Anmeldedaten lesen und ändern (und die Projektnamen für das Formular lesen). Sonst nichts.
- Views `v_ticket_detail` und `v_ticket_kommentare` für Support, Entwicklung und Admin. Die Entwicklung sieht wie in der Liste nur
  Tickets im Status „Bestätigt“ und „In Arbeit“ und erfährt nicht, wer sie gemeldet hat.
- Procedure `sp_kommentar_anlegen` mit den Regeln: Kunden nur an eigenen Tickets und nie intern, Entwicklung nur an ihren Tickets,
  der Admin gar nicht, der Text nicht leer und höchstens 2000 Zeichen.
- Die passenden Rechte (`GRANT`) für alle Konten.

## Zum Ausprobieren

1. Als **Lena** (Kunde) ein Ticket anlegen. Als **Jonas** (Support) auf „In Prüfung“ und „Bestätigt“ bringen.
2. Als **Paul** (Entwicklung) das Ticket übernehmen. Als **Nina** schaut Ihr dasselbe Ticket an: Es ist schon vergeben.
3. Als Support einen **internen** Kommentar schreiben. Als Lena ist er unsichtbar.
4. Als Lena in der Adresszeile `ticket.php?id=` mit der Nummer eines fremden Tickets aufrufen. Die View filtert, die Antwort ist „nicht gefunden“.
5. Fünfmal ein falsches Kennwort eingeben. Als **Alex** (Admin) in der Verwaltung entsperren.

## Für die Besprechung: was an PHP neu ist

Das ist nur zum Anschauen und nicht prüfungsrelevant.

- `app/bootstrap.php`: Sitzung starten, angemeldete Person laden, CSRF-Schutz, Hilfsfunktionen. Die Zuordnung Rolle → View steht hier fest im Programm.
- `anmelden.php`: `password_verify()` vergleicht das Kennwort mit dem Hash. Nach Erfolg gibt `session_regenerate_id()` der Sitzung eine neue ID.
- Alle Formulare, die etwas ändern, schicken einen geheimen Wert aus der Sitzung mit (`csrf_feld()`). Eine fremde Seite kennt ihn nicht.
- Nach jedem Speichern leitet die Seite auf sich selbst um (Post-Redirect-Get), damit F5 nichts doppelt ausführt.
- Eingaben aus der Adresszeile werden nie in SQL-Text eingebaut: Allowlists für Status, Typ, Schweregrad und Sortierung, Platzhalter `?` für Suchtext.
- Jede Seite verbindet sich mit dem **Datenbankkonto der Rolle**. Was das Konto nicht darf, scheitert in der Datenbank, egal was in der Adresszeile steht.

## Hinweise

- Die Demo-Liste auf der Anmeldeseite lässt sich ausschalten: in `config.php` die Zeile `'demo_zugaenge' => false,` ergänzen.
- Der Code ist so geschrieben, dass er auch mit älteren PHP-Versionen (ab 7.4) läuft.
- Die Kennwörter und Konten sind Testwerte für den lokalen Kurs. Echte Kennwörter gehören nie in ein Repository.
