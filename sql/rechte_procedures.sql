-- rechte_procedures.sql: EXECUTE-Rechte auf die Procedures.
-- Erst nach sql/prozeduren.sql ausführen.  Ausführen: SOURCE sql/rechte_procedures.sql;

USE ticketsystem;

-- Tag 6
GRANT EXECUTE ON PROCEDURE ticketsystem.sp_status_wechsel   TO 'u_support'@'localhost';
GRANT EXECUTE ON PROCEDURE ticketsystem.sp_status_wechsel   TO 'u_entwicklung'@'localhost';
GRANT EXECUTE ON PROCEDURE ticketsystem.sp_ticket_uebernehmen TO 'u_entwicklung'@'localhost';

GRANT SELECT ON ticketsystem.status_uebergang TO 'u_support'@'localhost';
GRANT SELECT ON ticketsystem.status_uebergang TO 'u_entwicklung'@'localhost';

-- AUFGABE 3 (Tag 7): EXECUTE auf sp_ticket_anlegen (wer es darf: siehe Arbeitsauftrag)

-- AUFGABE 3: EXECUTE-Rechte für sp_ticket_anlegen

GRANT EXECUTE ON PROCEDURE ticketsystem.sp_ticket_anlegen
TO 'u_kunde_1'@'localhost';

GRANT EXECUTE ON PROCEDURE ticketsystem.sp_ticket_anlegen
TO 'u_kunde_2'@'localhost';

GRANT EXECUTE ON PROCEDURE ticketsystem.sp_ticket_anlegen
TO 'u_kunde_3'@'localhost';

GRANT EXECUTE ON PROCEDURE ticketsystem.sp_ticket_anlegen
TO 'u_support'@'localhost';

GRANT EXECUTE ON PROCEDURE ticketsystem.sp_ticket_anlegen
TO 'u_api'@'localhost';

-- (Deine Lösung: fünf GRANT EXECUTE)
