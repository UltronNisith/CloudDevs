"""API container for Lab 3. Just answers with a short message.
Uses only Python's built-in library.
"""

from http.server import BaseHTTPRequestHandler, HTTPServer


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        body = b"Hello from the API container!"
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    print("API serving on port 5000 ...", flush=True)
    HTTPServer(("0.0.0.0", 5000), Handler).serve_forever()
