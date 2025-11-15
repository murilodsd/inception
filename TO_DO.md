# CONFIGURAR HOST
sudo nano /etc/hosts
Adicione:
127.0.0.1 mde-souz.42.fr

# BUILD AND START
cd ~/42/githubmurilo/inception
make

# ACOMPANHAR LOGS
docker-compose -f srcs/docker-compose.yml logs -f

# TESTE NO NAVEGADOR
https://mde-souz.42.fr

# TESTES
- Ver redes criadas => docker network ls
- Ver containers na rede => docker network inspect inception
- teste para ver se reinicia => docker exec mariadb killall mariadbd
- Testes Específicos da Avaliação
1. NGINX (porta 443 apenas)
**Deve FALHAR (porta 80 bloqueada)**
curl http://mde-souz.42.fr
**Deve FUNCIONAR (porta 443)**
curl -k https://mde-souz.42.fr
2. Volumes (path correto)
**Deve mostrar: "Device": "/home/mde-souz/data/mariadb"**
docker volume inspect inception_mariadb_data
**Deve mostrar: "Device": "/home/mde-souz/data/wordpress"**
docker volume inspect inception_wordpress_data
3. MariaDB (login no banco)
**O avaliador pedirá para fazer login**
docker exec -it mariadb mysql -u wpuser -p
**Senha: conteúdo de secrets/db_password.txt**
**Verificar database não vazio**
SHOW DATABASES;
USE wordpress;
SHOW TABLES;
4. Persistência
**Fazer alteração no WordPress**
**Reiniciar VM**
sudo reboot
**Após reboot**
make
**Verificar que alterações persistiram**
📝 Explicações que Você Deve Saber
1. Docker vs Docker Compose
**Docker:** Roda containers individuais
**Docker Compose:** Orquestra múltiplos containers (define network, volumes, dependências)
2. Docker vs VMs
**VMs:** Sistema operacional completo, mais pesado
**Docker:** Compartilha kernel do host, mais leve e rápido
3. Docker Network
Rede inception (bridge) permite containers se comunicarem por nome
wordpress pode acessar mariadb:3306
nginx pode acessar wordpress:9000

# EVALUTING
- Alpine menor e mais rápido
- O subject pede que use o Makefile para chamar o docker-compose, e o docker-compose para chamar os Dockerfiles
- Proibido usar imagens prontas do DockerHub (nginx, wordpress, mariadb)
- Permitido apenas SO base (alpine, debian)
- Você deve instalar e configurar tudo manualmente nos Dockerfiles
- 3 containers separados: nginx, wordpress+php-fpm, mariadb
- Docker Network: rede virtual para containers se comunicarem por NOME
- Restart Policy: `restart: always` para reiniciar automaticamente em caso de crash (pode simular com)

## NGINX
- NGINX deve aceitar apenas conexões seguras (HTTPS) (porta 443)
- TLS (Transport Layer Security) = Protocolo de segurança que criptografa a comunicação entre navegador e servidor.

## wordpress+php-fpm
- *PHP = interpretador que executa código .php
- PHP-FPM = PHP FastCGI Process Manager => gerenciador de processos PHP (rápido, moderno, produção)
- PHP-FPM recebe requisições do NGINX via protocolo FastCGI (porta 9000)

## mariadb
- Banco de dados MySQL
- Escuta na porta 3306

## VM
- Num sistema Linux normal (como uma VM ou seu próprio computador), quando o sistema liga, o primeiro processo que o Kernel inicia é o init (ou systemd, upstart, etc.).
- Esse processo recebe o Process ID (PID) 1.
- Ele é o "pai de todos os processos". Tudo o que você roda (seu navegador, o terminal, um servidor web) é, em última instância, um descendente do PID 1.
- O PID 1 tem uma responsabilidade crucial: ele "adota" processos órfãos. Se um processo-pai morre, seus processos-filhos se tornam "órfãos", e o PID 1 os adota para garantir que eles sejam finalizados corretamente (evitando "processos zumbis").

## Docker
- Um container não é uma VM.
- Ele não inicializa um sistema operacional inteiro. 
- Ele apenas roda um comando específico que você define (no ENTRYPOINT ou CMD do seu Dockerfile).
- Projetado para ter um único processo principal. Monitora apenas o PID 1
- Todos os outros processos dentro do container devem ser "filhos" desse processo principal.
- Problemas:
1. Programas comuns (como nginx, mysql, ou um script bash) não foram feitos para agir como um sistema init. Se o seu nginx (como PID 1) iniciar outros processos e algo der errado, ele não saberá como "limpar" os processos zumbis, o que pode levar a vazamento de recursos.
2. O Docker monitora apenas o PID 1. Se o PID 1 terminar, o Docker assume que o trabalho do container acabou e desliga o container inteiro.
3. Uso de "tail -f" é um truque para "enganar" o Docker. Se nginx crashear, tail -f continua rodando → container não reinicia!
- Por isso, o processo do seu serviço principal deve ser o PID 1. A solução é rodar seu serviço principal em foreground (primeiro plano). Quase todo serviço moderno tem uma flag para isso. Isso garante três coisas:
1. Saúde Real: O estado do container (ligado/desligado) reflete o estado real do seu serviço. Se o Nginx travar, o container para. Isso é bom.
2. Logs Corretos: Os logs do seu serviço (que ele escreveria no terminal) são capturados pelo Docker. Você pode vê-los com docker logs nome-do-container. Se o PID 1 for um tail, você só verá logs do tail.
3. Desligamento Gracioso (Graceful Shutdown): Quando você roda docker stop, o Docker envia um sinal (chamado SIGTERM) para o PID 1, pedindo educadamente para ele parar.

## Foreground vs Background:
- **Foreground**: Terminal fica "preso", você vê logs, Ctrl+C mata
- **Background**: Terminal retorna imediatamente, processo roda independente
- **Como identificar**:
  - Terminal ficou livre? → Background
  - Vê logs no terminal? → Foreground
  - Ctrl+C mata? → Foreground
  - `ps aux` mostra daemon? → Background

## Boas práticas Dockerfile
1. Otimize o Cache de Camadas (Layers)
- Cada comando no Dockerfile (como RUN, COPY, ADD) cria uma "camada" (layer) na imagem. O Docker armazena essas camadas em cache.
- A Prática: Ordene seus comandos do que muda menos para o que muda mais.
- Por quê? Se você mudar um arquivo, o Docker invalida o cache daquela camada e de todas as camadas seguintes.
2. Mantenha as Imagens Pequenas
- Não inclua ferramentas de build ou arquivos desnecessários na sua imagem final.
- A Prática:
	- Use uma imagem base pequena (ex: debian:buster-slim em vez de ubuntu completo).
	- Limpe o cache do apt no mesmo comando RUN que você o usou: ... && rm -rf /var/lib/apt/lists/*.
	- Use um arquivo .dockerignore para excluir arquivos (como .git, node_modules, README.md) de serem copiados para a imagem.
3. Junte Comandos RUN
- Como cada RUN cria uma camada, muitos RUNs criam uma imagem pesada.
- A Prática: Use && para combinar comandos lógicos em uma única camada.
4. Sempre use o formato de array (chamado "exec form"). Isso evita que um shell (/bin/sh) se torne o PID 1.
- ❌ Ruim (Shell Form): CMD nginx -g 'daemon off;'
- Isso na verdade roda: /bin/sh -c "nginx -g 'daemon off;'". O shell é o PID 1, e o shell nem sempre repassa os sinais (como o SIGTERM) corretamente.
- ✅ Bom (Exec Form): CMD ["nginx", "-g", "daemon off;"]
- Isso roda o nginx diretamente como PID 1. Ele receberá todos os sinais do Docker perfeitamente.

## Persistência de dados (Volumes)
- O problema: Containers são temporários (efêmeros).
- Quando você roda docker-compose down, o Docker destrói seus containers (Nginx, MariaDB, WordPress). Se seus dados estivessem dentro do container, eles seriam apagados para sempre.
- A Solução: Volumes.
- Um volume é um "portal" que mapeia uma pasta de dentro do container para uma pasta fora dele, na sua máquina (o "host").
- Dois tipos principais:
- Named Volumes (O que não está sendo pedido): O Docker gerencia os dados. Ele salva os arquivos em um local "escondido" no seu sistema (ex: /var/lib/docker/volumes/...). É fácil de usar, mas difícil de acessar manualmente.
- Bind Mounts (pedido pelo subject): Você diz ao Docker exatamente onde no seu computador (host) os dados devem ser salvos.