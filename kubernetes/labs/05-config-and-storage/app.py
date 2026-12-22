"""Counter app for Lab 5. Counts visits and saves the number
to /data/count.txt — a folder backed by a PersistentVolumeClaim,
so the count survives a Pod restart. Uses only Python's built-in
library.

Reads GREETING from a ConfigMap and DB_PASSWORD from a Secret,
both as environment variables, and prints them (password masked)
when it starts, so you can see them arriving.
"""

import os
from http.server import BaseHTTPRequestHandler, HTTPServer

GREETING = os.environ.get("GREETING", "Hello")
DATA_FILE = os.environ.get("DATA_FILE", "/data/count.txt")
DB_PASSWORD = os.environ.get("DB_PASSWORD", "")


def read_count():
    try:
        with open(DATA_FILE) as f:
            return int(f.read().strip())
    except (FileNotFoundError, ValueError):
        return 0


def write_count(n):
    os.makedirs(os.path.dirname(DATA_FILE), exist_ok=True)
    with open(DATA_FILE, "w") as f:
        f.write(str(n))


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        count = read_count() + 1
        write_count(count)
        body = f"{GREETING}! You are visitor number {count}. I remember, even after a restart.\n".encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    masked = ("*" * len(DB_PASSWORD)) if DB_PASSWORD else "(not set)"
    print(f"Greeting: {GREETING} | DB password: {masked} | saving to {DATA_FILE} ...", flush=True)
    HTTPServer(("0.0.0.0", 8000), Handler).serve_forever()
