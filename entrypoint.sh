#!/bin/bash
set -e

# ============================================================
# FUNÇÃO: Monitorar processos em background
# Se um processo morrer, o container inteiro morhe (set -e)
# ============================================================

# Iniciar SSH
if [ ! -d /var/run/sshd ]; then
    mkdir -p /var/run/sshd
fi

# Gerar chaves de host SSH se não existirem
if [ ! -f /etc/ssh/ssh_host_rsa_key ]; then
    ssh-keygen -A
fi

echo "[AGENT-UBUNTU] Iniciando SSH na porta 9922..."
/usr/sbin/sshd

# ============================================================
# Iniciar ZeroTier One (VPN P2P)
# ============================================================
if command -v zerotier-one &> /dev/null; then
    echo "[AGENT-UBUNTU] Iniciando ZeroTier One daemon..."
    
    # Criar diretório de runtime se necessário
    mkdir -p /var/run/zerotier-one
    
    # Iniciar o daemon em background
    /usr/sbin/zerotier-one -d &
    ZT_PID=$!
    
    # Aguardar o daemon inicializar
    sleep 5
    
    # Verificar se o daemon iniciou
    if ps -p $ZT_PID > /dev/null 2>&1; then
        echo "[AGENT-UBUNTU] ZeroTier One daemon iniciado (PID: $ZT_PID)"
        
        # Conectar à rede configurada
        if [ -n "$ZEROTIER_NETWORK_ID" ] && [ "$ZEROTIER_NETWORK_ID" != "sua-rede-zerotier-aqui" ]; then
            echo "[AGENT-UBUNTU] Conectando à rede ZeroTier: $ZEROTIER_NETWORK_ID"
            zerotier-cli join "$ZEROTIER_NETWORK_ID" || echo "[AGENT-UBUNTU] Aviso: Falha ao conectar à rede ZeroTier (pode ser necessário autorizar no painel)"
            
            # Mostrar status
            sleep 2
            echo "[AGENT-UBUNTU] Status ZeroTier:"
            zerotier-cli status || true
        else
            echo "[AGENT-UBUNTU] ZeroTier One iniciado. Configure ZEROTIER_NETWORK_ID no .env para auto-conectar."
            echo "[AGENT-UBUNTU] Use: zerotier-cli join <NETWORK_ID>"
        fi
    else
        echo "[AGENT-UBUNTU] AVISO: ZeroTier One daemon não iniciou corretamente."
    fi
else
    echo "[AGENT-UBUNTU] ZeroTier One não instalado (opcional)."
fi

# ============================================================
# Verificar instalações base
# ============================================================
echo "[AGENT-UBUNTU] Verificando instalações base..."
echo "[AGENT-UBUNTU] Git: $(git --version 2>/dev/null || echo 'N/A')"
echo "[AGENT-UBUNTU] Python: $(python3 --version 2>/dev/null || echo 'N/A')"
echo "[AGENT-UBUNTU] Node.js: $(node --version 2>/dev/null || echo 'N/A')"
echo "[AGENT-UBUNTU] NPM: $(npm --version 2>/dev/null || echo 'N/A')"

# ============================================================
# Verificar agentes Git (Hermes + OpenCode)
# ============================================================
echo "[AGENT-UBUNTU] Verificando agentes instalados..."
if command -v hermes &> /dev/null; then
    echo "[AGENT-UBUNTU] Hermes: $(hermes --version 2>/dev/null || echo 'Instalado')"
else
    echo "[AGENT-UBUNTU] Hermes: N/A (instalar: curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash)"
fi

if command -v opencode &> /dev/null || command -v opencode-ai &> /dev/null; then
    echo "[AGENT-UBUNTU] OpenCode: Instalado (npm i -g opencode-ai)"
else
    echo "[AGENT-UBUNTU] OpenCode: N/A (instalar: npm i -g opencode-ai)"
fi

# ============================================================
# Verificar tamanho do volume
# ============================================================
if [ -n "$VOLUME_MAX_SIZE" ]; then
    echo "[AGENT-UBUNTU] Volume máximo configurado: ${VOLUME_MAX_SIZE}GB"
fi

# ============================================================
# Mensagens de status
# ============================================================
# Iniciar monitor web
if [ -f /monitor.js ]; then
    echo "[AGENT-UBUNTU] Iniciando monitor web na porta 41233..."
    node /monitor.js &
    sleep 2
    echo "[AGENT-UBUNTU] Monitor disponível em: http://localhost:41233"
fi

echo "[AGENT-UBUNTU] Container iniciado com sucesso!"
echo "[AGENT-UBUNTU] SSH disponível na porta 9922"
echo "[AGENT-UBUNTU] Monitor web disponível na porta 41233"
echo "[AGENT-UBUNTU] Diretório de agentes: /opt/agents"
echo "[AGENT-UBUNTU] Usuário: agent (senha padrão: agent123)"
echo "[AGENT-UBUNTU] Use 'docker exec -it <container> bash' para acesso local"

# ============================================================
# MANTER CONTAINER VIVO - Monitorar processos
# ============================================================
# Loop infinito que verifica se os processos principais estão rodando
while true; do
    # Verificar SSH
    if ! pgrep -x "sshd" > /dev/null; then
        echo "[AGENT-UBUNTU] AVISO: SSH caiu! Reiniciando..."
        /usr/sbin/sshd
    fi
    
    # Verificar ZeroTier
    if command -v zerotier-one &> /dev/null; then
        if ! pgrep -x "zerotier-one" > /dev/null; then
            echo "[AGENT-UBUNTU] AVISO: ZeroTier caiu! Reiniciando..."
            /usr/sbin/zerotier-one -d &
        fi
    fi
    
    sleep 30
done
