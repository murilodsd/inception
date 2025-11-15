# ============================================================
# BUILD TIME (docker build) - Preparação da imagem
# ============================================================

# Use Alpine Linux for smaller image size compared to Ubuntu and Debian
# penultimate-stable ensures stability while being recent
# Começa com uma imagem base
FROM alpine:3.21

# Update package manager and upgrade all installed packages
RUN apk update && apk upgrade

# Install PHP and PHP-FPM and required PHP extensions for WordPress
# Ferramentas para baixar o WP-CLI e o próprio WordPress.
# --no-cache: don't cache package index (smaller image)
RUN apk add --no-cache \
    php82 \
    php82-fpm \
    php82-mysqli \
    php82-json \
    php82-curl \
    php82-mbstring \
    php82-openssl \
    php82-xml \
    php82-zip \
    php82-gd \
    php82-phar \
    php82-tokenizer \
    mariadb-client \ 
    wget \
    curl

# Create directory for PHP-FPM runtime files (PID, socket)
RUN mkdir -p /run/php

# Download install WP-CLI (WordPress Command Line Interface)
# WP-CLI allows us to install and configure WordPress from the command line
# O .phar (PHP Archive) é um pacote que contém todo o programa WP-CLI em um único arquivo, já pronto para ser executado pelo PHP. 
# move para /usr/local/bin/wp (esta na variavel PATH). Renomeia o arquivo de wp-cli.phar para apenas wp
# Agora é possivel executar o comando 'wp'
RUN wget https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar && \
    chmod +x wp-cli.phar && \
    mv wp-cli.phar /usr/local/bin/wp

# Create symlink for PHP (WP-CLI needs 'php' command)
RUN ln -sf /usr/bin/php82 /usr/bin/php

# Configure PHP-FPM to listen on port 9000 (FastCGI) on all interfaces
# This allows NGINX to communicate with PHP-FPM
# 'sed -i': faz substituir um texto por outro em um arquivo

# Faz ouvir em todos os endereços de rede (0.0.0.0) na porta 9000, antes so ouvia de conexoes vida da propria maquina (localhost)
RUN sed -i 's/listen = 127.0.0.1:9000/listen = 9000/g' /etc/php82/php-fpm.d/www.conf && \
    # O ";" deixava a linha comentada e assim garantem que o processo rode com o usuário nobody
    sed -i 's/;listen.owner = nobody/listen.owner = nobody/g' /etc/php82/php-fpm.d/www.conf && \
    sed -i 's/;listen.group = nobody/listen.group = nobody/g' /etc/php82/php-fpm.d/www.conf && \
    # Increase PHP memory limit for WP-CLI operations
    # Default 128M is too low for WordPress download/extraction
    sed -i 's/memory_limit = 128M/memory_limit = -1/g' /etc/php82/php.ini && \
    # Cria o WordPress directory e define o usuário nobody (o usuário padrão do php-fpm no Alpine) como proprietário
    # O php-fpm precisa de permissão para escrever neste diretório (para baixar o WordPress, instalar plugins, fazer uploads, etc.).
    # O docker-compose.yml montará o volume wordpress_data neste local.
    mkdir -p /var/www/html && \
    chown -R nobody:nobody /var/www/html

# Copy WordPress initialization script
# 1. Download WordPress if not present
# 2. Configure wp-config.php with database credentials
# 3. Install WordPress with admin user
# 4. Create additional user
# 5. Start PHP-FPM
COPY tools/init-wordpress.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/init-wordpress.sh

# Expose PHP-FPM port
# NGINX will connect to this port to process PHP files
# Note: EXPOSE is informational/documentation only - doesn't actually publish the port
EXPOSE 9000

# Set working directory
# Qualquer comando (como os do wp-cli no script) será executado a partir daqui.
WORKDIR /var/www/html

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
ENTRYPOINT ["/usr/local/bin/init-wordpress.sh"]
