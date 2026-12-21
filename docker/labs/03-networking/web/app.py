"""Web container for Lab 3. Fetches a message from the API container
by its service name (http://api:5000) and shows it.
Uses only Python's built-in library.
"""

import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer

API_URL = "http://api:5000"


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        try:
            with urllib.request.urlopen(API_URL, timeout=5) as resp:
                api_message = resp.read().decode()
            body = f"Web here. The API container says: {api_message}\n".encode()
            status = 200
        except Exception as exc:  # noqa: BLE001 - show the error plainly
            body = f"Web here. I could not reach the API: {exc}\n".encode()
            status = 502
        self.send_response(status)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    print("Web serving on port 8000, talking to http://api:5000 ...", flush=True)
    HTTPServer(("0.0.0.0", 8000), Handler).serve_forever()
