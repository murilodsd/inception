# Inception - 42 Project

Este projeto consiste em criar uma infraestrutura de pequena escala usando Docker e Docker Compose.

## 📋 Estrutura do Projeto

```
inception/
├── Makefile
├── srcs/
│   ├── .env
│   ├── docker-compose.yml
│   └── requirements/
│       ├── mariadb/
│       │   ├── Dockerfile
│       │   ├── conf/
│       │   └── tools/
│       ├── nginx/
│       │   ├── Dockerfile
│       │   ├── conf/
│       │   └── tools/
│       └── wordpress/
│           ├── Dockerfile
│           ├── conf/
│           └── tools/
```

## 🚀 Primeiros Passos

### 1. Configurar Docker Secrets (Senhas)

**IMPORTANTE:** Crie os arquivos de senha antes de iniciar:

```bash
# Senha do root do MariaDB
echo "your_secure_root_password" > secrets/db_root_password.txt

# Senha do usuário do banco
echo "your_secure_user_password" > secrets/db_password.txt

# Credenciais do WordPress (formato: usuario:senha)
cat > secrets/credentials.txt << EOF
super_user:your_admin_password
user:your_user_password
EOF
```

**Atenção:** Estes arquivos NÃO devem ser commitados (estão no `.gitignore`).

### 2. Configurar o domínio
Adicione ao `/etc/hosts`:
```bash
sudo nano /etc/hosts
# Adicione a linha:
127.0.0.1 mde-souz.42.fr
```

### 3. Iniciar o projeto
```bash
make
```

### 4. Acessar
Abra o navegador em: `https://mde-souz.42.fr`

(Aceite o aviso de certificado auto-assinado)

## 📦 Comandos Make

```bash
make        # Inicia todos os containers
make down   # Para e remove os containers
make stop   # Para os containers
make start  # Inicia containers parados
make clean  # Remove containers e imagens
make fclean # Limpeza completa incluindo volumes
make re     # Refaz tudo do zero
make logs   # Mostra logs dos containers
make ps     # Lista containers ativos
```

## 📝 Requisitos Importantes

- ✅ Cada serviço deve rodar em um container dedicado
- ✅ Containers devem ser construídos a partir de penúltima versão estável do Alpine ou Debian
- ✅ Escrever seus próprios Dockerfiles (não usar imagens prontas exceto Alpine/Debian)
- ✅ NGINX deve ser o único ponto de entrada (porta 443 - TLS)
- ✅ Volumes para persistir dados do WordPress e MariaDB
- ✅ Rede Docker para conectar os containers
- ✅ Containers devem reiniciar automaticamente em caso de crash
- ✅ Nenhuma senha no Dockerfile (usar .env)

## 🔍 Próximos Passos

1. **NGINX Dockerfile**: Configure SSL/TLS com certificado autoassinado
2. **MariaDB Dockerfile**: Configure banco de dados e usuários
3. **WordPress Dockerfile**: Configure PHP-FPM e WordPress
4. **docker-compose.yml**: Conecte todos os serviços
5. **Teste**: `make` e acesse https://mde-souz.42.fr

## 📚 Recursos Úteis

- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose](https://docs.docker.com/compose/)
- [WordPress CLI](https://wp-cli.org/)
- [NGINX Documentation](https://nginx.org/en/docs/)
- [MariaDB Documentation](https://mariadb.org/documentation/)

## ⚠️ Importante

- Não use `network: host`, `--link` ou `links:`
- Não use `docker-compose` infinito loop (ex: `tail -f`, `sleep infinity` sem serviço)
- Containers devem rodar um processo principal e parar quando o processo terminar
