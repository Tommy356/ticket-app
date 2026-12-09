-- alles.sql – baut Datenbank, Views und Konten in einem Rutsch auf.
-- Starte mysql als root im Projektordner und führe aus:  SOURCE sql/alles.sql;
-- Läuft in der Konsole mit mysql. In phpMyAdmin funktioniert SOURCE nicht, dort importierst Du
-- reset.sql, views.sql und rechte.sql nacheinander.
SOURCE sql/reset.sql;
SOURCE sql/views.sql;
SOURCE sql/rechte.sql;
