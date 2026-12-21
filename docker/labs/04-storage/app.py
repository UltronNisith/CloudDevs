"""Counter app for Lab 4. Counts visits and saves the number
to /data/count.txt — a folder that will be a Docker volume,
so the count survives a container restart.
Uses only Python's built-in library.
"""

import os
from http.server import BaseHTTPRequestHandler, HTTPServer

DATA_FILE = "/data/count.txt"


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
        body = f"You are visitor number {count}. I remember, even after a restart.\n".encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    print("Counter serving on port 8000, saving to /data/count.txt ...", flush=True)
    HTTPServer(("0.0.0.0", 8000), Handler).serve_forever()
