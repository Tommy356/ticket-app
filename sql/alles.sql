-- alles.sql – baut Datenbank, Views, Konten, Trigger und Procedures in einem Rutsch auf.
-- Starte mysql als root im Projektordner und führe aus:  SOURCE sql/alles.sql;
-- Läuft in der Konsole mit mysql. In phpMyAdmin funktioniert SOURCE nicht, dort importierst Du
-- reset.sql, views.sql, rechte.sql, trigger.sql, prozeduren.sql und rechte_procedures.sql nacheinander.
-- (trigger.sql und prozeduren.sql enthalten DELIMITER, das gibt es nur in der Konsole.)
SOURCE sql/reset.sql;
SOURCE sql/views.sql;
SOURCE sql/rechte.sql;
SOURCE sql/trigger.sql;
SOURCE sql/prozeduren.sql;
SOURCE sql/rechte_procedures.sql;
-- Tag 10: Anmeldung, Detailansichten und Kommentare für die Web-Anwendung
SOURCE sql/tag10_anwendung.sql;
