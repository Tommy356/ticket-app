-- ===========================================================================
-- rechte_procedures.sql – Rechte auf die Procedures (Tag 6)
-- ===========================================================================
-- Erst nach sql/prozeduren.sql ausführen (die Procedures müssen existieren). sql/alles.sql macht das in der richtigen Reihenfolge.
-- Starte mysql als root:  SOURCE sql/rechte_procedures.sql;
--
-- Das Recht EXECUTE erlaubt, eine Procedure mit CALL aufzurufen. Die Procedure selbst läuft mit den Rechten ihres
-- Erstellers (SQL SECURITY DEFINER, hier root). So darf das Konto u_support einen Statuswechsel auslösen,
-- obwohl es nicht direkt in die Tabelle ticket schreiben darf. Es gibt nur diesen einen, geprüften Weg.
--
-- AUFGABE 4 (Tag 6):
--   u_support     : EXECUTE auf sp_status_wechsel
--   u_entwicklung : EXECUTE auf sp_status_wechsel und sp_ticket_uebernehmen
--   Support und Entwicklung dürfen außerdem die Regeln lesen: SELECT auf status_uebergang
--   (die Oberfläche zeigt damit nur erlaubte Schaltflächen).
--   Kunden und u_admin bekommen nichts zusätzlich (u_admin hat schon alle Rechte auf die Datenbank).
-- Tipp: GRANT EXECUTE ON PROCEDURE ticketsystem.sp_status_wechsel TO 'u_support'@'localhost';
-- ===========================================================================

USE ticketsystem;

-- Schreibe hier die fünf GRANT-Befehle (AUFGABE 4).
