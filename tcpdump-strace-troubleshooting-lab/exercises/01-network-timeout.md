# Exercise 01: order-sync upstream failure

`order-sync` exits with "fatal: upstream handshake failed". The binary and the backend service are unchanged. The failure started after a network configuration change last week. Nobody touched the application config.

## Objective

Determine at which layer the connection fails — name resolution, TCP establishment, or application response — using packet capture and syscall tracing together. The binary resolves its target hostname at runtime from a config file; do not assume that hostname maps to the expected backend. Prove what IP address is actually contacted, whether a SYN reaches that host, and what the host returns. Fix the misconfiguration without modifying the binary or the backend service.

## Success criteria

- Name the exact IP `order-sync` connects to and identify the mechanism that produced that address
- State which config file and which key-value pair point to the wrong host, with the incorrect and correct values
- Show with packet evidence what happens to the SYN at the resolved IP
- Confirm `order-sync` reports success after a single local file change
