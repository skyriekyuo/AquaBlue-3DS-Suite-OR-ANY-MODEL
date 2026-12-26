#!/usr/bin/env python3
import http.server
import json
import subprocess

class SagaDualCoreHandler(http.server.BaseHTTPRequestHandler):
    def _headers(self, code=200):
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "POST, GET, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()

    def do_OPTIONS(self):
        self._headers(200)

    def do_GET(self):
        self._headers(200)
        self.wfile.write(json.dumps({"status": "online", "cores": ["SAGA-CT", "Angel", "Daemon"]}).encode())

    def _run_shell(self, cmd):
        try:
            return subprocess.check_output(cmd, shell=True, stderr=subprocess.STDOUT, timeout=20, text=True).strip()
        except subprocess.CalledProcessError as e:
            return e.output.strip()
        except Exception as e:
            return str(e)

    def do_POST(self):
        length = int(self.headers.get("Content-Length", 0))
        body = json.loads(self.rfile.read(length) or "{}")

        if self.path == "/interact":
            agent = body.get("agent", "saga")
            prompt = body.get("prompt", "").strip()
            low = prompt.lower()
            resp = {}

            if agent == "angel":
                if "wifi" in low:
                    resp["angel"] = "Opening Android Wi-Fi Hardware Bridge..."
                    resp["android_panel"] = "wifi"
                elif "bluetooth" in low or "bt" in low:
                    resp["angel"] = "Opening Android Bluetooth Hardware Bridge..."
                    resp["android_panel"] = "bluetooth"
                elif "mesh" in low:
                    ip = self._run_shell("hostname -I || ip addr show wlan0 | grep 'inet '")
                    resp["angel"] = f"AirDrop Mesh active on VLAN10.\nNode IP: {ip or '127.0.0.1'}"
                else:
                    resp["angel"] = f"Angel HUD synced: '{prompt}' applied to spatial layer."

            elif agent == "daemon":
                out = self._run_shell(prompt)
                resp["daemon"] = out or "[Command executed with empty stdout]"

            else:
                if low == "status":
                    kernel = self._run_shell("uname -sr")
                    mem = self._run_shell("free -m | awk 'NR==2{printf \"%s/%s MB\", $3,$2}'")
                    resp["saga"] = "SAGA-CT-CORE-VLAN10 Telemetry Synchronized."
                    resp["angel"] = "iOS Mask: Locked & Immersive • Dynamic Island: Active"
                    resp["daemon"] = f"Kernel: {kernel} | RAM: {mem}"
                elif any(k in low for k in ["apt", "ls", "cat", "ps", "df", "free", "uname", "ip", "python", "git", "sh"]):
                    resp["saga"] = "Routing shell task to Daemon Core..."
                    resp["daemon"] = self._run_shell(prompt)
                else:
                    resp["saga"] = f"SAGA-CT Coordinating Angel + Daemon for: {prompt}"
                    resp["angel"] = "Frontend HUD state updated."
                    resp["daemon"] = self._run_shell("uptime")

            self._headers(200)
            self.wfile.write(json.dumps(resp).encode())

        elif self.path == "/launch":
            pkg = body.get("package", "")
            subprocess.Popen(f"am start -p {pkg} || monkey -p {pkg} -c android.intent.category.LAUNCHER 1", shell=True)
            self._headers(200)
            self.wfile.write(json.dumps({"launched": pkg}).encode())

        elif self.path == "/power":
            action = body.get("action", "")
            self._headers(200)
            self.wfile.write(json.dumps({"power": action}).encode())
            if action == "shutdown":
                subprocess.Popen("reboot -p || pkill -f proot", shell=True)
            elif action == "reboot":
                subprocess.Popen("reboot || pkill -f proot", shell=True)

    def log_message(self, *args):
        pass

if __name__ == "__main__":
    http.server.HTTPServer(("127.0.0.1", 8765), SagaDualCoreHandler).serve_forever()
