# ============================================================
# BUILD TIME (docker build) - Image Preparation
# ============================================================

# Use Alpine Linux for smaller image size compared to Ubuntu and Debian
# penultimate-stable ensures stability while being recent
# Starts with a base image
FROM alpine:3.21

# Update package manager and upgrade all installed packages
RUN apk update && apk upgrade

# Install MariaDB and MariaDB client tools
# --no-cache: don't cache package index (smaller image)
# 'mariadb': The main server software (the mysqld or mariadbd process).
# It listens for connections (on port 3306), manages data files (in /var/lib/mysql), and executes SQL queries.
# 'mariadb-client': A set of command-line tools to communicate with a MariaDB server.
# mysql (to connect and send queries) and mysqladmin (for administrative tasks, like creating/deleting databases or shutting down the server).
# The init-db.sh script needs these tools.
RUN apk add --no-cache \
    mariadb \
    mariadb-client

# Create directory for MariaDB runtime files (PID file, socket, etc.)
# This directory is required for MariaDB to store temporary runtime data
RUN mkdir -p /run/mysqld && \
    chown -R mysql:mysql /run/mysqld


# Copy initialization script from the host machine into the container
# This script will set up the database, users, and permissions
COPY tools/init-db.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/init-db.sh
# 1. Initialize the MariaDB data directory if it's empty
# 2. Start MariaDB temporarily
# 3. Create database and users
# 4. Stop temporary instance
# 5. Start MariaDB in foreground mode

# Finds the Alpine config file and changes the bind-address
# Configure MariaDB network settings
RUN sed -i "s|.*bind-address\s*=.*|bind-address=0.0.0.0|g" /etc/my.cnf.d/mariadb-server.cnf && \
    sed -i "s|.*skip-networking.*|#skip-networking|g" /etc/my.cnf.d/mariadb-server.cnf || true && \
    echo -e "\n[mysqld]\nbind-address=0.0.0.0\nport=3306" >> /etc/my.cnf.d/mariadb-server.cnf
# Expose MySQL/MariaDB default port
# This allows other containers (WordPress) to connect to the database
# Note: EXPOSE is informational/documentation only - doesn't actually publish the port
EXPOSE 3306

# ============================================================
# RUN TIME (docker run) - Container Execution
# ============================================================

# --- Build Time vs. Run Time ---
# All instructions above (RUN, COPY, EXPOSE, etc.) are executed *during the image build*.
# The CMD or ENTRYPOINT instruction below is the command that runs *when the container starts*.

# =========== CMD VS ENTRYPOINT =============
# 'CMD': Provides a default command.
# If you add any command to `docker run` (or a `command:` in docker-compose.yml), the entire CMD is ignored and replaced.
# 'ENTRYPOINT': The main, non-replaceable executable of the container. The container is defined by this command.
# Any command you pass via `docker run` (or `command:` in docker-compose.yml) will be appended as an argument to the ENTRYPOINT.

# Run the initialization script
# This process becomes PID 1 of the container
# When this process terminates (exits), the entire container will stop
# Note: If PID 1 freezes (hangs) but doesn't exit, the container
# will remain running but unresponsive, and restart policies won't help.
ENTRYPOINT ["/usr/local/bin/init-db.sh"]
