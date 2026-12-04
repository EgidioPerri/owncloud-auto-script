#!/bin/bash

# --- CONFIGURAZIONE VARIABILI ---
DB_NAME="database_owncloud"
DB_USER="amministratore"
DB_PASS="Asc963258qaz" # Cambia questa password!
OWNCLOUD_VERSION="10.13.2" # Versione stabile recente
DOMAIN="192.168.119.26"        # Cambia con il tuo dominio o IP (es. 192.168.1.10)

# Arresta lo script in caso di errore
set -e

echo "--- Inizio installazione ownCloud su Ubuntu 24.04 ---"

# 1. Aggiornamento del sistema
echo "Aggiornamento dei repository di sistema..."
apt-get update && apt-get upgrade -y

# 2. Installazione dipendenze necessarie per PPA
echo "Installazione dipendenze per repository PHP..."
apt-get install -y software-properties-common curl wget gnupg2 ca-certificates lsb-release

# 3. Aggiunta del repository PPA per PHP 7.4 (Ondrej Sury)
echo "Aggiunta del repository PPA per PHP 7.4..."
add-apt-repository ppa:ondrej/php -y
apt-get update

# 4. Installazione Apache e MariaDB
echo "Installazione di Apache e MariaDB..."
apt-get install -y apache2 mariadb-server mariadb-client

# 5. Installazione PHP 7.4 e moduli necessari per ownCloud
echo "Installazione di PHP 7.4 e moduli..."
apt-get install -y php7.4 php7.4-common php7.4-mysql php7.4-xml php7.4-curl php7.4-gd php7.4-mbstring php7.4-intl php7.4-zip php7.4-bz2 php7.4-cli php7.4-opcache

# 6. Configurazione Database
echo "Configurazione Database..."
mysql -u root -e "CREATE DATABASE IF NOT EXISTS $DB_NAME;"
mysql -u root -e "CREATE USER IF NOT EXISTS '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';"
mysql -u root -e "GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'localhost';"
mysql -u root -e "FLUSH PRIVILEGES;"

# 7. Download e installazione ownCloud
echo "Download di ownCloud..."
cd /tmp
wget https://download.owncloud.com/server/stable/$OWNCLOUD_VERSION/owncloud.zip
apt-get install -y unzip
unzip owncloud.zip
cp -r owncloud/* /var/www/html/
chown -R www-data:www-data /var/www/html/owncloud
chmod -R 755 /var/www/html/owncloud

# 8. Configurazione Apache VirtualHost
echo "Configurazione Apache..."
cat <<EOF > /etc/apache2/sites-available/owncloud.conf
<VirtualHost *:80>
    ServerAdmin admin@$DOMAIN
    DocumentRoot /var/www/html/owncloud
    ServerName $DOMAIN

    <Directory /var/www/html/owncloud/>
        Options FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog ${LOGDIR}/owncloud_error.log
    CustomLog ${LOGDIR}/owncloud_access.log combined
</VirtualHost>
EOF

# Abilita il sito e il modulo rewrite
a2dissite 000-default
a2ensite owncloud
a2enmod rewrite
systemctl restart apache2

# 9. Configurazione PHP (Memory Limit, Upload Max, ecc.)
echo "Configurazione parametri PHP..."
sed -i "s/memory_limit = .*/memory_limit = 512M/" /etc/php/7.4/apache2/php.ini
sed -i "s/upload_max_filesize = .*/upload_max_filesize = 2G/" /etc/php/7.4/apache2/php.ini
sed -i "s/post_max_size = .*/post_max_size = 2G/" /etc/php/7.4/apache2/php.ini
sed -i "s/max_execution_time = .*/max_execution_time = 300/" /etc/php/7.4/apache2/php.ini
systemctl restart apache2

echo "-------------------------------------------------------"
echo "INSTALLAZIONE COMPLETATA!"
echo "Accessibile all'indirizzo: http://$DOMAIN"
echo "Database: $DB_NAME"
echo "Utente DB: $DB_USER"
echo "Password DB: $DB_PASS"
echo "-------------------------------------------------------"