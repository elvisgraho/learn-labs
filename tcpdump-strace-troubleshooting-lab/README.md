# Tcpdump And Strace Troubleshooting Lab

This lab gives you a realistic Linux troubleshooting environment for two common incident-response workflows:

- following a misbehaving process on the wire with `tcpdump`
- tracing a broken process with `strace` when a binary fails or crashes

The exercises are written for learners who already know the basic `tcpdump` and `strace` mechanics. The hard part here is separating similar-looking failure modes, collecting defensible evidence, and making the smallest safe fix.

## What gets created

- `opsbox`: your working host with `tcpdump`, `strace`, `gdb`, and build/debug tooling
- `backend`: a small internal API service that simulates the upstream dependency side
- `busybox`: a noisy mixed-duty host with broken app config, suspicious persistence, and extra drill material

## Included exercises

- Exercise 1: `order-sync` fails because it follows a stale host mapping, and packet capture is the fastest way to prove it
- Exercise 2: a renderer called `render-pipeline` crashes on bad input and needs `strace` to explain what happens before it dies
- Exercise 3: `partner-check` fails because local access to its mTLS key material is broken
- Exercise 4: `busybox` contains a suspicious recon-and-beacon timer that you need to investigate like a lightweight forensic case
- Exercise 5: `telemetry-probe` reaches the right UDP collector, but a stale pinned client port causes silent policy drops
- Exercise 6: `artifact-puller` fails because it cannot access a local secret, and `strace` is the fastest way to prove it
- Exercise 7: `busybox` exposes a suspicious relay service that forwards traffic into the backend API
- Exercise 8: `repo-health` fails because host DNS resolution drifted away from the documented resolver
- Exercise 9: `release-auditor` fails because a stale runtime symlink breaks its helper exec path
- Exercise 10: `busybox` runs a root maintenance job that resolves `tar` through a shadowed helper path
- Exercise 11: `support-report` on `busybox` is launched with an injected `LD_PRELOAD` shim
- Exercise 12: a live `busybox` uploader leaks a bearer token when you attach `strace` to its running parent process
- Exercise 13: a live `busybox` backup agent rereads protected object-store credentials that become visible under attached `strace`
- Exercise 14: `busybox` keeps an SSH local forward up, but the running tunnel drifted from its maintained client profile
- Exercise 15: `opsbox` has a WireGuard interface, but peer identity drift breaks the maintenance VPN
- Exercise 16: `busybox` runs a lingering user-level `systemd` service that survives logouts and makes unexplained outbound TLS sessions
- Exercise 17: `busybox` hides execution behind a NetworkManager dispatcher hook that spawns transient work on link events
- Exercise 18: `opsbox` brings up an OpenVPN client cleanly, but a stale local route source keeps the enclave path off `tun0`
- Exercise 19: `opsbox` establishes IKEv2 with `strongSwan`, but a stale local selector fragment keeps the target subnet outside the tunnel

## Learning goals

By the end of the lab you should be comfortable:

- choosing focused `tcpdump` filters and separating silence, resets, and working handshakes
- using `strace` on short-lived and live processes without losing the useful event
- reconstructing failure flow from `openat`, `read`, `connect`, `write`, `execve`, and signal behavior
- separating local host breakage from remote-service breakage
- reasoning about helper resolution, userland persistence, user-scoped services, dispatcher hooks, and VPN control-plane versus data-plane failures

## Quick start

```bash
cd /mnt/c/Users/user/Desktop/learn-labs/tcpdump-strace-troubleshooting-lab
vagrant up --provider=vmware_desktop
vagrant ssh opsbox
```