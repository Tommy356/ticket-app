# Aufgabe 6 (Tag 8): Relational oder Dokument?

Vorher: In der `mysql`-Konsole `SOURCE sql/fehlerbericht_relational.sql;` ausführen und die Ergebnisse lesen.
Die ausgefüllte Tabelle (Musterlösung). Andere Formulierungen sind genauso richtig.

| Frage | MariaDB, drei Tabellen (Teil A) | MariaDB, JSON-Spalte (Teil B) | MongoDB |
|---|---|---|---|
| Wie viele Tabellen oder Sammlungen braucht ein Fehlerbericht mit Schritten und Anhängen? | 3 (Bericht, Schritte, Anhänge) | 1 | 1 |
| Ein Bericht bekommt eine neue Angabe, zum Beispiel `akkustand`. Was musst Du tun? | ALTER TABLE, neue Spalte für alle Berichte | nichts, einfach ins JSON schreiben | nichts, einfach ins Dokument schreiben |
| Wer verhindert einen Bericht zu Ticket 9999, das es nicht gibt? | der Fremdschlüssel (ERROR 1452) | der Fremdschlüssel auf `ticket_id` | niemand, das muss die Anwendung prüfen |
| Wer verhindert einen Tippfehler im Namen einer Angabe (`Umgebung` statt `umgebung`)? | die Tabelle: unbekannte Spalte, Fehlermeldung | niemand, JSON_VALID prüft nur die Form | niemand (außer mit einem Validator) |
| Wie liest Du einen Bericht mit allen Schritten? | JOIN über zwei Tabellen | eine Zeile lesen, JSON_VALUE für einzelne Werte | ein `find`, alles steckt im Dokument |
| Wie zählst Du die Berichte je Betriebssystem? | GROUP BY os | GROUP BY JSON_VALUE(daten, '$.umgebung.os') | aggregate mit $group |

## Deine Einschätzung

Beantworte in je einem bis zwei Sätzen:

1. Wofür würdest Du in der Ticket-App bei MariaDB bleiben, und warum?
   Für Tickets, Benutzer, Status und Kommentare. Diese Daten haben einen festen Aufbau, hängen über Schlüssel zusammen und brauchen Regeln (Fremdschlüssel, Transaktionen, Rechte, Procedures).
2. Wofür passt das Dokumentenmodell besser, und warum?
   Für die Fehlerberichte. Jeder Bericht hat andere Zusatzangaben und Listen, und er wird immer als Ganzes über die Ticketnummer gelesen.
3. Welchen Nachteil hat es, zwei Datenbanksysteme zugleich zu betreiben?
   Zwei Systeme müssen installiert, gesichert und überwacht werden. Die Verbindung über `ticket_id` prüft niemand, und eine Transaktion über beide Systeme gibt es nicht. Löscht jemand ein Ticket, bleibt der Bericht als Waise zurück.
