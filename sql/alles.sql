-- alles.sql – baut Datenbank, Views, Konten und Trigger in einem Rutsch auf.
-- Starte mysql als root im Projektordner und führe aus:  SOURCE sql/alles.sql;
-- Läuft in der Konsole mit mysql. In phpMyAdmin funktioniert SOURCE nicht, dort importierst Du
-- reset.sql, views.sql, rechte.sql und trigger.sql nacheinander. (trigger.sql enthält DELIMITER, das gibt es nur in der Konsole.)
SOURCE sql/reset.sql;
SOURCE sql/views.sql;
SOURCE sql/rechte.sql;
SOURCE sql/trigger.sql;
