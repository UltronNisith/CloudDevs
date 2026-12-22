"""Web page for Lab 3. Asks the API for a message and shows it.
Uses only Python's built-in library.

The API address is http://api:5000 — "api" is the name of the API
Service inside the cluster. Inside a container, "localhost" would
mean this container itself, so it must call "api", not "localhost".
"""

import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer

API_URL = "http://api:5000"


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        try:
            with urllib.request.urlopen(API_URL, timeout=5) as resp:
                message = resp.read().decode()
        except Exception as e:  # noqa: BLE001 - show the error plainly
            message = f"(could not reach the API: {e})"
        body = f"Web page here. The API says: {message}\n".encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    print("Web serving on port 8000, asking the API at http://api:5000 ...", flush=True)
    HTTPServer(("0.0.0.0", 8000), Handler).serve_forever()
