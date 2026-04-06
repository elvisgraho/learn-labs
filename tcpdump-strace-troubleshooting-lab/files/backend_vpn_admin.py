#!/usr/bin/env python3

from http.server import BaseHTTPRequestHandler, HTTPServer
import json
import logging


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            body = json.dumps({"status": "ok", "service": "backend-vpn-admin"}).encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return

        self.send_response(404)
        self.end_headers()

    def log_message(self, fmt, *args):
        logging.info("%s - %s", self.address_string(), fmt % args)


def main():
    logging.basicConfig(
        filename="/opt/trouble-lab/logs/backend-vpn-admin.log",
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(message)s",
    )
    server = HTTPServer(("10.200.0.1", 9444), Handler)
    logging.info("backend vpn admin listening on 10.200.0.1:9444")
    server.serve_forever()


if __name__ == "__main__":
    main()
