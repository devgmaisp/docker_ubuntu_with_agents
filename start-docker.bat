@echo off
chcp 1252 >nul
setlocal

:: ============================================================
:: START DOCKER + GIT AGENT - SCRIPT DE INICIALIZACAO RAPIDA
:: ============================================================
:: Este script:
::  1. Verifica se o Docker Desktop esta rodando
::  2. Se nao estiver, abre automaticamente e aguarda
::  3. Cria os volumes (se nao existirem)
::  4. Sobe o container
::  5. Mostra informacoes de acesso
::
:: IMPORTANTE: Se voce esta usando Git Bash (MSYS2), use o
:: start-docker.sh em vez deste arquivo!
:: ============================================================

:: Detectar se esta rodando no Git Bash (MSYS2)
if "%TERM%"=="msys" (
    echo.
    echo ============================================
    echo  [AVISO] Voce esta usando Git Bash!
    echo ============================================
    echo.
    echo  Este arquivo .bat NAO funciona bem no Git Bash.
    echo.
    echo  Use o script feito para Git Bash:
    echo    ./start-docker.sh
    echo.
    echo ============================================
    echo.
    pause
    exit /b 0
)

cls

echo.
echo ============================================
echo     INICIALIZADOR DOCKER + GIT AGENT UBUNTU
echo ============================================
echo.

:: ============================================================
:: 1. VERIFICAR SE DOCKER ESTA RODANDO
:: ============================================================
echo [INFO] Verificando se o Docker esta rodando...
docker ps >nul 2>&1
if errorlevel 1 (
    echo [AVISO] Docker nao esta rodando!
    echo [INFO] Abrindo Docker Desktop...
    echo.
    start "" "C:\Program Files\Docker\Docker\Docker Desktop.exe"
    
    echo [INFO] Aguardando Docker iniciar...
    echo        (Isso pode levar 30-60 segundos no Windows)
    echo.
    
    :WAIT_DOCKER
        timeout /t 5 /nobreak >nul
        docker ps >nul 2>&1
        if errorlevel 1 (
            echo [INFO] Ainda inicializando...
            goto :WAIT_DOCKER
        )
    echo [OK] Docker esta pronto!
    echo.
) else (
    echo [OK] Docker ja esta rodando!
    echo.
)

:: ============================================================
:: 2. CRIAR VOLUMES (se necessario)
:: ============================================================
echo [INFO] Verificando volumes...
docker volume inspect git_agent_data >nul 2>&1 || docker volume create git_agent_data
docker volume inspect git_agent_ssh >nul 2>&1 || docker volume create git_agent_ssh
docker volume inspect git_agent_logs >nul 2>&1 || docker volume create git_agent_logs
echo [OK] Volumes OK!
echo.

:: ============================================================
:: 3. SUBIR CONTAINER
:: ============================================================
echo [INFO] Subindo container (docker compose up -d --build)...
docker compose up -d --build
if errorlevel 1 (
    echo.
    echo [ERRO] Erro ao subir o container!
    echo [INFO] Verifique: docker-compose.yml, Dockerfile, .env
    echo.
    pause
    exit /b 1
)

:: ============================================================
:: 4. INFORMACOES DE ACESSO
:: ============================================================
cls

echo.
echo ============================================
echo          CONTAINER INICIADO!
echo ============================================
echo.
echo [INFO] Nome:        git-agent-ubuntu
echo [INFO] Imagem:      ubuntu:24.04
echo [INFO] Memoria:     %CONTAINER_MEMORY_LIMIT:-4g% (Limite) / %CONTAINER_MEMORY_RESERVATION:-2g% (Reserva)
echo [INFO] CPU:         %CONTAINER_CPU_LIMIT:-4.0% nucleos
echo.

echo ============================================
echo  FORMAS DE ACESSO:
echo ============================================
echo.
echo 1. DOCKER EXEC (mais rapido - recomendado):
echo    docker exec -it git-agent-ubuntu bash
echo.
echo 2. SSH (acesso remoto):
echo    ssh agent@localhost -p 9922
echo    Senha: agent123
echo.
echo 3. MONITOR WEB (painel visual):
echo    http://localhost:41233
echo.
echo 4. PAINEL INTERATIVO:
echo    Execute: agent.bat
echo.
echo 5. VS CODE (Remote-SSH):
echo    Host: localhost:9922
echo    User: agent
echo.
echo ============================================
echo  DIRETORIOS IMPORTANTES:
echo ============================================
echo    /opt/agents       - Projetos e repositorios
echo    /home/agent/.ssh  - Chaves SSH
echo    /var/log          - Logs do sistema
echo.
echo ============================================
echo  PORTAS:
echo ============================================
echo    9922 - SSH (nao-padrao)
echo    9090 - OpenCode Copilot / API
echo    9091 - Hermes / Servicos auxiliares
echo    41233 - Monitor web interno
echo.
echo ============================================
echo.
:: ============================================================
:: 5. PERGUNTAR SE QUER ACESSAR
:: ============================================================
set /p acessar="Deseja acessar o container agora? [S/N]: "
if /i "%acessar%"=="S" (
    echo.
    echo [INFO] Acessando container...
    docker exec -it git-agent-ubuntu bash
)

echo.
echo [INFO] Script finalizado.
echo.

pause

endlocal
exit /b 0
