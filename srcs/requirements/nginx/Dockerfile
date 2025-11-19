# ============================================================
# BUILD TIME (docker build) - Image Preparation
# ============================================================

# Use Alpine Linux for smaller image size compared to Ubuntu and Debian
# penultimate-stable ensures stability while being recent
# Starts with a base image
FROM alpine:3.21

# Update package manager and upgrade all installed packages
RUN apk update && apk upgrade

# Install NGINX (web server) and OpenSSL for TLS/SSL
# --no-cache: don't cache package index (smaller image)
RUN apk add --no-cache nginx openssl

# Create directory for SSL certificates
RUN mkdir -p /etc/nginx/ssl

# Generate self-signed SSL certificate using OpenSSL
# Subject requirement: TLSv1.2 or TLSv1.3 only
# Generate self-signed SSL certificate
# This command creates two files:
# 1. nginx.key: The private key. This is the server's secret and should never be shared.
# 2. nginx.crt: The public certificate. It contains the public key and identity information.
#    This file is sent to the browser to establish a secure TLS connection.
RUN openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    # -x509: Creates a self-signed certificate instead of a certificate signing request (CSR)
    # -nodes: "No DES" - skips encrypting the private key (no password required)
    # -days 365: Certificate validity period in days (1 year)
    # -newkey rsa:2048: Generates a new RSA private key with 2048-bit encryption
    -keyout /etc/nginx/ssl/nginx.key \
    # -keyout: Specifies where to save the generated private key file
    -out /etc/nginx/ssl/nginx.crt \
    # -out: Specifies where to save the generated certificate file
    -subj "/C=PT/ST=Porto/L=Porto/O=42Porto/CN=mde-souz.42.fr"
    # -subj: Sets certificate subject information without interactive prompts

# Copy NGINX configuration file
# Copy custom Nginx configuration from the host machine into the container
# Source: conf/nginx.conf (relative to the Docker build context) (your local filesystem)
# Destination: /etc/nginx/http.d/default.conf (absolute path inside the container's filesystem)
COPY conf/nginx.conf /etc/nginx/http.d/default.conf

# Expose HTTPS port only (HTTP forbidden by subject)
# Note: EXPOSE is informational/documentation only - doesn't actually publish the port
EXPOSE 443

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

# Start NGINX in foreground (daemon off required for Docker)
# By default, NGINX runs as a daemon (in the background). If this happened, Docker would think
# the main process has terminated and would shut down the container immediately.
# "daemon off;" forces NGINX to run in the foreground, keeping the container alive.
# This process becomes PID 1 of the container
# When this process terminates (exits), the entire container will stop
# Note: If PID 1 freezes (hangs) but doesn't exit, the container
# will remain running but unresponsive, and restart policies won't help.
# If Nginx does this (goes to the background), PID 1 (the original command) terminates and the container dies.
# That's why almost all server software has a special flag to prevent this behavior and force it to stay in the foreground.
CMD ["nginx", "-g", "daemon off;"]