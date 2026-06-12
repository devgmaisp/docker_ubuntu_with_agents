#!/bin/bash

# ============================================================
# GIT AGENT UBUNTU - MENU DE ACESSO (Git Bash / MSYS2)
# ============================================================
# Script .sh para Git Bash - facilita acesso ao container

# Cores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

show_header() {
    clear
    echo ""
    echo "============================================"
    echo "    GIT AGENT UBUNTU - PAINEL DE CONTROLE"
    echo "============================================"
    echo ""
}

show_menu() {
    echo "--------------------------------------------"
    echo "  [1]  Acessar container (docker exec)"
    echo "  [2]  Acessar via SSH (localhost:9922)"
    echo "  [3]  Abrir Monitor Web (localhost:41233)"
    echo "  [4]  Ver status do container"
    echo "  [5]  Subir/Atualizar container"
    echo "  [6]  Derrubar container (down)"
    echo "  [7]  Ver logs em tempo real"
    echo "  [8]  Criar volumes (primeira vez)"
    echo "  [9]  Reiniciar container"
    echo "  [10] Abrir VS Code no container (Remote-SSH)"
    echo "  [0]  Sair"
    echo "--------------------------------------------"
    echo ""
}

access_docker() {
    echo ""
    echo -e "${BLUE}[INFO]${NC} Tentando acessar via docker exec..."
    echo ""
    docker exec -it git-agent-ubuntu bash
    if [ $? -ne 0 ]; then
        echo ""
        echo -e "${RED}[ERRO]${NC} Container nao esta rodando! Subindo agora..."
        echo ""
        sleep 2
        up_container
    fi
}

access_ssh() {
    echo ""
    echo -e "${BLUE}[INFO]${NC} Verificando se o comando SSH esta disponivel..."
    if ! command -v ssh &> /dev/null; then
        echo ""
        echo -e "${RED}[ERRO]${NC} Comando SSH nao encontrado!"
        echo ""
        echo "============================================"
        echo "  COMO INSTALAR SSH NO WINDOWS:"
        echo "============================================"
        echo ""
        echo "  Opcao 1 - Windows 10/11 (mais facil):"
        echo "    1. Abra o PowerShell como ADMINISTRADOR"
        echo "    2. Execute: Add-WindowsCapability -Online -Name OpenSSH.Client~~~~0.0.1.0"
        echo "    3. Reinicie o terminal"
        echo ""
        echo "  Opcao 2 - Git for Windows:"
        echo "    1. Instale o Git for Windows (https://git-scm.com)"
        echo "    2. Reinicie o terminal"
        echo ""
        echo "  Opcao 3 - Use o docker exec (opcao 1 do menu)"
        echo "    que nao precisa de SSH instalado!"
        echo ""
        echo "============================================"
        return
    fi

    echo ""
    echo -e "${BLUE}[INFO]${NC} Limpando chaves antigas do known_hosts para localhost:9922..."
    ssh-keygen -R [localhost]:9922 2>/dev/null || true
    echo -e "${BLUE}[INFO]${NC} Tentando acessar via SSH na porta 9922..."
    echo -e "${BLUE}[INFO]${NC} Usuario: agent | Senha: agent123 (ou a do .env)"
    echo ""
    ssh agent@localhost -p 9922
    if [ $? -ne 0 ]; then
        echo ""
        echo -e "${YELLOW}[AVISO]${NC} SSH falhou. Verifique se o container esta rodando."
        echo ""
    fi
}

open_monitor() {
    echo ""
    echo -e "${BLUE}[INFO]${NC} Abrindo Monitor Web no navegador..."
    echo -e "${BLUE}[INFO]${NC} URL: http://localhost:41233"
    echo ""
    
    # Tentar abrir no navegador padrao (Windows/Git Bash)
    if command -v start &> /dev/null; then
        start http://localhost:41233
    elif command -v xdg-open &> /dev/null; then
        xdg-open http://localhost:41233
    elif command -v open &> /dev/null; then
        open http://localhost:41233
    else
        echo -e "${YELLOW}[AVISO]${NC} Nao foi possivel abrir o navegador automaticamente."
        echo -e "${BLUE}[INFO]${NC} Acesse manualmente: http://localhost:41233"
    fi
    
    echo -e "${GREEN}[OK]${NC} Navegador aberto (ou copie o URL acima)."
}

show_status() {
    echo ""
    echo -e "${BLUE}[STATUS]${NC} CONTAINER"
    echo "============================================"
    docker compose ps
    echo ""
    echo -e "${BLUE}[STATUS]${NC} VOLUMES DOCKER"
    echo "============================================"
    docker volume ls | grep "git_agent"
    echo ""
    echo -e "${BLUE}[STATUS]${NC} REDES DOCKER"
    echo "============================================"
    docker network ls | grep "git-agent"
    echo ""
}

up_container() {
    echo ""
    echo -e "${BLUE}[INFO]${NC} Subindo container (docker compose up -d --build)..."
    echo ""
    docker compose up -d --build
    if [ $? -ne 0 ]; then
        echo ""
        echo -e "${RED}[ERRO]${NC} Falha ao subir! Verifique se o Docker Desktop esta aberto."
        echo ""
        echo -e "${BLUE}[INFO]${NC} Tentando abrir Docker Desktop automaticamente..."
        
        # Tentar abrir Docker Desktop no Windows
        if [ -f "/c/Program Files/Docker/Docker/Docker Desktop.exe" ]; then
            "/c/Program Files/Docker/Docker/Docker Desktop.exe" &
        fi
        
        echo -e "${BLUE}[INFO]${NC} Aguarde 30 segundos enquanto o Docker inicializa..."
        sleep 30
        echo -e "${BLUE}[INFO]${NC} Tentando novamente..."
        docker compose up -d --build
    else
        echo ""
        echo -e "${GREEN}[OK]${NC} Container iniciado com sucesso!"
        echo -e "${BLUE}[INFO]${NC} SSH: ssh agent@localhost -p 9922"
        echo -e "${BLUE}[INFO]${NC} Monitor: http://localhost:41233"
        echo -e "${BLUE}[INFO]${NC} API: http://localhost:9090"
        echo -e "${BLUE}[INFO]${NC} Hermes: http://localhost:9091"
        echo ""
    fi
}

down_container() {
    echo ""
    echo -e "${BLUE}[INFO]${NC} Derrubando container..."
    docker compose down
    echo ""
    echo -e "${GREEN}[OK]${NC} Container parado."
}

show_logs() {
    echo ""
    echo -e "${BLUE}[INFO]${NC} Logs em tempo real (Ctrl+C para sair)..."
    echo ""
    docker compose logs -f
}

create_volumes() {
    echo ""
    echo -e "${BLUE}[INFO]${NC} Criando volumes externos..."
    docker volume create git_agent_data
    docker volume create git_agent_ssh
    docker volume create git_agent_logs
    echo ""
    echo -e "${GREEN}[OK]${NC} Volumes criados/verificados."
}

restart_container() {
    echo ""
    echo -e "${BLUE}[INFO]${NC} Reiniciando container..."
    docker compose restart
    echo ""
    echo -e "${GREEN}[OK]${NC} Container reiniciado."
}

open_vscode() {
    echo ""
    echo -e "${BLUE}[INFO]${NC} Abrindo VS Code com conexao SSH ao container..."
    echo ""
    echo -e "${YELLOW}[AVISO]${NC} Certifique-se de que a extensao 'Remote - SSH' esta instalada."
    echo ""
    
    mkdir -p ~/.ssh
    
    # Adicionar configuracao SSH
    if ! grep -q "git-agent-ubuntu" ~/.ssh/config 2>/dev/null; then
        echo "" >> ~/.ssh/config
        echo "Host git-agent-ubuntu" >> ~/.ssh/config
        echo "    HostName localhost" >> ~/.ssh/config
        echo "    Port 9922" >> ~/.ssh/config
        echo "    User agent" >> ~/.ssh/config
        echo "    StrictHostKeyChecking no" >> ~/.ssh/config
        echo "    UserKnownHostsFile /dev/null" >> ~/.ssh/config
    fi
    
    echo -e "${GREEN}[OK]${NC} Configuracao SSH salva em ~/.ssh/config"
    echo -e "${BLUE}[INFO]${NC} Abrindo VS Code..."
    code --remote ssh-remote+git-agent-ubuntu /opt/agents
}

# ============================================================
# LOOP PRINCIPAL
# ============================================================
while true; do
    show_header
    show_menu
    
    read -p "  Escolha uma opcao: " opcao
    
    case $opcao in
        1) access_docker ;;
        2) access_ssh ;;
        3) open_monitor ;;
        4) show_status ;;
        5) up_container ;;
        6) down_container ;;
        7) show_logs ;;
        8) create_volumes ;;
        9) restart_container ;;
        10) open_vscode ;;
        0) 
            echo ""
            echo -e "${BLUE}[INFO]${NC} Ate logo!"
            echo ""
            exit 0
            ;;
        *)
            echo ""
            echo -e "${RED}[ERRO]${NC} Opcao invalida! Tente novamente."
            ;;
    esac
    
    echo ""
    echo "--------------------------------------------"
    read -p "  Pressione Enter para continuar..."
    clear
done
