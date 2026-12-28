"""Tiny health endpoint used as the demo service. Standard library only."""

import json
import logging
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

with open(sys.argv[1], encoding="utf-8") as handle:
    CONFIG = json.load(handle)


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/health":
            self.send_error(404)
            return
        body = json.dumps({"status": "ok", "environment": CONFIG["environment"]}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        logging.info(fmt, *args)


logging.basicConfig(level=CONFIG["log_level"].upper())
ThreadingHTTPServer(("127.0.0.1", CONFIG["port"]), Handler).serve_forever()
