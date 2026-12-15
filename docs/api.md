# JSON-API der Ticket-App (Tag 7)

Die API liegt im Ordner `api/`. Sie spricht JSON und arbeitet mit dem Datenbankkonto `u_api`. Dieses Konto darf nur die Views `v_kunde_tickets`, `v_kunde_ticket_detail`, `v_kunde_kommentare` und `v_verlauf` lesen und die Procedure `sp_ticket_anlegen` ausführen. Alle über die API angelegten Tickets gehören dem Benutzer „Testsystem“ (id 10).

Basisadresse: `http://localhost/TicketSystem/api`
Geht diese Adresse nicht (Fehler 404 vom Webserver), nimm `http://localhost/TicketSystem/api/index.php` als Basis, zum Beispiel `.../api/index.php/tickets/5`.

## Endpunkte

| Methode und Pfad | Zweck | Erfolg | Fehler |
|---|---|---|---|
| `POST /tickets` | Ticket anlegen | 201 Created, Header `Location`, Ticket als JSON | 400, 415, 422, 500 |
| `GET /tickets/{id}` | Ein Ticket mit öffentlichen Kommentaren | 200 | 404 |

## Ticket anlegen

Der Body ist ein JSON-Objekt, der Header `Content-Type: application/json` ist Pflicht.

| Feld | Pflicht | Regel |
|---|---|---|
| `projekt_id` | ja | ganze Zahl größer 0, das Projekt muss existieren |
| `titel` | ja | Text, nach dem Entfernen von Leerzeichen am Rand 5 bis 200 Zeichen |
| `beschreibung` | nein | Text, höchstens 5000 Zeichen |
| `typ` | nein | `Fehler` (Standard) oder `Wunsch` |
| `schweregrad` | nein | `niedrig`, `mittel` (Standard), `hoch`, `kritisch` |

Der Status ist immer `Neu`. Er kann nicht mitgeschickt werden.

Beispiel mit curl (macOS, Linux, Git Bash). In der Windows-PowerShell heißt das Programm `curl.exe`, und JSON schickst Du am einfachsten aus einer Datei: `curl.exe -X POST -H "Content-Type: application/json" -d "@api/beispiele/ticket_neu.json" http://localhost/TicketSystem/api/tickets`

```
curl -i -X POST -H "Content-Type: application/json" \
  -d '{"projekt_id": 1, "titel": "Export bricht ab", "typ": "Fehler", "schweregrad": "hoch"}' \
  http://localhost/TicketSystem/api/tickets
```

Antwort (gekürzt):

```
HTTP/1.1 201 Created
Location: /TicketSystem/api/tickets/241

{ "ticket_nr": 241, "projekt": "Kundenportal", "titel": "Export bricht ab", "status": "Neu", ... }
```

## Statuscodes

| Code | Bedeutung | Wann |
|---|---|---|
| 200 | OK | Lesen hat geklappt |
| 201 | Created | Ticket angelegt |
| 400 | Bad Request | Der Body ist kein gültiges JSON oder kein JSON-Objekt |
| 404 | Not Found | Ticket oder Pfad gibt es nicht (oder das Ticket gehört nicht dem Testsystem) |
| 405 | Method Not Allowed | Falsche Methode, der Header `Allow` nennt die erlaubten |
| 415 | Unsupported Media Type | Der Header `Content-Type: application/json` fehlt |
| 422 | Unprocessable Content | Das JSON ist gültig, aber die Werte nicht (Prüfung oder Regel der Datenbank). Das Feld `details` nennt alle Fehler |
| 500 | Internal Server Error | Unerwarteter Fehler. Die Einzelheiten stehen im Protokoll des Servers, nicht in der Antwort |

Fehlerantworten haben immer diesen Aufbau: `{"fehler": "...", "details": ["...", "..."]}` (`details` nur, wenn es mehrere Angaben gibt).
