@echo off
chcp 1252 >nul
setlocal EnableDelayedExpansion

:: ============================================================
:: GIT AGENT UBUNTU - MENU DE ACESSO
:: ============================================================
:: Script .bat para Windows - facilita acesso ao container
::
:: IMPORTANTE: Se voce esta usando Git Bash (MSYS2), use o
:: agent.sh em vez deste arquivo!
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
    echo    ./agent.sh
    echo.
    echo ============================================
    echo.
    pause
    exit /b 0
)

cls

echo.
echo ============================================
echo    GIT AGENT UBUNTU - PAINEL DE CONTROLE
echo ============================================
echo.

:MENU
    echo --------------------------------------------
    echo  [1]  Acessar container (docker exec)
    echo  [2]  Acessar via SSH (localhost:9922)
    echo  [3]  Abrir Monitor Web (localhost:41233)
    echo  [4]  Ver status do container
    echo  [5]  Subir/Atualizar container
    echo  [6]  Derrubar container (down)
    echo  [7]  Ver logs em tempo real
    echo  [8]  Criar volumes (primeira vez)
    echo  [9]  Reiniciar container
    echo  [10] Abrir VS Code no container (Remote-SSH)
    echo  [0]  Sair
    echo --------------------------------------------
    echo.
    set /p opcao="Escolha uma opcao: "

    if "%opcao%"=="1" goto :ACESSAR_DOCKER
    if "%opcao%"=="2" goto :ACESSAR_SSH
    if "%opcao%"=="3" goto :MONITOR
    if "%opcao%"=="4" goto :STATUS
    if "%opcao%"=="5" goto :UP
    if "%opcao%"=="6" goto :DOWN
    if "%opcao%"=="7" goto :LOGS
    if "%opcao%"=="8" goto :VOLUMES
    if "%opcao%"=="9" goto :RESTART
    if "%opcao%"=="10" goto :VSCODE
    if "%opcao%"=="0" goto :FIM
    goto :ERRO

:: ============================================================
:: OPCAO 1 - ACESSAR CONTAINER (docker exec)
:: ============================================================
:ACESSAR_DOCKER
    echo.
    echo [INFO] Tentando acessar via docker exec...
    echo.
    docker exec -it git-agent-ubuntu bash
    if errorlevel 1 (
        echo.
        echo [ERRO] Container nao esta rodando! Subindo agora...
        echo.
        timeout /t 2 /nobreak >nul
        call :UP
    )
    goto :FIM_OPCAO

:: ============================================================
:: OPCAO 2 - ACESSAR VIA SSH
:: ============================================================
:ACESSAR_SSH
    echo.
    echo [INFO] Verificando se o comando SSH esta disponivel...
    where ssh >nul 2>&1
    if errorlevel 1 (
        echo.
        echo [ERRO] Comando SSH nao encontrado no Windows!
        echo.
        echo ============================================
        echo  COMO INSTALAR SSH NO WINDOWS:
        echo ============================================
        echo.
        echo  Opcao 1 - Windows 10/11 (mais facil):
        echo  1. Abra o PowerShell como ADMINISTRADOR
        echo  2. Execute: Add-WindowsCapability -Online -Name OpenSSH.Client~~~~0.0.1.0
        echo  3. Reinicie o terminal
echo.
        echo  Opcao 2 - Git for Windows:
        echo  1. Instale o Git for Windows (https://git-scm.com)
        echo  2. Reinicie o terminal
echo.
        echo  Opcao 3 - Use o docker exec (opcao 1 do menu)
        echo  que nao precisa de SSH instalado!
        echo.
        echo ============================================
        goto :FIM_OPCAO
    )

    echo.
    echo [INFO] Limpando chaves antigas do known_hosts para localhost:9922...
    ssh-keygen -R [localhost]:9922 >nul 2>&1 || echo [INFO] Nenhuma chave antiga encontrada.
    echo [INFO] Tentando acessar via SSH na porta 9922...
    echo [INFO] Usuario: agent | Senha: agent123 (ou a do .env)
    echo.
    ssh agent@localhost -p 9922
    if errorlevel 1 (
        echo.
        echo [AVISO] SSH falhou. Verifique se o container esta rodando.
        echo.
    )
    goto :FIM_OPCAO

:: ============================================================
:: OPCAO 3 - MONITOR WEB
:: ============================================================
:MONITOR
    echo.
    echo [INFO] Abrindo Monitor Web no navegador...
    echo [INFO] URL: http://localhost:41233
    echo.
    start "" "http://localhost:41233"
    echo [OK] Navegador aberto.
    goto :FIM_OPCAO

:: ============================================================
:: OPCAO 4 - STATUS
:: ============================================================
:STATUS
    echo.
    echo [STATUS] CONTAINER
    echo ============================================
    docker compose ps
    echo.
    echo [STATUS] VOLUMES DOCKER
    echo ============================================
    docker volume ls | findstr "git_agent"
    echo.
    echo [STATUS] REDES DOCKER
    echo ============================================
    docker network ls | findstr "git-agent"
    echo.
    goto :FIM_OPCAO

:: ============================================================
:: OPCAO 4 - SUBIR CONTAINER
:: ============================================================
:UP
    echo.
    echo [INFO] Subindo container (docker compose up -d --build)...
    echo.
    docker compose up -d --build
    if errorlevel 1 (
        echo.
        echo [ERRO] Falha ao subir! Verifique se o Docker Desktop esta aberto.
        echo.
        echo [INFO] Tentando abrir Docker Desktop automaticamente...
        start "" "C:\Program Files\Docker\Docker\Docker Desktop.exe"
        echo [INFO] Aguarde 30 segundos enquanto o Docker inicializa...
        timeout /t 30 /nobreak >nul
        echo [INFO] Tentando novamente...
        docker compose up -d --build
    ) else (
        echo.
        echo [OK] Container iniciado com sucesso!
        echo [INFO] SSH: ssh agent@localhost -p 9922
        echo [INFO] Monitor: http://localhost:41233
        echo [INFO] API: http://localhost:9090
        echo [INFO] Hermes: http://localhost:9091
        echo [INFO] Memoria: %CONTAINER_MEMORY_LIMIT:-4g% (Limite) / %CONTAINER_MEMORY_RESERVATION:-2g% (Reserva)
        echo.
    )
    goto :FIM_OPCAO

:: ============================================================
:: OPCAO 5 - DERRUBAR CONTAINER
:: ============================================================
:DOWN
    echo.
    echo [INFO] Derrubando container...
    docker compose down
    echo.
    echo [OK] Container parado.
    goto :FIM_OPCAO

:: ============================================================
:: OPCAO 6 - LOGS
:: ============================================================
:LOGS
    echo.
    echo [INFO] Logs em tempo real (Ctrl+C para sair)...
    echo.
    docker compose logs -f
    goto :FIM_OPCAO

:: ============================================================
:: OPCAO 7 - CRIAR VOLUMES
:: ============================================================
:VOLUMES
    echo.
    echo [INFO] Criando volumes externos...
    docker volume create git_agent_data
    docker volume create git_agent_ssh
    docker volume create git_agent_logs
    echo.
    echo [OK] Volumes criados/verificados.
    goto :FIM_OPCAO

:: ============================================================
:: OPCAO 8 - REINICIAR
:: ============================================================
:RESTART
    echo.
    echo [INFO] Reiniciando container...
    docker compose restart
    echo.
    echo [OK] Container reiniciado.
    goto :FIM_OPCAO

:: ============================================================
:: OPCAO 9 - ABRIR VS CODE REMOTO
:: ============================================================
:VSCODE
    echo.
    echo [INFO] Abrindo VS Code com conexao SSH ao container...
    echo.
    echo [AVISO] Certifique-se de que a extensao "Remote - SSH" esta instalada.
    echo.
    if not exist "%USERPROFILE%\.ssh" mkdir "%USERPROFILE%\.ssh"
    
    echo Host git-agent-ubuntu>> "%USERPROFILE%\.ssh\config"
    echo     HostName localhost>> "%USERPROFILE%\.ssh\config"
    echo     Port 9922>> "%USERPROFILE%\.ssh\config"
    echo     User agent>> "%USERPROFILE%\.ssh\config"
    echo     StrictHostKeyChecking no>> "%USERPROFILE%\.ssh\config"
    echo     UserKnownHostsFile /dev/null>> "%USERPROFILE%\.ssh\config"
    echo.>> "%USERPROFILE%\.ssh\config"
    
    echo [OK] Configuracao SSH salva em %USERPROFILE%\.ssh\config
    echo [INFO] Abrindo VS Code...
    code --remote ssh-remote+git-agent-ubuntu /opt/agents
    goto :FIM_OPCAO

:: ============================================================
:: ERRO / OPCAO INVALIDA
:: ============================================================
:ERRO
    echo.
    echo [ERRO] Opcao invalida! Tente novamente.
    goto :FIM_OPCAO

:: ============================================================
:: FINAL DA OPCAO
:: ============================================================
:FIM_OPCAO
    echo.
    echo --------------------------------------------
    pause
    cls
    goto :MENU

:: ============================================================
:: SAIR
:: ============================================================
:FIM
    echo.
    echo [INFO] Ate logo!
    echo.
    endlocal
    exit /b 0
