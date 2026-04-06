#!/usr/bin/env python3

from http.server import BaseHTTPRequestHandler, HTTPServer
import json
import logging
import ssl


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/status":
            self.send_response(404)
            self.end_headers()
            return

        peer = self.connection.getpeercert()
        common_name = None
        if peer:
            for item in peer.get("subject", []):
                for key, value in item:
                    if key == "commonName":
                        common_name = value

        body = json.dumps({"status": "ok", "client": common_name}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        logging.info("%s - %s", self.address_string(), fmt % args)


def main():
    logging.basicConfig(
        filename="/opt/trouble-lab/logs/partner-mtls.log",
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(message)s",
    )

    server = HTTPServer(("0.0.0.0", 9443), Handler)
    context = ssl.create_default_context(ssl.Purpose.CLIENT_AUTH)
    context.load_cert_chain(
        certfile="/opt/trouble-lab/pki/server.crt",
        keyfile="/opt/trouble-lab/pki/server.key",
    )
    context.load_verify_locations(cafile="/opt/trouble-lab/pki/ca.crt")
    context.verify_mode = ssl.CERT_REQUIRED
    server.socket = context.wrap_socket(server.socket, server_side=True)
    logging.info("partner mTLS service listening on 9443")
    server.serve_forever()


if __name__ == "__main__":
    main()
