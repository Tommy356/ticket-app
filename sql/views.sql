-- views.sql: Views der Ticket-App. Nach jedem Reset erneut ausführen: SOURCE sql/views.sql; (oder SOURCE sql/alles.sql;)

USE ticketsystem;


-- v_support_tickets (Tag 3)
CREATE OR REPLACE VIEW v_support_tickets AS
SELECT t.id AS ticket_nr, p.name AS projekt, t.titel, t.typ, t.schweregrad, t.status,
       ersteller.name AS ersteller, bearb.name AS bearbeiter, t.erstellt_am, t.geaendert_am,
       (SELECT COUNT(*) FROM kommentar k WHERE k.ticket_id = t.id) AS kommentare,
       (SELECT COUNT(*) FROM kommentar k WHERE k.ticket_id = t.id AND k.intern = 1) AS davon_intern
FROM ticket t
JOIN projekt p ON p.id = t.projekt_id
JOIN benutzer ersteller ON ersteller.id = t.ersteller_id
LEFT JOIN benutzer bearb ON bearb.id = t.bearbeiter_id;


-- v_entwicklung_tickets (Tag 3)
CREATE OR REPLACE VIEW v_entwicklung_tickets AS
SELECT t.id AS ticket_nr, p.name AS projekt, t.titel, t.beschreibung, t.typ, t.schweregrad, t.status,
       bearb.name AS bearbeiter, t.erstellt_am, t.geaendert_am,
       (SELECT COUNT(*) FROM kommentar k WHERE k.ticket_id = t.id) AS kommentare
FROM ticket t
JOIN projekt p ON p.id = t.projekt_id
LEFT JOIN benutzer bearb ON bearb.id = t.bearbeiter_id
WHERE t.status IN ('Bestätigt', 'In Arbeit');


-- v_kunde_tickets (Tag 3)
CREATE OR REPLACE VIEW v_kunde_tickets AS
SELECT t.id AS ticket_nr, p.name AS projekt, t.titel, t.typ, t.schweregrad, t.status,
       bearb.name AS bearbeiter, t.erstellt_am,
       (SELECT COUNT(*) FROM kommentar k WHERE k.ticket_id = t.id AND k.intern = 0) AS kommentare
FROM ticket t
JOIN projekt p ON p.id = t.projekt_id
JOIN benutzer ersteller ON ersteller.id = t.ersteller_id
LEFT JOIN benutzer bearb ON bearb.id = t.bearbeiter_id
WHERE ersteller.db_konto = SUBSTRING_INDEX(USER(), '@', 1);


-- AUFGABE 1b (Tag 7): v_kunde_ticket_detail und v_kunde_kommentare (Spalten und Filter: Arbeitsauftrag)

-- (Deine Lösung: zwei CREATE OR REPLACE VIEW)
CREATE OR REPLACE VIEW v_kunde_ticket_detail AS
SELECT
    t.id AS ticket_nr,
    p.name AS projekt,
    t.titel,
    t.beschreibung,
    t.typ,
    t.schweregrad,
    t.status,
    b.name AS bearbeiter,
    t.erstellt_am,
    t.geaendert_am
FROM ticket t
JOIN projekt p
    ON t.projekt_id = p.id
JOIN benutzer e
    ON t.ersteller_id = e.id
LEFT JOIN benutzer b
    ON t.bearbeiter_id = b.id
WHERE e.db_konto = SUBSTRING_INDEX(USER(), '@', 1);

CREATE OR REPLACE VIEW v_kunde_kommentare AS
SELECT
    k.id AS kommentar_nr,
    t.id AS ticket_nr,
    b.name AS autor,
    k.text,
    k.erstellt_am
FROM kommentar k
JOIN ticket t
    ON k.ticket_id = t.id
JOIN benutzer e
    ON t.ersteller_id = e.id
JOIN benutzer b
    ON k.benutzer_id = b.id
WHERE e.db_konto = SUBSTRING_INDEX(USER(), '@', 1)
  AND k.intern = 0;

-- v_verlauf (Tag 5)
CREATE OR REPLACE VIEW v_verlauf AS
SELECT h.id AS eintrag_nr, h.ticket_id AS ticket_nr, t.titel, h.zeitpunkt, h.alter_status, h.neuer_status,
       person.name AS person
FROM statushistorie h
JOIN ticket t ON t.id = h.ticket_id
JOIN benutzer ersteller ON ersteller.id = t.ersteller_id
LEFT JOIN benutzer person ON person.id = h.benutzer_id
WHERE SUBSTRING_INDEX(USER(), '@', 1) IN ('u_support', 'u_entwicklung', 'u_admin')
   OR ersteller.db_konto = SUBSTRING_INDEX(USER(), '@', 1);
