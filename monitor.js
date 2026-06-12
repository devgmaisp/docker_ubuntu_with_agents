#!/usr/bin/env node
/**
 * Monitor do container Git Agent Ubuntu
 * Servidor HTTP + WebSocket na porta 41233 com terminal web (xterm.js + node-pty)
 *
 * Uso: node monitor.js
 * Acesse: http://localhost:41233
 * Terminal: http://localhost:41233/terminal
 */

const http = require('http');
const { execSync } = require('child_process');
const os = require('os');
const fs = require('fs');

const PORT = 41233;

// --- Carregar modulos opcionais para terminal web ---
let WebSocketServer = null;
let ptyModule = null;
try {
  WebSocketServer = require('ws').WebSocketServer;
  ptyModule = require('node-pty');
} catch (e) {
  console.warn('[MONITOR] Modulos ws/node-pty nao disponiveis. Terminal web desabilitado.');
}

// --- Utilitarios ---

function runCmd(cmd, def = 'N/A') {
  try {
    return execSync(cmd, { encoding: 'utf8', timeout: 5000 }).trim();
  } catch {
    return def;
  }
}

function checkProcess(name) {
  try {
    execSync(`pgrep -x ${name}`, { timeout: 2000 });
    return true;
  } catch {
    return false;
  }
}

function getMemInfo() {
  try {
    const total = os.totalmem() / 1024 / 1024 / 1024;
    const free = os.freemem() / 1024 / 1024 / 1024;
    const used = total - free;
    const pct = (used / total * 100).toFixed(0);
    return `${used.toFixed(1)}GB / ${total.toFixed(1)}GB (${pct}%)`;
  } catch {
    return 'N/A';
  }
}

function getDiskInfo() {
  try {
    const out = runCmd("df -h /opt/agents | tail -1");
    const parts = out.split(/\s+/);
    if (parts.length >= 6) {
      const used = parts[parts.length - 4] || parts[2];
      const total = parts[parts.length - 5] || parts[1];
      const pct = parts[parts.length - 2] || parts[4];
      return `${used} usado / ${total} total (${pct})`;
    }
    return out;
  } catch {
    return 'N/A';
  }
}

function getUptime() {
  try {
    const data = fs.readFileSync('/proc/uptime', 'utf8');
    const seconds = parseFloat(data.split(' ')[0]);
    const h = Math.floor(seconds / 3600);
    const m = Math.floor((seconds % 3600) / 60);
    return `${h}h ${m}m`;
  } catch {
    try {
      const uptime = os.uptime();
      const h = Math.floor(uptime / 3600);
      const m = Math.floor((uptime % 3600) / 60);
      return `${h}h ${m}m`;
    } catch {
      return 'N/A';
    }
  }
}

function getLoadAvg() {
  try {
    const load = os.loadavg();
    return `${load[0].toFixed(2)} / ${load[1].toFixed(2)} / ${load[2].toFixed(2)}`;
  } catch {
    return 'N/A';
  }
}

function getVersions() {
  return {
    git: runCmd('git --version'),
    python: runCmd('python3 --version'),
    node: runCmd('node --version'),
    npm: runCmd('npm --version')
  };
}

function getEnvRows() {
  const keys = [
    'ZEROTIER_NETWORK_ID', 'VOLUME_MAX_SIZE', 'CONTAINER_MEMORY_LIMIT',
    'CONTAINER_CPU_LIMIT', 'SSH_PORT', 'AGENT_HOME', 'AGENT_WORKSPACE',
    'HERMES_WORKSPACE', 'HERMES_MODEL',
    'OPENCODE_WORKSPACE', 'OPENCODE_MODEL', 'OPENCODE_AUTO_COMMIT',
    'NODE_ENV', 'TZ'
  ];
  return keys.map(k => {
    let v = process.env[k] || 'N/A';
    if (/KEY|TOKEN|SECRET|PASSWORD/i.test(k)) v = v ? '***' : 'N/A';
    return `<tr><td>${k}</td><td>${v}</td></tr>`;
  }).join('\n');
}

// --- Estilos CSS compartilhados ---
function sharedStyles() {
  return `* { box-sizing: border-box; margin: 0; padding: 0; }
body {
  font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
  background: #0d1117;
  color: #c9d1d9;
  padding: 20px;
  line-height: 1.6;
}
.container { max-width: 900px; margin: 0 auto; }
h1 {
  color: #58a6ff;
  border-bottom: 2px solid #30363d;
  padding-bottom: 10px;
  margin-bottom: 20px;
  font-size: 1.8rem;
}
h2 {
  color: #58a6ff;
  margin: 20px 0 10px 0;
  font-size: 1.2rem;
  border-bottom: 1px solid #30363d;
  padding-bottom: 5px;
}
.status-grid {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
  gap: 15px;
  margin-bottom: 20px;
}
.card {
  background: #161b22;
  border: 1px solid #30363d;
  border-radius: 8px;
  padding: 15px;
  text-align: center;
}
.card-label {
  font-size: 0.85rem;
  color: #8b949e;
  margin-bottom: 5px;
  text-transform: uppercase;
}
.card-value {
  font-size: 1.5rem;
  font-weight: bold;
  color: #fff;
}
.status-badge {
  display: inline-block;
  padding: 4px 12px;
  border-radius: 12px;
  font-size: 0.85rem;
  font-weight: bold;
  color: white;
}
table {
  width: 100%;
  border-collapse: collapse;
  margin-top: 10px;
  font-size: 0.9rem;
}
th, td {
  text-align: left;
  padding: 8px 12px;
  border-bottom: 1px solid #30363d;
}
th {
  color: #58a6ff;
  font-weight: 600;
  background: #161b22;
}
td { color: #c9d1d9; }
.footer {
  margin-top: 30px;
  padding-top: 15px;
  border-top: 1px solid #30363d;
  font-size: 0.8rem;
  color: #8b949e;
  text-align: center;
}
.refresh {
  font-size: 0.8rem;
  color: #8b949e;
  margin-bottom: 10px;
}
.terminal-link {
  display: inline-block;
  margin-top: 15px;
  padding: 10px 20px;
  background: #238636;
  color: white;
  text-decoration: none;
  border-radius: 6px;
  font-weight: 600;
  font-size: 0.95rem;
  transition: background 0.2s;
}
.terminal-link:hover { background: #2ea043; }
.nav-bar {
  display: flex;
  gap: 10px;
  margin-bottom: 20px;
  flex-wrap: wrap;
}
.nav-btn {
  padding: 8px 16px;
  border: 1px solid #30363d;
  border-radius: 6px;
  color: #c9d1d9;
  text-decoration: none;
  font-size: 0.85rem;
  background: #161b22;
  transition: background 0.2s;
}
.nav-btn:hover { background: #21262d; }
.nav-btn.active { background: #1f6feb; border-color: #1f6feb; color: white; }`;
}

// --- Gerar HTML do dashboard ---
function generateDashboard() {
  const sshStatus = checkProcess('sshd') ? 'ONLINE' : 'OFFLINE';
  const ztStatus = checkProcess('zerotier-one') ? 'ONLINE' : 'OFFLINE';
  const sshColor = sshStatus === 'ONLINE' ? '#238636' : '#f0883e';
  const ztColor = ztStatus === 'ONLINE' ? '#238636' : '#f0883e';

  const vers = getVersions();
  const now = new Date().toLocaleTimeString('pt-BR');
  const termAvailable = (WebSocketServer && ptyModule) ? '' : '<!-- terminal desabilitado -->';

  return `<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="UTF-8">
<meta http-equiv="refresh" content="5">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Monitor - Git Agent Ubuntu</title>
<style>
${sharedStyles()}
</style>
</head>
<body>
<div class="container">
  <h1>Monitor - Git Agent Ubuntu</h1>

  <div class="nav-bar">
    <a href="/" class="nav-btn active">Dashboard</a>
    <a href="/terminal" class="nav-btn">Terminal SSH</a>
  </div>

  <p class="refresh">Atualiza automaticamente a cada 5 segundos | Ultima atualizacao: ${now}</p>

  <h2>Status dos Servicos</h2>
  <div class="status-grid">
    <div class="card">
      <div class="card-label">SSH</div>
      <div class="card-value"><span class="status-badge" style="background: ${sshColor}">${sshStatus}</span></div>
    </div>
    <div class="card">
      <div class="card-label">ZeroTier</div>
      <div class="card-value"><span class="status-badge" style="background: ${ztColor}">${ztStatus}</span></div>
    </div>
    <div class="card">
      <div class="card-label">Uptime</div>
      <div class="card-value">${getUptime()}</div>
    </div>
  </div>

  <h2>Recursos</h2>
  <div class="status-grid">
    <div class="card">
      <div class="card-label">Memoria</div>
      <div class="card-value">${getMemInfo()}</div>
    </div>
    <div class="card">
      <div class="card-label">Disco (/opt/agents)</div>
      <div class="card-value">${getDiskInfo()}</div>
    </div>
    <div class="card">
      <div class="card-label">Load Average</div>
      <div class="card-value">${getLoadAvg()}</div>
    </div>
  </div>

  <h2>Versoes Instaladas</h2>
  <div class="status-grid">
    <div class="card"><div class="card-label">Git</div><div class="card-value">${vers.git}</div></div>
    <div class="card"><div class="card-label">Python</div><div class="card-value">${vers.python}</div></div>
    <div class="card"><div class="card-label">Node.js</div><div class="card-value">${vers.node}</div></div>
    <div class="card"><div class="card-label">NPM</div><div class="card-value">${vers.npm}</div></div>
  </div>

  <h2>Configuracao do Container</h2>
  <table>
    <thead><tr><th>Variavel</th><th>Valor</th></tr></thead>
    <tbody>
      ${getEnvRows()}
    </tbody>
  </table>

  <div style="text-align: center;">
    ${termAvailable}
    <a href="/terminal" class="terminal-link">Abrir Terminal SSH no Navegador</a>
  </div>

  <div class="footer">
    <p>Git Agent Ubuntu - Monitor interno do container</p>
    <p>Porta: ${PORT} | Acesso: http://localhost:${PORT}</p>
  </div>
</div>
</body>
</html>`;
}

// --- Gerar HTML da pagina do terminal ---
function generateTerminal() {
  const termAvailable = (WebSocketServer && ptyModule);
  const disabledMsg = termAvailable ? '' : '<div id="disabled-msg" style="position:fixed;top:50%;left:50%;transform:translate(-50%,-50%);text-align:center;color:#f0883e;font-size:1.2rem;z-index:100;"><p>Terminal web nao disponivel.</p><p style="font-size:0.85rem;color:#8b949e;">Os modulos ws/node-pty nao estao instalados no container.</p></div>';

  return `<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Terminal SSH - Git Agent Ubuntu</title>
<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/xterm@5.3.0/css/xterm.css" />
<style>
  * { margin: 0; padding: 0; box-sizing: border-box; }
  html, body { height: 100%; overflow: hidden; background: #0d1117; }

  .nav-bar {
    position: fixed; top: 0; left: 0; right: 0;
    padding: 6px 12px; background: #161b22;
    border-bottom: 1px solid #30363d; z-index: 20;
    display: flex; gap: 8px; align-items: center;
  }
  .nav-btn {
    padding: 5px 12px; border: 1px solid #30363d;
    border-radius: 6px; color: #c9d1d9; text-decoration: none;
    font-size: 0.8rem; background: #161b22; transition: background 0.2s;
  }
  .nav-btn:hover { background: #21262d; }
  .nav-btn.active { background: #1f6feb; border-color: #1f6feb; color: white; }

  #terminal-container {
    position: absolute; top: 0; left: 0; right: 0; bottom: 28px;
    padding: 5px;
  }

  #status-bar {
    position: fixed; bottom: 0; left: 0; right: 0;
    background: #161b22; color: #8b949e; font-size: 11px;
    padding: 4px 12px; display: flex; justify-content: space-between;
    border-top: 1px solid #30363d; z-index: 20;
  }
  #status-bar .status-left { display: flex; align-items: center; gap: 6px; }
  .status-dot {
    display: inline-block; width: 7px; height: 7px; border-radius: 50%;
  }
  .connected { background: #238636; }
  .disconnected { background: #f0883e; }
  .connecting { background: #d29922; }

  .xterm { padding: 8px 0 0 8px; }
  .xterm-viewport::-webkit-scrollbar { width: 8px; }
  .xterm-viewport::-webkit-scrollbar-track { background: #0d1117; }
  .xterm-viewport::-webkit-scrollbar-thumb { background: #30363d; border-radius: 4px; }
  .xterm-viewport::-webkit-scrollbar-thumb:hover { background: #484f58; }
</style>
</head>
<body>
<div class="nav-bar">
  <a href="/" class="nav-btn">Dashboard</a>
  <span class="nav-btn active">Terminal SSH</span>
</div>

<div id="terminal-container"></div>
<div id="status-bar">
  <span class="status-left">
    <span id="status-dot" class="status-dot disconnected"></span>
    <span id="status-text">Desconectado</span>
  </span>
  <span>Git Agent Ubuntu | ${PORT}</span>
</div>
${disabledMsg}

<script src="https://cdn.jsdelivr.net/npm/xterm@5.3.0/lib/xterm.js"></script>
<script src="https://cdn.jsdelivr.net/npm/xterm-addon-fit@0.8.0/lib/xterm-addon-fit.js"></script>
<script>
(function() {
  ${termAvailable ? terminalScript() : '/* Terminal desabilitado */'}
})();
</script>
</body>
</html>`;
}

function terminalScript() {
  return `
  const statusDot = document.getElementById('status-dot');
  const statusText = document.getElementById('status-text');
  const container = document.getElementById('terminal-container');
  const navBar = document.querySelector('.nav-bar');
  const statusBar = document.getElementById('status-bar');

  // Ajustar altura do terminal considerando nav e status bar
  function adjustContainer() {
    const navH = navBar.offsetHeight;
    const statusH = statusBar.offsetHeight;
    container.style.top = navH + 'px';
    container.style.bottom = statusH + 'px';
  }
  adjustContainer();

  const term = new Terminal({
    cursorBlink: true,
    cursorStyle: 'bar',
    fontSize: 14,
    fontFamily: 'Menlo, Monaco, "Courier New", monospace',
    allowProposedApi: true,
    theme: {
      background: '#0d1117',
      foreground: '#c9d1d9',
      cursor: '#58a6ff',
      cursorAccent: '#0d1117',
      selectionBackground: '#264f78',
      selectionForeground: '#c9d1d9',
      black: '#484f58',
      red: '#ff7b72',
      green: '#3fb950',
      yellow: '#d29922',
      blue: '#58a6ff',
      magenta: '#bc8cff',
      cyan: '#39c5bb',
      white: '#b1bac4',
      brightBlack: '#6e7681',
      brightRed: '#ffa198',
      brightGreen: '#56d364',
      brightYellow: '#e3b341',
      brightBlue: '#79c0ff',
      brightMagenta: '#d2a8ff',
      brightCyan: '#56d4dd',
      brightWhite: '#f0f6fc'
    }
  });

  const fitAddon = new FitAddon.FitAddon();
  term.loadAddon(fitAddon);
  term.open(container);

  let ws = null;
  let reconnectTimer = null;

  function setStatus(state, text) {
    statusDot.className = 'status-dot ' + state;
    statusText.textContent = text;
  }

  function connect() {
    if (ws) { try { ws.close(); } catch(e) {} }
    if (reconnectTimer) { clearTimeout(reconnectTimer); reconnectTimer = null; }

    setStatus('connecting', 'Conectando...');

    const protocol = location.protocol === 'https:' ? 'wss:' : 'ws:';
    ws = new WebSocket(protocol + '//' + location.host + '/ws/terminal');

    ws.onopen = function() {
      setStatus('connected', 'Conectado - bash');
      term.clear();
      fitAddon.fit();
      term.focus();
    };

    ws.onmessage = function(event) {
      term.write(event.data);
    };

    ws.onclose = function() {
      setStatus('disconnected', 'Desconectado - reconectando em 3s...');
      ws = null;
      reconnectTimer = setTimeout(connect, 3000);
    };

    ws.onerror = function() {
      if (ws) { ws.close(); ws = null; }
    };

    term.onData(function(data) {
      if (ws && ws.readyState === WebSocket.OPEN) {
        ws.send(data);
      }
    });

    term.onResize(function(size) {
      if (ws && ws.readyState === WebSocket.OPEN) {
        ws.send(JSON.stringify({ type: 'resize', cols: size.cols, rows: size.rows }));
      }
    });
  }

  window.addEventListener('resize', function() {
    adjustContainer();
    fitAddon.fit();
  });

  // Evitar que o resize durante o fit cause loop
  let fitting = false;
  const origFit = fitAddon.fit.bind(fitAddon);
  fitAddon.fit = function() {
    fitting = true;
    origFit();
    fitting = false;
  };

  term.attachCustomKeyEventHandler(function(e) {
    // Ctrl+Shift+V para colar (evita menu do navegador)
    if (e.ctrlKey && e.shiftKey && e.key === 'V') {
      navigator.clipboard.readText().then(function(text) {
        if (ws && ws.readyState === WebSocket.OPEN) {
          ws.send(text);
        }
      });
      return false;
    }
    // Ctrl+Shift+C para copiar
    if (e.ctrlKey && e.shiftKey && e.key === 'C') {
      const selection = term.getSelection();
      if (selection) {
        navigator.clipboard.writeText(selection);
      }
      return false;
    }
    return true;
  });

  connect();
`;
}

// --- Criar servidor HTTP ---
const server = http.createServer((req, res) => {
  if (req.url === '/' || req.url === '/monitor.html') {
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    res.end(generateDashboard());
  } else if (req.url === '/terminal' || req.url === '/terminal.html') {
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    res.end(generateTerminal());
  } else {
    res.writeHead(404, { 'Content-Type': 'text/plain' });
    res.end('Not Found');
  }
});

// --- Configurar WebSocket para terminal (se modulos disponiveis) ---
if (WebSocketServer && ptyModule) {
  const wss = new WebSocketServer({ noServer: true });

  server.on('upgrade', (request, socket, head) => {
    if (request.url === '/ws/terminal') {
      wss.handleUpgrade(request, socket, head, (ws) => {
        wss.emit('connection', ws, request);
      });
    } else {
      socket.destroy();
    }
  });

  wss.on('connection', (ws, req) => {
    const clientIp = req.socket.remoteAddress || 'unknown';
    console.log(`[MONITOR] Terminal conectado: ${clientIp}`);

    const shell = process.env.SHELL || '/bin/bash';
    const term = ptyModule.spawn(shell, [], {
      name: 'xterm-256color',
      cols: 80,
      rows: 24,
      cwd: '/opt/agents',
      env: { ...process.env, TERM: 'xterm-256color' }
    });

    term.on('data', (data) => {
      try { ws.send(data); } catch {}
    });

    ws.on('message', (rawData) => {
      try {
        const data = rawData.toString();
        try {
          const msg = JSON.parse(data);
          if (msg.type === 'resize' && msg.cols && msg.rows) {
            term.resize(msg.cols, msg.rows);
            return;
          }
        } catch {}
        term.write(data);
      } catch {}
    });

    ws.on('close', () => {
      console.log(`[MONITOR] Terminal desconectado: ${clientIp}`);
      term.kill();
    });

    ws.on('error', () => {
      term.kill();
    });
  });

  console.log('[MONITOR] Terminal web habilitado em ws://0.0.0.0:' + PORT + '/ws/terminal');
}

// --- Iniciar servidor ---
server.listen(PORT, '0.0.0.0', () => {
  console.log(`[MONITOR] Servidor iniciado em http://0.0.0.0:${PORT}`);
  console.log(`[MONITOR] Dashboard: http://0.0.0.0:${PORT}/`);
  console.log(`[MONITOR] Terminal:  http://0.0.0.0:${PORT}/terminal`);
});
