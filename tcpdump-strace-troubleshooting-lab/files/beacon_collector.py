#!/usr/bin/env python3

from http.server import BaseHTTPRequestHandler, HTTPServer
import logging


class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        payload = self.rfile.read(length).decode("utf-8", errors="replace")
        logging.info("collector payload from %s: %s", self.client_address[0], payload)
        self.send_response(204)
        self.end_headers()

    def log_message(self, fmt, *args):
        logging.info("%s - %s", self.address_string(), fmt % args)


def main():
    logging.basicConfig(
        filename="/opt/trouble-lab/logs/beacon-collector.log",
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(message)s",
    )
    server = HTTPServer(("0.0.0.0", 8081), Handler)
    logging.info("beacon collector listening on 8081")
    server.serve_forever()


if __name__ == "__main__":
    main()
