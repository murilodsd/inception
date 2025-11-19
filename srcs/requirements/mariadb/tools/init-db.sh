#!/bin/sh
# MariaDB initialization script
# This script sets up the database, creates users, and starts MariaDB

# Exit immediately if a command exits with a non-zero status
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

# Check if the MariaDB data directory is empty (first run)
# This ensures that the entire initial installation and configuration happens only once
if [ ! -d "/var/lib/mysql/mysql" ]; then
	echo "Installing MariaDB data directory..."

	# Initialize MariaDB data directory
	# --user=mysql: Run as mysql user
	# --datadir=/var/lib/mysql: Location for database files
	mariadb-install-db --user=mysql --datadir=/var/lib/mysql >/dev/null

	echo "MariaDB data directory initialized."

	# Create temporary SQL file for initial setup
	TEMP_SQL="/tmp/init.sql"

	cat <<-EOF >$TEMP_SQL
		-- Use mysql database to create users and set privileges
		USE mysql;

		-- Flush any existing privileges to start fresh
		FLUSH PRIVILEGES;

		-- Remove anonymous users (security best practice)
		DELETE FROM mysql.user WHERE User='';

		-- Disallow root remote login (security best practice)
		-- This locks the root user to be accessible only locally ('root'@'localhost').
		-- To log in as root, you would first need shell access inside the mariadb container
		DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');

		-- Set root password
		-- allows root to connect just from localhost (needed for Docker network)
		ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';

		-- Create WordPress database if it doesn't exist
		CREATE DATABASE IF NOT EXISTS ${MYSQL_DATABASE};

		-- Create the specific WordPress user and grant privileges (will not access as root)
		-- '%' allows connection from any host (needed for Docker network)
		-- The '${MYSQL_USER}'@'%' is the only account exposed to the 'inception' network.
		CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
		GRANT ALL PRIVILEGES ON ${MYSQL_DATABASE}.* TO '${MYSQL_USER}'@'%';

		-- Apply all privilege changes
		FLUSH PRIVILEGES;
	EOF

	echo "Starting MariaDB temporarily to run initialization SQL..."

	# Best way to initialize MariaDB
	# This is not a "temporary" server: It's an "offline" process.
	# It doesn't start a network server; it just "injects" the SQL ($TEMP_SQL) directly into the database files.
	# --user=mysql: Run as mysql user
	# --bootstrap: Is a special initialization mode.
	# It passes the SQL commands directly (< $TEMP_SQL) to be executed on the database files (in the datadir)
	# It terminates as soon as it's done.
	# No "Vulnerability Window" and no "Race Condition"
	# --datadir=/var/lib/mysql: Database files location
	/usr/bin/mysqld --user=mysql --bootstrap --datadir=/var/lib/mysql <$TEMP_SQL

	echo "MariaDB initialization completed."

	# Remove temporary SQL file for security
	# This removes the temporary file that contained your passwords in plain text
	rm -f $TEMP_SQL

fi

echo "Ensuring data directory permissions for user 'mysql'..."
chown -R mysql:mysql /var/lib/mysql

echo "=== Starting MariaDB Server ==="

# Start MariaDB in foreground mode
# The root password is now set
# 'exec': Replaces this script's process with the 'mysqld' process, making it the main process (PID 1) and keeping the container alive.
# --user=mysql: Run as mysql user
# --datadir=/var/lib/mysql: Database files location
exec /usr/bin/mariadbd --user=mysql --datadir=/var/lib/mysql
