## Configuração de Rede (VM)

Vais configurar o hipervisor para dizer: "Qualquer tráfego que chegue ao meu Host na porta 443 (HTTPS), por favor, reencaminha-o para a porta 443 da minha VM (Guest)".

O mesmo para a porta 2222 (host) que irá para a porta 22 (guest), isso permitirá que você use o terminal do host via ssh para conectar a VM e fazer as configurações por lá. O teu objetivo final é poderes abrir o teu terminal no host e escrever `ssh o-teu-user@localhost -p 2222` e entrares na linha de comandos da tua VM. É assim que 99% dos administradores de sistemas trabalham.

Selecione a VM e vá a **Settings (Configurações)** > **Network (Rede)**.

### Configuração do Adapter 1

Certifique-se que o **Adapter 1** está configurado da seguinte forma:

- ✅ **Enable Network Adapter** (marcado)
- **Attached to (Ligado a):** NAT

### Port Forwarding (Redirecionamento de Portas)

1. Expanda a secção **Advanced (Avançado)**
2. Clique no botão **Port Forwarding (Redirecionamento de Portas)**

#### Regra 1: Redirecionar HTTPS (Porta 443)

| Campo | Valor |
|-------|-------|
| Name | HTTPS |
| Protocol | TCP |
| Host IP (IP do Host) | *(deixe em branco ou 0.0.0.0)* |
| Host Port (Porta do Host) | 443 |
| Guest IP (IP do Guest) | *(deixe em branco)* |
| Guest Port (Porta do Guest) | 443 |

#### Regra 2: Redirecionar SSH (Porta 22)

> ⚠️ **Atenção:** A porta 22 no seu computador host (o Linux da 42) já está a ser usada pelo serviço SSH. Você não pode usar a mesma porta. É necessário usar uma porta diferente no host, como **2222**.

| Campo | Valor |
|-------|-------|
| Name | SSH |
| Protocol | TCP |
| Host IP (IP do Host) | *(deixe em branco)* |
| Host Port (Porta do Host) | **2222** *(porta a usar no host)* |
| Guest IP (IP do Guest) | *(deixe em branco)* |
| Guest Port (Porta do Guest) | 22 *(porta SSH dentro da VM)* |

---
### Configurar o Arquivo Hosts

Para que o seu domínio `mde-souz.42.fr` seja reconhecido localmente, você precisa adicionar uma entrada no arquivo `/etc/hosts`.

```bash
sudo vim /etc/hosts
```

Adicione a seguinte linha ao final do arquivo:

```
127.0.0.1 mde-souz.42.fr
```

---


## Atualizar o Sistema (Gestão de Pacotes)

```bash
sudo apt update
```
Sincroniza a lista de pacotes disponíveis com os servidores do Debian.

```bash
sudo apt upgrade
```
Atualiza todos os programas instalados para as suas últimas versões.

### Instalação de Ferramentas Essenciais

```bash
sudo apt install vim
```
(ou `nano`, se preferires um editor mais simples)

```bash
sudo apt install curl wget git
```
Ferramentas para baixar ficheiros, scripts e clonar repositórios (como o teu).

```bash
sudo apt install ca-certificates gnupg lsb-release
```

```bash
sudo apt install ufw
```
O UFW (Uncomplicated Firewall), que será crucial.

---

## Configurar o Firewall (UFW)

```bash
sudo ufw default deny incoming
```
Bloqueia tudo o que tenta entrar.

```bash
sudo ufw default allow outgoing
```
Permite que o teu servidor aceda à internet.

```bash
sudo ufw allow 22
```
(ou a porta que usas para SSH. **AVISO:** FAZ ISTO PRIMEIRO, senão ficas "preso" fora da tua VM!)

```bash
sudo ufw allow 80
```
Para tráfego HTTP.

```bash
sudo ufw allow 443
```
Para tráfego HTTPS, o teu site.

```bash
sudo ufw enable
```
Liga o firewall.

---

## Configurar SSH (Desabilitar Login Root)

Vais editar o ficheiro de configuração do SSH:

```bash
sudo vim /etc/ssh/sshd_config
```

Lá dentro, vais procurar a linha `PermitRootLogin yes` e mudá-la para:

```
PermitRootLogin no
```

Isto proíbe qualquer pessoa (incluindo tu) de tentar fazer login como root via SSH. É uma das melhores práticas de segurança que existem.

Depois de salvar, tens de reiniciar o serviço de SSH:

```bash
sudo systemctl restart sshd
```

---

## Instalando Docker

### 1. 🔑 Adicionar a Chave GPG Oficial do Docker

Isto serve para o seu sistema confiar nos pacotes que vêm do Docker.

```bash
# Cria o diretório para a chave (caso não exista)
sudo mkdir -m 0755 -p /etc/apt/keyrings

# Baixa a chave GPG do Docker e salva no local correto
curl -fsSL https://download.docker.com/linux/debian/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
```

### 2. 🌐 Adicionar o Repositório do Docker

Agora, dizemos ao apt onde procurar pelos pacotes do Docker.

```bash
# Adiciona o repositório oficial do Docker às fontes do apt
echo \
	"deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/debian \
	$(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
```

### 3. 🚀 Instalar o Docker Engine

Com o repositório adicionado, podemos finalmente instalar o Docker.

```bash
# Atualiza a lista de pacotes (agora incluindo o novo repo do Docker)
sudo apt update

# Instala o Docker Engine, a CLI (Command Line) e o Containerd
sudo apt -y install docker-ce docker-ce-cli containerd.io
```

### 4. ⚠️ Permitir que seu Usuário use o Docker

Adiciona o seu usuário ao grupo docker, permitindo que você rode comandos do Docker sem usar sudo o tempo todo.

```bash
sudo usermod -aG docker $USER
```

**Atenção:** Para esta mudança ter efeito, você precisa **SAIR e ENTRAR NOVAMENTE** na sua sessão SSH.

- Digite `exit` para sair da VM.
- Conecte-se novamente com `ssh seu_usuario@localhost -p 2222`

### 5. 🛠️ Instalar o Docker Compose

O seu projeto Inception precisa do docker-compose para orquestrar os containers. Ele é uma ferramenta separada.

```bash
# Baixa o binário do Docker Compose (v1.29.2 é uma versão estável e universal)
sudo curl -L "https://github.com/docker/compose/releases/download/1.29.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose

# Dá permissão de execução
sudo chmod +x /usr/local/bin/docker-compose
```

---

## Transferir os Ficheiros do Projeto

O que falta é transferir os seus ficheiros de projeto (como o Makefile, docker-compose.yml, Dockerfiles, etc.) do seu computador host (o Linux da 42) para a VM.

Depois disso, é só construir e executar o projeto dentro da VM.

### 📂 Como Transferir os Ficheiros (O Método scp)

Copie a pasta inteira para a VM.

```bash
scp -r -P 2222 <pasta_do_seu_projeto_no_host> mde-souz@localhost:~/
```

