#!/bin/sh
# MariaDB initialization script
# This script sets up the database, creates users, and starts MariaDB

# Sai imediatamente se um comando tiver status de saída diferente de 0
set -e

echo "=== MariaDB Initialization Started ==="

# Read passwords from Docker secrets
MYSQL_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)
MYSQL_PASSWORD=$(cat /run/secrets/db_password)

# Validate required environment variables
REQUIRED_VARS="MYSQL_DATABASE MYSQL_USER"

for VAR in $REQUIRED_VARS; do
    eval VALUE=\$$VAR
    if [ -z "$VALUE" ]; then
        echo "ERROR: Required environment variable $VAR is not set"
        exit 1
    fi
done

# Validate secrets were loaded
if [ -z "$MYSQL_ROOT_PASSWORD" ] || [ -z "$MYSQL_PASSWORD" ]; then
    echo "ERROR: Failed to read passwords from Docker secrets"
    exit 1
fi

# Verifica se a pasta do MariaDB está vazia (first run)
# garante que toda a instalação e configuração inicial só aconteça uma vez
if [ ! -d "/var/lib/mysql/mysql" ]; then
	echo "Installing MariaDB data directory..."

	# Initialize MariaDB data directory
	# --user=mysql: Run as mysql user
	# --datadir=/var/lib/mysql: Location for database files
	mysql_install_db --user=mysql --datadir=/var/lib/mysql >/dev/null

	echo "MariaDB data directory initialized."

	# Create temporary SQL file for initial setup
	TEMP_SQL="/tmp/init.sql"

	cat <<-EOF >$TEMP_SQL
		-- Use mysql database to create users and set privileges
		USE mysql;

		-- Flush any existing privileges to start fresh
		FLUSH PRIVILEGES;

		-- Remove usuarios anonimos (boa pratica de segurança)
		DELETE FROM mysql.user WHERE User='';

		-- Remove acesso remoto pelo usuario root (boa pratica de segurança)
		-- tranca o usuário root para ser acessível apenas localmente ('root'@'localhost').
		-- para se logar como root, você precisaria primeiro ter acesso shell dentro do container mariadb
		DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');

		-- Set root password
		-- allows root to connect just from localhost (needed for Docker network)
		ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';

		-- Create WordPress database if it doesn't exist
		CREATE DATABASE IF NOT EXISTS ${MYSQL_DATABASE};

		-- Cria o usuário específico do WordPress e concede privilegios(não vai acessar pelo root)
		-- '%' allows connection from any host (needed for Docker network)
		-- o '${MYSQL_USER}'@'%', que é a única conta exposta para a rede inception.
		CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
		GRANT ALL PRIVILEGES ON ${MYSQL_DATABASE}.* TO '${MYSQL_USER}'@'%';

		-- Apply all privilege changes
		FLUSH PRIVILEGES;
	EOF

	echo "Starting MariaDB temporarily to run initialization SQL..."

	# Melhor forma de iniciar o mariadb
	# Não é um servidor "temporário": É um processo "offline".
	# Ele não inicia um servidor de rede, ele apenas "injeta" o SQL ($TEMP_SQL) diretamente nos arquivos do banco de dados.
	# --user=mysql: Run as mysql user
	# --bootstrap: É um modo de inicialização especial.
	# Passa os comandos SQL diretamente (< $TEMP_SQL) para serem executados nos arquivos do banco de dados (no datadir)
	# Assim que terminar, finaliza
	# Sem "Janela de Vulnerabilidade e sem "Race Condition"
	# --datadir=/var/lib/mysql: Database files location
	/usr/bin/mysqld --user=mysql --bootstrap --datadir=/var/lib/mysql <$TEMP_SQL

	echo "MariaDB initialization completed."

	# Remove temporary SQL file (security)
	# Remove arquivo temporário que continha suas senhas em texto puro
	rm -f $TEMP_SQL

fi

echo "=== Starting MariaDB Server ==="

# Start MariaDB in foreground mode
# Agora já possui a senha root definida
# 'exec': Substitue o processo deste script pelo processo (mysqld), mysqld se torna o processo principal mantendo o container vivo.
# --user=mysql: Run as mysql user
# --datadir=/var/lib/mysql: Database files location
# --bind-address=0.0.0.0: Listen on all container network interfaces (allows connections from other containers)
# network interfaces: lo (loopback) + eth0 (network inception). Cada network adicional criaria uma nova interface.
exec /usr/bin/mysqld --user=mysql --datadir=/var/lib/mysql --bind-address=0.0.0.0
