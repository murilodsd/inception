NAME = inception

DATA_PATH = /home/mde-souz/data
COMPOSE_FILE = srcs/docker-compose.yml

all: up

# Create necessary directories and start containers
up:
	@printf "Building configuration ${NAME}...\n"
	@mkdir -p $(DATA_PATH)/wordpress
	@mkdir -p $(DATA_PATH)/mariadb
#	Build das imagens sem usar cache, garantindo sempre imagens novas
#	--no-cache: Não usa cache durante o build
#	--pull: Sempre puxa a imagem base mais recente
	@docker-compose -f $(COMPOSE_FILE) build --no-cache --pull
	@chmod +x srcs/requirements/wordpress/tools/init-wordpress.sh
	@chmod +x srcs/requirements/mariadb/tools/init-db.sh
#	Detecção dinâmica dos UIDs dentro das imagens já construídas.
#	Para WordPress tenta www-data, senão fallback para nobody.
	@sudo chown -R 82:82 $(DATA_PATH)/wordpress
	@sudo chown -R 999:999 $(DATA_PATH)/mariadb
	@sudo chmod -R 755 $(DATA_PATH)/wordpress
	@sudo chmod -R 755 $(DATA_PATH)/mariadb
#	Sobe os serviços já com permissões corretas
#	--force-recreate: Força a recriação dos containers mesmo se não houver mudanças
	@docker-compose -f $(COMPOSE_FILE) up -d --build --force-recreate

# Stop and remove containers
down:
	@printf "Stopping configuration ${NAME}...\n"
	@docker-compose -f $(COMPOSE_FILE) down

# Stop containers without removing them
stop:
	@docker-compose -f $(COMPOSE_FILE) stop

# Start existing containers
start:
	@docker-compose -f $(COMPOSE_FILE) start

# Remove containers and clean Docker system
clean: down
	@printf "Cleaning configuration ${NAME}...\n"
#	Remove all unused containers, networks, images (both dangling and unreferenced)
#	-a: remove all unused images, not just dangling ones
#	-f: do not prompt for confirmation
	@docker system prune -af

# Full cleanup: remove containers, volumes, and data directories
fclean:
	@printf "Total clean of all configurations docker\n"
#	Stop and remove containers, networks, and volumes defined in docker-compose.yml
#	-v: remove named volumes declared in the volumes section
	@docker-compose -f $(COMPOSE_FILE) down -v
#	Remove all unused Docker resources:
#	-a: Remove all unused images (not just dangling ones)
#	-f: Force removal without confirmation prompt
#	- Stopped containers
#	- Unused networks
#	- Build cache
#	- --volumes: Unused anonymous AND named volumes
	@docker system prune -af --volumes
#	Remove persistent data from host filesystem (bind mounts not managed by Docker)
	@sudo rm -rf $(DATA_PATH)/wordpress
	@sudo rm -rf $(DATA_PATH)/mariadb

# Clean everything and rebuild
re: fclean all

.PHONY: all up down stop start clean fclean re