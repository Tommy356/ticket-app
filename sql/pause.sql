-- ===========================================================================
-- pause.sql – hält index_demo.sql an, bis eine Taste gedrückt wird
-- ===========================================================================
-- Wird von index_demo.sql nach jedem Teil mit  SOURCE sql/pause.sql;  aufgerufen.
--
-- macOS und Linux: Die Zeile unten läuft in der Shell und wartet auf die Eingabetaste.
-- Windows: Der mysql-Client kennt den Befehl \! dort nicht. Lösche dann die Zeile
--          unten (oder setze -- davor), dann läuft index_demo.sql ohne Pausen durch.
-- ===========================================================================
\! bash -c 'read -p ">>> Weiter mit der Eingabetaste ... " _weiter < /dev/tty'
