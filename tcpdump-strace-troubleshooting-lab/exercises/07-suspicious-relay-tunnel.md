# Exercise 7: Suspicious Relay Tunnel On Busybox

## Story

Someone noticed that an internal API on `backend` is reachable through `busybox` on an unexpected port. No one on the operations side remembers approving a relay service there, and there is concern that `busybox` is quietly expanding access between segments.

Your job is to determine whether `busybox` is acting as a user-space tunnel, what it forwards to, and how risky that exposure is.

## Assignment

- confirm the exposed listener and test what service it appears to provide
- identify the owning process, runtime arguments, and persistence mechanism
- prove the forwarding path from the public-facing socket to the backend target
- determine whether the relay widens access beyond what the backend should normally expose
- produce a short risk statement suitable for an ops handoff or security escalation

## Initial access

From `opsbox`:

```bash
curl http://192.168.56.30:19000/health
```

On `busybox`:

```bash
ss -ltnp
systemctl list-units --type=service --state=running
sudo tcpdump -ni any 'tcp port 19000 or (host 192.168.56.20 and tcp port 8443)'
```

## Useful follow-up

```bash
ps -fp "$(pgrep -f socat)"
systemctl status <discovered-unit>
systemctl cat <discovered-unit>
journalctl -u <discovered-unit>
cat /opt/trouble-lab/busybox/notes/relay-note.txt
```

## Deliverable standard

- Which process owns the listening socket, and what exact command line started it?
- Does the service bind narrowly or broadly?
- What backend address and port receive the forwarded traffic?
- Can you prove the flow with packets rather than relying only on process metadata?
- If left in place, what security boundary does this relay weaken?
- Does the evidence support a temporary compatibility bridge, a forgotten admin tunnel, or something more suspicious?

## Success criteria

- you can name the listener, process, and systemd unit
- you can prove the forwarding path with packets
- you can explain the security impact of exposing the backend through `busybox`
