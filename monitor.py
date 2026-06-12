#!/usr/bin/env python3
"""
Monitor simples do container Git Agent Ubuntu
Servidor HTTP na porta 41233 que mostra status em tempo real
"""

import http.server
import socketserver
import subprocess
import os
import json
from datetime import datetime

PORT = 41233

class MonitorHandler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header('Content-type', 'text/html; charset=utf-8')
        self.end_headers()
        
        html = self.generate_dashboard()
        self.wfile.write(html.encode('utf-8'))
    
    def run_cmd(self, cmd, default="N/A"):
        try:
            result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=5)
            return result.stdout.strip() if result.returncode == 0 else default
        except:
            return default
    
    def check_process(self, name):
        try:
            result = subprocess.run(f"pgrep -x {name}", shell=True, capture_output=True, text=True)
            return result.returncode == 0
        except:
            return False
    
    def get_mem_info(self):
        try:
            with open('/proc/meminfo', 'r') as f:
                lines = f.readlines()
            total = 0
            available = 0
            for line in lines:
                if line.startswith('MemTotal:'):
                    total = int(line.split()[1]) / 1024 / 1024
                elif line.startswith('MemAvailable:'):
                    available = int(line.split()[1]) / 1024 / 1024
            used = total - available
            percent = (used / total * 100) if total > 0 else 0
            return f"{used:.1f}GB / {total:.1f}GB ({percent:.0f}%)"
        except:
            return "N/A"
    
    def get_disk_info(self):
        try:
            result = subprocess.run("df -h /opt/agents | tail -1", shell=True, capture_output=True, text=True)
            parts = result.stdout.strip().split()
            if len(parts) >= 5:
                return f"{parts[2]} usado / {parts[1]} total ({parts[4]})"
            return "N/A"
        except:
            return "N/A"
    
    def get_uptime(self):
        try:
            with open('/proc/uptime', 'r') as f:
                uptime_seconds = float(f.readline().split()[0])
            hours = int(uptime_seconds // 3600)
            minutes = int((uptime_seconds % 3600) // 60)
            return f"{hours}h {minutes}m"
        except:
            return "N/A"
    
    def get_load_avg(self):
        try:
            with open('/proc/loadavg', 'r') as f:
                load = f.read().split()[:3]
            return f"{load[0]} / {load[1]} / {load[2]}"
        except:
            return "N/A"
    
    def generate_dashboard(self):
        ssh_status = "ONLINE" if self.check_process("sshd") else "OFFLINE"
        zerotier_status = "ONLINE" if self.check_process("zerotier-one") else "OFFLINE"
        
        ssh_color = "#238636" if ssh_status == "ONLINE" else "#f0883e"
        zt_color = "#238636" if zerotier_status == "ONLINE" else "#f0883e"
        
        git_ver = self.run_cmd("git --version", "N/A")
        node_ver = self.run_cmd("node --version", "N/A")
        python_ver = self.run_cmd("python3 --version", "N/A")
        npm_ver = self.run_cmd("npm --version", "N/A")
        
        env_vars = []
        for key in ['ZEROTIER_NETWORK_ID', 'VOLUME_MAX_SIZE', 'CONTAINER_MEMORY_LIMIT', 'CONTAINER_CPU_LIMIT', 'SSH_PORT', 'AGENT_HOME', 'NODE_ENV', 'TZ']:
            val = os.environ.get(key, 'N/A')
            if 'KEY' in key or 'TOKEN' in key or 'SECRET' in key or 'PASSWORD' in key:
                val = '***' if val else 'N/A'
            env_vars.append(f"<tr><td>{key}</td><td>{val}</td></tr>")
        
        html = f"""<!DOCTYPE html>
<html lang="pt-BR">
<head>
    <meta charset="UTF-8">
    <meta http-equiv="refresh" content="5">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Monitor - Git Agent Ubuntu</title>
    <style>
        * {{ box-sizing: border-box; margin: 0; padding: 0; }}
        body {{
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: #0d1117;
            color: #c9d1d9;
            padding: 20px;
            line-height: 1.6;
        }}
        .container {{
            max-width: 900px;
            margin: 0 auto;
        }}
        h1 {{
            color: #58a6ff;
            border-bottom: 2px solid #30363d;
            padding-bottom: 10px;
            margin-bottom: 20px;
            font-size: 1.8rem;
        }}
        h2 {{
            color: #58a6ff;
            margin: 20px 0 10px 0;
            font-size: 1.2rem;
            border-bottom: 1px solid #30363d;
            padding-bottom: 5px;
        }}
        .status-grid {{
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 15px;
            margin-bottom: 20px;
        }}
        .card {{
            background: #161b22;
            border: 1px solid #30363d;
            border-radius: 8px;
            padding: 15px;
            text-align: center;
        }}
        .card-label {{
            font-size: 0.85rem;
            color: #8b949e;
            margin-bottom: 5px;
            text-transform: uppercase;
        }}
        .card-value {{
            font-size: 1.5rem;
            font-weight: bold;
            color: #fff;
        }}
        .status-badge {{
            display: inline-block;
            padding: 4px 12px;
            border-radius: 12px;
            font-size: 0.85rem;
            font-weight: bold;
            color: white;
        }}
        table {{
            width: 100%;
            border-collapse: collapse;
            margin-top: 10px;
            font-size: 0.9rem;
        }}
        th, td {{
            text-align: left;
            padding: 8px 12px;
            border-bottom: 1px solid #30363d;
        }}
        th {{
            color: #58a6ff;
            font-weight: 600;
            background: #161b22;
        }}
        td {{ color: #c9d1d9; }}
        .footer {{
            margin-top: 30px;
            padding-top: 15px;
            border-top: 1px solid #30363d;
            font-size: 0.8rem;
            color: #8b949e;
            text-align: center;
        }}
        .refresh {{
            font-size: 0.8rem;
            color: #8b949e;
            margin-bottom: 10px;
        }}
    </style>
</head>
<body>
    <div class="container">
        <h1>Monitor - Git Agent Ubuntu</h1>
        <p class="refresh">Atualiza automaticamente a cada 5 segundos | Ultima atualizacao: {datetime.now().strftime('%H:%M:%S')}</p>
        
        <h2>Status dos Servicos</h2>
        <div class="status-grid">
            <div class="card">
                <div class="card-label">SSH</div>
                <div class="card-value"><span class="status-badge" style="background: {ssh_color}">{ssh_status}</span></div>
            </div>
            <div class="card">
                <div class="card-label">ZeroTier</div>
                <div class="card-value"><span class="status-badge" style="background: {zt_color}">{zerotier_status}</span></div>
            </div>
            <div class="card">
                <div class="card-label">Uptime</div>
                <div class="card-value">{self.get_uptime()}</div>
            </div>
        </div>
        
        <h2>Recursos</h2>
        <div class="status-grid">
            <div class="card">
                <div class="card-label">Memoria</div>
                <div class="card-value">{self.get_mem_info()}</div>
            </div>
            <div class="card">
                <div class="card-label">Disco (/opt/agents)</div>
                <div class="card-value">{self.get_disk_info()}</div>
            </div>
            <div class="card">
                <div class="card-label">Load Average</div>
                <div class="card-value">{self.get_load_avg()}</div>
            </div>
        </div>
        
        <h2>Versoes Instaladas</h2>
        <div class="status-grid">
            <div class="card">
                <div class="card-label">Git</div>
                <div class="card-value">{git_ver}</div>
            </div>
            <div class="card">
                <div class="card-label">Python</div>
                <div class="card-value">{python_ver}</div>
            </div>
            <div class="card">
                <div class="card-label">Node.js</div>
                <div class="card-value">{node_ver}</div>
            </div>
            <div class="card">
                <div class="card-label">NPM</div>
                <div class="card-value">{npm_ver}</div>
            </div>
        </div>
        
        <h2>Configuracao do Container</h2>
        <table>
            <thead>
                <tr><th>Variavel</th><th>Valor</th></tr>
            </thead>
            <tbody>
                {''.join(env_vars)}
            </tbody>
        </table>
        
        <div class="footer">
            <p>Git Agent Ubuntu - Monitor interno do container</p>
            <p>Porta: {PORT} | Acesso: http://localhost:{PORT}</p>
        </div>
    </div>
</body>
</html>"""
        return html
    
    def log_message(self, format, *args):
        pass

if __name__ == "__main__":
    with socketserver.TCPServer(("0.0.0.0", PORT), MonitorHandler) as httpd:
        print(f"[MONITOR] Servidor iniciado em http://0.0.0.0:{PORT}")
        httpd.serve_forever()
