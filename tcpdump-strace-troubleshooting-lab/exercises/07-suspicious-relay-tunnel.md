# Exercise 07: unexplained listener on busybox

During an engagement on the `busybox` host, port scanning from an adjacent segment reveals an open TCP port that isn't in any asset register. The port is not visible in any documented service list. Connecting to it returns HTTP data that looks like it originated somewhere else.

## Objective

Identify the process that owns the listener, what it does with incoming connections, and where it forwards traffic. Prove the forwarding path with packet capture, not just process metadata. Determine the scope of the exposure: which networks can reach the listener, and which backend service becomes accessible through it that would otherwise require direct access to the backend host. Produce a risk assessment covering whether the relay narrows or widens the effective attack surface.

## Success criteria

- Name the exact process, its full command line, and the systemd unit that started it
- State the bind address and port, and whether the listener accepts connections from any source or is restricted
- Prove the forwarding destination IP and port with a packet capture showing both the inbound and outbound legs
- Explain what backend service becomes indirectly reachable and what access would normally be required to reach it directly
