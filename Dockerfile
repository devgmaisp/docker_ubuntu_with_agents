FROM ubuntu:24.04

# Evitar prompts interativos durante build
ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

# Argumentos configuráveis
ARG SSH_USER=agent
ARG SSH_PORT=9922
ARG SSH_PASSWORD=agent123

# Instalar dependências base e limpar cache
RUN apt-get update && apt-get install -y --no-install-recommends \
    openssh-server \
    git \
    curl \
    ca-certificates \
    nano \
    sudo \
    python3 \
    python3-pip \
    python3-venv \
    iproute2 \
    iptables \
    net-tools \
    gnupg \
    build-essential \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Instalar Node.js 24.x via NodeSource
RUN curl -fsSL https://deb.nodesource.com/setup_24.x | bash - && \
    apt-get install -y --no-install-recommends nodejs && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Dependencias para terminal web (ws + node-pty)
ENV NODE_PATH=/usr/lib/node_modules
RUN npm install -g ws node-pty

# Verificar instalações base
RUN echo "=== Verificando instalações base ===" && \
    git --version && \
    python3 --version && \
    node --version && \
    npm --version

# Instalar ZeroTier One
RUN curl -s https://install.zerotier.com | bash && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Instalar Hermes (Nous Research)
# Nota: Dockerfile executa como root por padrao, sudo nao necessario
RUN curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash || \
    (echo "[AVISO] Falha ao instalar Hermes - pode ser instalado manualmente depois" && \
     mkdir -p /opt/hermes)

# Instalar OpenCode Copilot (global via npm)
# Nota: Dockerfile executa como root, sudo nao necessario
RUN npm i -g opencode-ai || \
    (echo "[AVISO] Falha ao instalar OpenCode - pode ser instalado manualmente depois" && \
     mkdir -p /opt/opencode)

# Configurar SSH
RUN mkdir -p /var/run/sshd && \
    sed -i 's/#Port 22/Port 9922/' /etc/ssh/sshd_config && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin no/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config && \
    sed -i 's/#PubkeyAuthentication yes/PubkeyAuthentication yes/' /etc/ssh/sshd_config && \
    sed -i 's/#AllowAgentForwarding yes/AllowAgentForwarding yes/' /etc/ssh/sshd_config && \
    echo "AllowUsers ${SSH_USER}" >> /etc/ssh/sshd_config && \
    echo "ClientAliveInterval 60" >> /etc/ssh/sshd_config && \
    echo "ClientAliveCountMax 3" >> /etc/ssh/sshd_config

# Criar usuário do agente
RUN useradd -m -s /bin/bash -G sudo ${SSH_USER} && \
    echo "${SSH_USER}:${SSH_PASSWORD}" | chpasswd && \
    mkdir -p /home/${SSH_USER}/.ssh && \
    chmod 700 /home/${SSH_USER}/.ssh && \
    chown -R ${SSH_USER}:${SSH_USER} /home/${SSH_USER}/.ssh

# Diretório de trabalho para agentes
RUN mkdir -p /opt/agents && \
    chown -R ${SSH_USER}:${SSH_USER} /opt/agents

# Copiar scripts
COPY entrypoint.sh /entrypoint.sh
COPY monitor.js /monitor.js
RUN chmod +x /entrypoint.sh /monitor.js

# Expor portas não-padrão
# 9922 - SSH
# 9090 - OpenCode / API local
# 9091 - Hermes / serviços auxiliares
EXPOSE 9922 9090 9091

WORKDIR /opt/agents

ENTRYPOINT ["/entrypoint.sh"]
