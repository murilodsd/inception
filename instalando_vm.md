## Configuração de Rede (VM)


## Atualizar o Sistema (Gestão de Pacotes)
```bash
su -
```
Muda para o usuário root.

```bash
apt update
```
Sincroniza a lista de pacotes disponíveis com os servidores do Debian.

```bash
apt upgrade
```
Atualiza todos os programas instalados para as suas últimas versões.

```bash
usermod -aG sudo <your_username>
```
Adiciona o seu usuário ao grupo sudo, permitindo executar comandos com privilégios administrativos.

**Instalação do VirtualBox Guest Additions (poder copiar e colar entre o host e a VM e compartilhar pastas)**

```bash
cd /media/cdrom0
```
> 💡 **Nota:** O nome da pasta pode variar. Se o comando acima falhar, use `cd /media/$USER/VBox_GAs_...`

```bash
apt install build-essential dkms
sh ./VBoxLinuxAdditions.run
```

### Configurar Copiar/Colar e Pastas Compartilhadas

#### A. Copiar e Colar Bidirecional (Clipboard)

1. Vá em **Dispositivos** → **Área de Transferência Compartilhada**
2. Selecione **Bidirecional**

#### B. Compartilhamento de Pastas (Shared Folders)

Isso permite que você acesse uma pasta da sua máquina Host (Linux) diretamente de dentro da sua VM.

1. Vá em **Dispositivos** → **Pastas Compartilhadas** → **Definições de Pastas Partilhadas...**
2. Clique no ícone de **"Adicionar nova pasta compartilhada"** (sinal de + verde)
3. **Caminho da Pasta:** Clique em "Outro" e navegue até a pasta na sua máquina Host que você deseja compartilhar (ex: `~/42_Inception`)
4. **Nome da Pasta:** Dê um nome curto (ex: `inception_shared`)
5. Marque **"Auto-mount"** e **Make Permanent** 
6. Clique em **OK**

> 💡 **Nota:** A pasta compartilhada será montada dentro da sua VM no diretório `/media/sf_<NomeDaPasta>`. No nosso exemplo: `/media/sf_inception_shared`.

#### C. Adicionar Usuário ao Grupo vboxsf (Essencial!)

Para que seu usuário normal na VM (o `mde-souz`) possa acessar a pasta compartilhada sem precisar do `sudo`, você precisa adicioná-lo ao grupo `vboxsf`:

```bash
usermod -aG vboxsf mde-souz
```

**Reinicie a máquina para aplicar as mudanças.**

---


### Instalação de Ferramentas Essenciais

```bash
sudo apt install vim
```
(ou `nano`, se preferires um editor mais simples)

```bash
sudo apt install curl wget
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
sudo ufw allow 443
```
Para tráfego HTTPS, o teu site.

```bash
sudo ufw enable
```
Liga o firewall.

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

**Atenção:** Para esta mudança ter efeito, você precisa **Reiniciar sua sessão**

### 5. 🛠️ Instalar o Docker Compose

O seu projeto Inception precisa do docker-compose para orquestrar os containers. Ele é uma ferramenta separada.

```bash
# Baixa o binário do Docker Compose (v1.29.2 é uma versão estável e universal)
sudo curl -L "https://github.com/docker/compose/releases/download/1.29.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose

# Dá permissão de execução
sudo chmod +x /usr/local/bin/docker-compose
```
Depois disso, é só construir e executar o projeto dentro da VM.

---

## Transferir os Ficheiros do Projeto ao invés de compartilhar

Vais configurar o hipervisor para dizer: "Qualquer tráfego que chegue ao meu Host na porta 2222, por favor, reencaminha-o para a porta 22 da minha VM (Guest)".

Selecione a VM e vá a **Settings (Configurações)** > **Network (Rede)**.

### Configuração do Adapter 1

Certifique-se que o **Adapter 1** está configurado da seguinte forma:

- ✅ **Enable Network Adapter** (marcado)
- **Attached to (Ligado a):** NAT

### Port Forwarding (Redirecionamento de Portas)

1. Expanda a secção **Advanced (Avançado)**
2. Clique no botão **Port Forwarding (Redirecionamento de Portas)**

#### Regra 1: Redirecionar SSH (Porta 22)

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


### 📂 Como Transferir os Ficheiros (O Método scp)

Copie a pasta inteira para a VM.

```bash
scp -r -P 2222 <pasta_do_seu_projeto_no_host> mde-souz@localhost:~/
```