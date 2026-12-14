#!/usr/bin/env python3
"""A stand-in for loveseattv-server's GET /health, for the UI tests.

Start it before running the tests, and stop it afterwards:

    python3 LoveseatTVUITests/Support/health-server.py --bind 127.0.0.1 --port 18080
    python3 LoveseatTVUITests/Support/health-server.py --bind 0.0.0.0 --port 18080   # LAN runs

It listens on plain HTTP and answers `GET <prefix>/health` by the prefix:

    /ok            200 {"status":"ok","name":"loveseattv-server","version":"0.1.0"}
    /unavailable   503 {"status":"unavailable", ...}
    /incompatible  200 with version 9.0.0
    /html          200 text/html, not LoveseatTV
    /slow          the /ok answer after SLOW_SECONDS, for the Checking screen

Anything else is 404. Python 3 standard library only. The tests read the server's address from
the environment (see LoveseatTVUITests/TestServer.swift), never from the app.
"""

import argparse
import json
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

SLOW_SECONDS = 8


def health(status, version="0.1.0"):
    return json.dumps(
        {"status": status, "name": "loveseattv-server", "version": version}
    ).encode()


JSON = "application/json"
ROUTES = {
    "/ok/health": (200, JSON, health("ok"), 0),
    "/unavailable/health": (503, JSON, health("unavailable"), 0),
    "/incompatible/health": (200, JSON, health("ok", "9.0.0"), 0),
    "/html/health": (200, "text/html", b"<html><body>Router admin</body></html>", 0),
    "/slow/health": (200, JSON, health("ok"), SLOW_SECONDS),
}


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        status, content_type, body, delay = ROUTES.get(
            self.path, (404, "text/plain", b"not found", 0)
        )
        time.sleep(delay)
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, format, *args):
        pass


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--bind", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=18080)
    args = parser.parse_args()
    server = ThreadingHTTPServer((args.bind, args.port), Handler)
    print(f"health server on {args.bind}:{args.port}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
