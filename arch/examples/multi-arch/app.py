"""Tiny web app for the multi-arch example. Prints the CPU architecture
it is running on, so you can see which variant answered.
Uses only Python's built-in library.
"""

import platform
import socket
from http.server import BaseHTTPRequestHandler, HTTPServer

HOSTNAME = socket.gethostname()
ARCH = platform.machine()  # x86_64 on amd64, aarch64 on arm64


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        body = f"Hello from a multi-arch container! I am {HOSTNAME}, running on {ARCH}\n".encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    print(f"Serving on port 8000 from {HOSTNAME} ({ARCH}) ...", flush=True)
    HTTPServer(("0.0.0.0", 8000), Handler).serve_forever()
