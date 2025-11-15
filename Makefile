NAME = inception

DATA_PATH = /home/mde-souz/data
COMPOSE_FILE = srcs/docker-compose.yml

all: up

# Create necessary directories and start containers
up:
	@printf "Building configuration ${NAME}...\n"
#	Create the directories on the host that will be used as bind mounts.
	@mkdir -p $(DATA_PATH)/wordpress
	@mkdir -p $(DATA_PATH)/mariadb
#	Ensure the host directory owner matches the in-container UID
#	for nginx and www-data (Alpine's default UID is 82).
	@sudo chown -R 82:82 $(DATA_PATH)/wordpress
#	Ensure the host directory owner matches the in-container UID
#	for mariadb (Alpine's default UID is 999).
	@sudo chown -R 999:999 $(DATA_PATH)/mariadb
#	Run docker-compose in daemon mode (-d) building the images (--build) before starting the containers.
#	Docker Compose automatically looks for the .env file in the same directory as docker-compose.yml	
	@docker-compose -f $(COMPOSE_FILE) up -d --build

# Stop and remove containers
down:
	@printf "Stopping configuration ${name}...\n"
	@docker-compose -f $(COMPOSE_FILE) down

# Stop containers without removing them
stop:
	@docker-compose -f $(COMPOSE_FILE) stop

# Start existing containers
start:
	@docker-compose -f $(COMPOSE_FILE) start

# Remove containers and clean Docker system
clean: down
	@printf "Cleaning configuration ${name}...\n"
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