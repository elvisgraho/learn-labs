#!/usr/bin/env python3

from http.server import BaseHTTPRequestHandler, HTTPServer
import json
import logging
import ssl


class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        if self.path != "/cache/report":
            self.send_response(404)
            self.end_headers()
            return

        length = int(self.headers.get("Content-Length", "0"))
        payload = self.rfile.read(length).decode("utf-8", errors="replace")
        logging.info("cache report from %s payload=%s", self.address_string(), payload)
        body = json.dumps({"accepted": True}).encode()
        self.send_response(202)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path != "/health":
            self.send_response(404)
            self.end_headers()
            return

        body = json.dumps({"status": "ok", "service": "backend-cache-https"}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        logging.info("%s - %s", self.address_string(), fmt % args)


def main():
    logging.basicConfig(
        filename="/opt/trouble-lab/logs/backend-cache-https.log",
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(message)s",
    )
    server = HTTPServer(("0.0.0.0", 443), Handler)
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain(
        certfile="/opt/trouble-lab/pki/server.crt",
        keyfile="/opt/trouble-lab/pki/server.key",
    )
    server.socket = context.wrap_socket(server.socket, server_side=True)
    logging.info("backend cache https listener active on 443")
    server.serve_forever()


if __name__ == "__main__":
    main()
