# Morgens

```bash
cd /var/www/html/TicketSystem
git add .
git commit -m "Stand Abend"
git switch main
git pull
sudo mariadb --local-infile=1 < sql/alles.sql
git switch -c chepert-tagNN
```

# Nachmittags (hochladen)

```bash
git add .
git commit -m "Tag NN fertig"
git push -u origin chepert-tagNN
```

# Datenbank-Befehle

Starten:
```bash
sudo mariadb --local-infile=1
```

Nur reset:
```bash
sudo mariadb < sql/reset.sql
```

Alles neu aufbauen:
```bash
sudo mariadb --local-infile=1 < sql/alles.sql
```