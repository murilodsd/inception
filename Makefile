NAME = inception

DATA_PATH = /home/mde-souz/data
COMPOSE_FILE = srcs/docker-compose.yml

all: up

# Create necessary directories and start containers
up:
	@printf "Building configuration ${NAME}...\n"
	@mkdir -p $(DATA_PATH)/wordpress
	@mkdir -p $(DATA_PATH)/mariadb
#	Build das imagens (necessário antes de inspecionar usuários dentro dos containers).
	@docker-compose -f $(COMPOSE_FILE) build
#	Detecção dinâmica dos UIDs dentro das imagens já construídas.
#	Para WordPress tenta www-data, senão fallback para nobody.
	@WP_UID=$$(docker-compose -f $(COMPOSE_FILE) run --rm wordpress sh -c 'id -u www-data 2>/dev/null || id -u nobody'); \
	DB_UID=$$(docker-compose -f $(COMPOSE_FILE) run --rm mariadb sh -c 'id -u mysql'); \
	printf "Detected WordPress UID=%s MariaDB UID=%s\n" $$WP_UID $$DB_UID; \
	sudo chown -R $$WP_UID:$$WP_UID $(DATA_PATH)/wordpress; \
	sudo chown -R $$DB_UID:$$DB_UID $(DATA_PATH)/mariadb
#	Sobe os serviços já com permissões corretas
	@docker-compose -f $(COMPOSE_FILE) up -d --build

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