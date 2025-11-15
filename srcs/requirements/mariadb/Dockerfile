# ============================================================
# BUILD TIME (docker build) - Preparação da imagem
# ============================================================

# Use Alpine Linux for smaller image size compared to Ubuntu and Debian
# penultimate-stable ensures stability while being recent
# Começa com uma imagem base
FROM alpine:3.21

# Update package manager and upgrade all installed packages
RUN apk update && apk upgrade

# Install MariaDB and MariaDB client tools
# --no-cache: don't cache package index (smaller image)
# 'mariadb': software principal do servidor (o processo mysqld ou mariadbd).
# escuta por conexões (na porta 3306), gerencia os arquivos de dados (em /var/lib/mysql ), e executa as consultas SQL.
# 'mariadb-client': Conjunto de ferramentas de linha de comando para comunicar-se com um servidor MariaDB.
# mysql (para se conectar e enviar consultas) e mysqladmin (para tarefas administrativas, como criar/excluir bancos de dados ou desligar o servidor).	
# O script init-db.sh precisa dessas ferramentas.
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

# Encontra o ficheiro de config do Alpine e muda o bind-address
# Configure MariaDB network settings
RUN sed -i "s|.*bind-address\s*=.*|bind-address=0.0.0.0|g" /etc/my.cnf.d/mariadb-server.cnf && \
    sed -i "s|.*skip-networking.*|#skip-networking|g" /etc/my.cnf.d/mariadb-server.cnf || true && \
    echo -e "\n[mysqld]\nbind-address=0.0.0.0\nport=3306" >> /etc/my.cnf.d/mariadb-server.cnf
# Expose MySQL/MariaDB default port
# This allows other containers (WordPress) to connect to the database
# Note: EXPOSE is informational/documentation only - doesn't actually publish the port
EXPOSE 3306

# ============================================================
# RUN TIME (docker build) - Execução do Container
# ============================================================

# --- Build Time vs. Run Time ---
# All instructions above (RUN, COPY, EXPOSE, etc.) are executed *during the image build*.
# The CMD or ENTRYPOINT instruction below is the command that runs *when the container starts*.

# =========== CMD VS ENTRYPOINT ===============
# 'CMD': Fornecer um comando padrão. 
# Se você adicionar qualquer comando ao docker run (ou um command: no docker-compose.yml), o CMD inteiro é ignorado e substituído.
# 'ENTRYPOINT': executável principal e não-substituível do container. O container é definido por este comando.
# qualquer comando que você passar via docker run (ou command: no docker-compose.yml) será anexado como argumento ao ENTRYPOINT.

# Run the initialization script
# This process becomes PID 1 of the container
# When this process terminates (exits), the entire container will stop
# Note: If PID 1 freezes (hangs) but doesn't exit, the container
# will remain running but unresponsive, and restart policies won't help.
ENTRYPOINT ["/usr/local/bin/init-db.sh"]
