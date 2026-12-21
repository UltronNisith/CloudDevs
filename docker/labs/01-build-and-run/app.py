"""Tiny web app for Lab 1. Uses only Python's built-in library.

Run it directly:  python app.py
Then open:        http://localhost:8000
"""

import socket
from http.server import BaseHTTPRequestHandler, HTTPServer

HOSTNAME = socket.gethostname()


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        body = f"Hello from my first container! I am container {HOSTNAME}\n".encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    # Keep the terminal output clean.
    def log_message(self, *args):
        pass


if __name__ == "__main__":
    print(f"Serving on port 8000 from container {HOSTNAME} ...", flush=True)
    HTTPServer(("0.0.0.0", 8000), Handler).serve_forever()
