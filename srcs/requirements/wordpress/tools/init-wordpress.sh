#!/bin/sh
# WordPress initialization script
# This script downloads, configures, and installs WordPress with WP-CLI

# Segurança: sai imediatamente se um comando tiver status de saída diferente de 0
set -e

echo "=== WordPress Initialization Started ==="

# Read passwords from Docker secrets
export WORDPRESS_DB_PASSWORD=$(cat /run/secrets/db_password)

# Read WordPress credentials from secrets file
# Format: admin:password\nuser:password
WP_ADMIN_PASSWORD=$(grep "^${WP_ADMIN_USER}:" /run/secrets/credentials | cut -d: -f2)
WP_USER_PASSWORD=$(grep "^${WP_USER}:" /run/secrets/credentials | cut -d: -f2)

# Validate required environment variables (non-sensitive)
REQUIRED_VARS="WORDPRESS_DB_NAME WORDPRESS_DB_USER WORDPRESS_DB_HOST WP_URL WP_TITLE WP_ADMIN_USER WP_ADMIN_EMAIL WP_USER WP_USER_EMAIL"

for VAR in $REQUIRED_VARS; do
    eval VALUE=\$$VAR
    if [ -z "$VALUE" ]; then
        echo "ERROR: Required environment variable $VAR is not set"
        exit 1
    fi
done

# Validate secrets were loaded
if [ -z "$WORDPRESS_DB_PASSWORD" ] || [ -z "$WP_ADMIN_PASSWORD" ] || [ -z "$WP_USER_PASSWORD" ]; then
    echo "ERROR: Failed to read passwords from Docker secrets"
    exit 1
fi

# Wait for MariaDB to be ready
DB_HOST_ONLY=$(echo $WORDPRESS_DB_HOST | cut -d: -f1)

echo "Waiting for MariaDB and database '$WORDPRESS_DB_NAME' at $DB_HOST_ONLY..."

# Single check: server + credentials + database existence
until mysql -h"$DB_HOST_ONLY" \
            -u"$WORDPRESS_DB_USER" \
            -p"$WORDPRESS_DB_PASSWORD" \
            -e "SELECT 1;" \
            "$WORDPRESS_DB_NAME" >/dev/null 2>&1; do
    echo "MariaDB or database is unavailable - sleeping"
    sleep 3
done

echo "MariaDB and database are ready!"

# Check if WordPress is already installed
# Garante que o script de instalação (download, criação de usuários) só rode na primeira vez
if ! wp core is-installed --allow-root 2>/dev/null; then
    echo "WordPress not found. Downloading WordPress..."

    # Muda o diretorio de execução do script para /var/www/html
    # mas na teoria nao precisa, pois o dockerfile define WORKDIR como /var/www/html
    cd /var/www/html
    
    # Download WordPress core files
    # Baixa os arquivos principais do WordPress no diretório atual (/var/www/html)
    wp core download --allow-root
    
    echo "WordPress downloaded successfully."
    
    # Create wp-config.php with database credentials
    # lê as informações do banco de dados (${WORDPRESS_DB_NAME}, ${WORDPRESS_DB_USER}, etc.)
    # diretamente das variáveis de ambiente que foram injetadas no arquivo .env
    echo "Creating wp-config.php..."
    wp config create \
        --dbname="${WORDPRESS_DB_NAME}" \
        --dbuser="${WORDPRESS_DB_USER}" \
        --dbpass="${WORDPRESS_DB_PASSWORD}" \
        --dbhost="${WORDPRESS_DB_HOST}" \
        --allow-root
    
    echo "wp-config.php created successfully."
    
    # Install WordPress
    # cria as tabelas no banco de dados
    # configura o site, lendo as variáveis de ambiente (como ${WP_URL}, ${WP_TITLE}, ${WP_ADMIN_USER}, etc.) para criar o usuário administrador
    echo "Installing WordPress..."
    wp core install \
        --url="${WP_URL}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --skip-email \
        --allow-root
    
    echo "WordPress installed successfully."
    
    # Create additional user
    echo "Creating additional WordPress user..."
    wp user create \
        "${WP_USER}" \
        "${WP_USER_EMAIL}" \
        --role=author \
        --user_pass="${WP_USER_PASSWORD}" \
        --allow-root
    
    echo "Additional user created successfully."
    
else
    echo "WordPress is already installed."
fi

# Set correct permissions
# Como o php-fpm irá rodar como o usuário nobody (configurado no Dockerfile),
# é crucial que esse usuário seja o "dono" dos arquivos para poder gerenciá-los
echo "Setting file permissions..."
chown -R nobody:nobody /var/www/html
chmod -R 755 /var/www/html

echo "=== WordPress Initialization Completed ==="
echo "=== Starting PHP-FPM ==="

# Start PHP-FPM in foreground mode
# 'exec': Substitui o processo do script bash pelo processo php-fpm.
# Isso faz com que o php-fpm se torne o processo principal (PID 1) do contêiner
# '-F': Run in foreground (required for Docker)
# Se ele rodasse em background (modo daemon), o Docker acharia que o trabalho terminou e desligaria o contêiner
# Não podemos usar loop
# '-R': Remove a restrição que não permiria o atuar como root
# php-fpm master process run as root
# worker processes will run as the user specified in php-fpm.conf('nobody')
exec php-fpm82 -F -R
