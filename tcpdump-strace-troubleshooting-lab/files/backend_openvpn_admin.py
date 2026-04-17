#!/usr/bin/env python3

from http.server import BaseHTTPRequestHandler, HTTPServer
import json
import logging


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/health":
            self.send_response(404)
            self.end_headers()
            return

        body = json.dumps({"status": "ok", "service": "backend-openvpn-admin"}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        logging.info("%s - %s", self.address_string(), fmt % args)


def main():
    logging.basicConfig(
        filename="/opt/trouble-lab/logs/backend-openvpn-admin.log",
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(message)s",
    )
    server = HTTPServer(("10.88.14.25", 9443), Handler)
    logging.info("backend openvpn admin listening on 10.88.14.25:9443")
    server.serve_forever()


if __name__ == "__main__":
    main()
