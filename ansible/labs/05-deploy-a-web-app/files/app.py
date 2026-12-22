"""Hello app for Ansible Lab 5. The greeting comes from greeting.txt
in the same folder (written by the playbook from a template), so the
app says whatever Ansible configured — no rebuild needed.
Uses only Python's built-in library.
"""

import os
import socket
from http.server import BaseHTTPRequestHandler, HTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
try:
    with open(os.path.join(HERE, "greeting.txt")) as f:
        GREETING = f.read().strip()
except FileNotFoundError:
    GREETING = "Hello"

HOSTNAME = socket.gethostname()


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        body = f"{GREETING}! I am {HOSTNAME}\n".encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    print(f"Serving on port 8000 as '{GREETING}' from {HOSTNAME} ...", flush=True)
    HTTPServer(("0.0.0.0", 8000), Handler).serve_forever()
