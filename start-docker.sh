#!/bin/bash

# ============================================================
# START DOCKER + GIT AGENT - SCRIPT DE INICIALIZACAO RAPIDA
# ============================================================
# Este script:
#  1. Verifica se o Docker Desktop esta rodando
#  2. Se nao estiver, abre automaticamente e aguarda
#  3. Cria os volumes (se nao existirem)
#  4. Sobe o container
#  5. Mostra informacoes de acesso

# Cores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

clear

echo ""
echo "============================================"
echo "     INICIALIZADOR DOCKER + GIT AGENT UBUNTU"
echo "============================================"
echo ""

# ============================================================
# 1. VERIFICAR SE DOCKER ESTA RODANDO
# ============================================================
echo -e "${BLUE}[INFO]${NC} Verificando se o Docker esta rodando..."
if ! docker ps &>/dev/null; then
    echo -e "${YELLOW}[AVISO]${NC} Docker nao esta rodando!"
    echo -e "${BLUE}[INFO]${NC} Abrindo Docker Desktop..."
    echo ""
    
    # Tentar abrir Docker Desktop no Windows
    if [ -f "/c/Program Files/Docker/Docker/Docker Desktop.exe" ]; then
        "/c/Program Files/Docker/Docker/Docker Desktop.exe" &
    fi
    
    echo -e "${BLUE}[INFO]${NC} Aguardando Docker iniciar..."
    echo "       (Isso pode levar 30-60 segundos no Windows)"
    echo ""
    
    while ! docker ps &>/dev/null; do
        echo -e "${BLUE}[INFO]${NC} Ainda inicializando..."
        sleep 5
    done
    
    echo -e "${GREEN}[OK]${NC} Docker esta pronto!"
    echo ""
else
    echo -e "${GREEN}[OK]${NC} Docker ja esta rodando!"
    echo ""
fi

# ============================================================
# 2. CRIAR VOLUMES (se necessario)
# ============================================================
echo -e "${BLUE}[INFO]${NC} Verificando volumes..."
docker volume inspect git_agent_data &>/dev/null || docker volume create git_agent_data
docker volume inspect git_agent_ssh &>/dev/null || docker volume create git_agent_ssh
docker volume inspect git_agent_logs &>/dev/null || docker volume create git_agent_logs
echo -e "${GREEN}[OK]${NC} Volumes OK!"
echo ""

# ============================================================
# 3. SUBIR CONTAINER
# ============================================================
echo -e "${BLUE}[INFO]${NC} Subindo container (docker compose up -d --build)..."
echo ""
docker compose up -d --build
if [ $? -ne 0 ]; then
    echo ""
    echo -e "${RED}[ERRO]${NC} Erro ao subir o container!"
    echo -e "${BLUE}[INFO]${NC} Verifique: docker-compose.yml, Dockerfile, .env"
    echo ""
    read -p "Pressione Enter para sair..."
    exit 1
fi

# ============================================================
# 4. INFORMACOES DE ACESSO
# ============================================================
clear

echo ""
echo "============================================"
echo "          CONTAINER INICIADO!"
echo "============================================"
echo ""
echo "[INFO] Nome:        git-agent-ubuntu"
echo "[INFO] Imagem:      ubuntu:24.04"
echo ""
echo "============================================"
echo "  FORMAS DE ACESSO:"
echo "============================================"
echo ""
echo "1. DOCKER EXEC (mais rapido - recomendado):"
echo "   docker exec -it git-agent-ubuntu bash"
echo ""
echo "2. SSH (acesso remoto):"
echo "   ssh agent@localhost -p 9922"
echo "   Senha: agent123"
echo ""
echo "3. MONITOR WEB (painel visual):"
echo "   http://localhost:41233"
echo ""
echo "4. PAINEL INTERATIVO:"
echo "   Execute: ./agent.sh"
echo ""
echo "5. VS CODE (Remote-SSH):"
echo "   Host: localhost:9922"
echo "   User: agent"
echo ""
echo "============================================"
echo "  DIRETORIOS IMPORTANTES:"
echo "============================================"
echo "   /opt/agents       - Projetos e repositorios"
echo "   /home/agent/.ssh  - Chaves SSH"
echo "   /var/log          - Logs do sistema"
echo ""
echo "============================================"
echo "  PORTAS:"
echo "============================================"
echo "   9922 - SSH (nao-padrao)"
echo "   9090 - OpenCode Copilot / API"
echo "   9091 - Hermes / Servicos auxiliares"
echo "   41233 - Monitor web interno"
echo ""
echo "============================================"
echo ""

# ============================================================
# 5. PERGUNTAR SE QUER ACESSAR
# ============================================================
read -p "Deseja acessar o container agora? [S/N]: " acessar
if [[ "$acessar" =~ ^[Ss]$ ]]; then
    echo ""
    echo -e "${BLUE}[INFO]${NC} Acessando container..."
    docker exec -it git-agent-ubuntu bash
fi

echo ""
echo -e "${BLUE}[INFO]${NC} Script finalizado."
echo ""

read -p "Pressione Enter para sair..."
