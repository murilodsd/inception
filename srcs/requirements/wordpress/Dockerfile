# ============================================================
# BUILD TIME (docker build) - Image Preparation
# ============================================================

# Use Alpine Linux for smaller image size compared to Ubuntu and Debian
# penultimate-stable ensures stability while being recent
# Starts with a base image
FROM alpine:3.21

# Update package manager and upgrade all installed packages
RUN apk update && apk upgrade

# Install PHP and PHP-FPM and required PHP extensions for WordPress
# Tools to download WP-CLI and WordPress itself.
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
# The .phar (PHP Archive) is a package that contains the entire WP-CLI program in a single file, ready to be executed by PHP.
# Move to /usr/local/bin/wp (which is in the PATH variable). Renames the file from wp-cli.phar to just wp.
# Now it is possible to run the 'wp' command.
RUN wget https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar && \
    chmod +x wp-cli.phar && \
    mv wp-cli.phar /usr/local/bin/wp

# Create symlink for PHP (WP-CLI needs 'php' command)
RUN ln -sf /usr/bin/php82 /usr/bin/php

# Configure PHP-FPM to listen on port 9000 (FastCGI) on all interfaces
# This allows NGINX to communicate with PHP-FPM
# 'sed -i': replaces text in a file.

# Makes it listen on all network addresses (0.0.0.0) on port 9000, before it only listened for connections from the machine itself (localhost).
RUN sed -i 's/listen = 127.0.0.1:9000/listen = 9000/g' /etc/php82/php-fpm.d/www.conf && \
    # The ";" commented out the line, this ensures that the process runs as the nobody user.
    sed -i 's/;listen.owner = nobody/listen.owner = nobody/g' /etc/php82/php-fpm.d/www.conf && \
    sed -i 's/;listen.group = nobody/listen.group = nobody/g' /etc/php82/php-fpm.d/www.conf && \
    # Increase PHP memory limit for WP-CLI operations
    # Default 128M is too low for WordPress download/extraction
    sed -i 's/memory_limit = 128M/memory_limit = -1/g' /etc/php82/php.ini && \
    # Creates the WordPress directory and sets the nobody user (the default php-fpm user in Alpine) as the owner.
    # php-fpm needs permission to write to this directory (to download WordPress, install plugins, handle uploads, etc.).
    # The docker-compose.yml will mount the wordpress_data volume at this location.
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
# Any command (like those from wp-cli in the script) will be executed from here.
WORKDIR /var/www/html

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
ENTRYPOINT ["/usr/local/bin/init-wordpress.sh"]
