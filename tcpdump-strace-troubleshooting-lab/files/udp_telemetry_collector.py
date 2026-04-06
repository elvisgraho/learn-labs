#!/usr/bin/env python3

import logging
import socket


def main():
    logging.basicConfig(
        filename="/opt/trouble-lab/logs/udp-telemetry.log",
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(message)s",
    )

    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.bind(("0.0.0.0", 5514))
    logging.info("udp telemetry collector listening on 5514")

    while True:
        data, addr = sock.recvfrom(2048)
        payload = data.decode("utf-8", errors="replace")
        logging.info("probe from %s:%s payload=%s", addr[0], addr[1], payload)
        sock.sendto(b"ack", addr)


if __name__ == "__main__":
    main()
