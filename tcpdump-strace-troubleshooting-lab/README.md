# Tcpdump And Strace Troubleshooting Lab

This lab gives you a realistic Linux troubleshooting environment for two common incident-response workflows:

- following a misbehaving process on the wire with `tcpdump`
- tracing a broken process with `strace` when a binary fails or crashes

The setup is intentionally practical rather than toy-like. You get one VM where you act as the operator, one backend dependency host, and one intentionally messy multi-purpose target that feels more like a real operations box.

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
- Exercise 14: `busybox` keeps an SSH local forward up, but the forwarded backend admin port is wrong
- Exercise 15: `opsbox` has a WireGuard interface, but peer endpoint drift breaks the maintenance VPN
- Exercise 16: `busybox` runs a lingering user-level `systemd` service that survives logouts and makes unexplained outbound TLS sessions
- Exercise 17: `busybox` hides execution behind a NetworkManager dispatcher hook that fires on link events
- Exercise 18: `opsbox` brings up an OpenVPN client cleanly, but the protected enclave subnet is not actually routed through `tun0`
- Exercise 19: `opsbox` establishes IKEv2 with `strongSwan`, but stale `CHILD_SA` selectors keep the target subnet outside the tunnel

## Why this lab is realistic

- most of the applications under test are compiled programs rather than shell wrappers
- one drill deliberately uses a small `curl`-based operational helper because tracing those is common in real environments
- the failure messages are intentionally incomplete
- the network exercise uses a real client/server path across two hosts
- the `strace` exercise shows a realistic mix of file reads, process output, and a terminating signal
- the mTLS exercise uses a real certificate-requiring TLS listener
- the first network exercise now hinges on stale local name resolution instead of a toy port typo
- the forensics exercise uses actual `systemd` persistence and a live beacon target
- the UDP exercise teaches you to correlate packet capture with `strace` and prove silent UDP policy drops caused by the wrong client source port
- the secret-access exercise teaches a very common `openat(...)= -1 EACCES` workflow
- the relay exercise teaches you to validate user-space forwarding paths and think about pivot risk
- the DNS exercise teaches you to separate name-resolution failures from service failures
- the helper-exec exercise teaches you to follow `fork`/`execve` failures with `strace -f`
- the path-hijack exercise teaches you to prove unsafe helper resolution in a privileged job
- the preload exercise teaches you to recognize userland persistence via the dynamic linker
- the attach-token exercise teaches you to recover sensitive helper arguments from a running parent with `strace -f -p`
- the attach-read exercise teaches you to catch secret material as a privileged process rereads a protected file
- the SSH tunnel exercise teaches you to separate tunnel transport health from forwarded application reachability
- the WireGuard exercise teaches you to reason about interface state, peer endpoint, and handshake behavior
- the linger exercise teaches you to recognize user-scoped `systemd` persistence that survives outside interactive sessions
- the dispatcher exercise teaches you to prove event-driven persistence tied to network churn
- the OpenVPN exercise teaches you to separate control-channel success from protected-route correctness
- the IPsec exercise teaches you to distinguish IKE SA health from `CHILD_SA` traffic-selector accuracy

## What makes it hard

- several scenarios produce misleading top-level application errors
- the right answer depends on correlating two or more evidence sources rather than trusting one clue
- fixes are intentionally local and surgical, so "just change the app" is the wrong instinct
- the busybox drills require judgment, not just mechanical enumeration

## Quick start

```bash
cd /mnt/c/Users/user/Desktop/learn-labs/tcpdump-strace-troubleshooting-lab
vagrant up --provider=vmware_desktop
vagrant ssh opsbox
```

From `opsbox`, run:

```bash
labctl list
labctl paths
```

To investigate the mixed-duty target directly:

```bash
vagrant ssh busybox
```

## Day-1 commands

Network exercise:

```bash
/opt/trouble-lab/bin/order-sync
sudo tcpdump -ni any 'tcp port 8443'
```

`strace` exercise:

```bash
strace -f -s 256 -o /tmp/render-pipeline.strace \
  /opt/trouble-lab/bin/render-pipeline /opt/trouble-lab/exercises/02-crash/jobs/bad-job.txt
tail -n 40 /tmp/render-pipeline.strace
```

mTLS exercise on `busybox`:

```bash
/opt/trouble-lab/bin/partner-check
strace -f -s 256 -o /tmp/partner-check.strace /opt/trouble-lab/bin/partner-check
grep -n 'client.key\\|EACCES\\|ENOENT\\|openat' /tmp/partner-check.strace
```

Forensics exercise on `busybox`:

```bash
systemctl list-timers --all
journalctl -u syscache-refresh.service
sudo tcpdump -ni any host 192.168.56.20 and port 8081
```

UDP exercise:

```bash
/opt/trouble-lab/bin/telemetry-probe
sudo strace -f -s 256 -o /tmp/telemetry-probe.strace /opt/trouble-lab/bin/telemetry-probe
sudo tcpdump -ni any 'host 192.168.56.20 and (udp or icmp)'
```

Secret-access `strace` exercise:

```bash
strace -f -s 256 -o /tmp/artifact-puller.strace /opt/trouble-lab/bin/artifact-puller
grep -n 'repo-token.txt\\|EACCES\\|ENOENT' /tmp/artifact-puller.strace
```

Suspicious relay exercise:

```bash
curl http://192.168.56.30:19000/health
vagrant ssh busybox
ss -ltnp
systemctl list-units --type=service --state=running
sudo tcpdump -ni any 'tcp port 19000 or (host 192.168.56.20 and tcp port 8443)'
```

Path-hijack exercise on `busybox`:

```bash
systemctl cat inventory-snapshot.service
sudo strace -f -s 256 -o /tmp/inventory-snapshot.strace /usr/local/sbin/inventory-snapshot
grep -n 'execve' /tmp/inventory-snapshot.strace
```

`LD_PRELOAD` persistence exercise on `busybox`:

```bash
systemctl cat support-report.service
sudo strace -f -s 256 -o /tmp/support-report.strace \
  /usr/bin/env LD_PRELOAD=/opt/trouble-lab/busybox/lib/libsessiontap.so /opt/trouble-lab/bin/support-report
grep -n 'libsessiontap\\|ld\\.so\\|openat' /tmp/support-report.strace
```

Attach-to-running token exercise on `busybox`:

```bash
systemctl status mirror-uploader.service
pgrep -af mirror-uploader
sudo strace -f -s 256 -e execve -p <pid>
```

Attach-to-running secret-read exercise on `busybox`:

```bash
systemctl status backup-agent.service
pgrep -af backup-agent
sudo strace -s 256 -e openat,read -p <pid>
```

SSH local-forward exercise on `busybox`:

```bash
systemctl status backend-admin-tunnel.service
ss -ltnp | grep 16443
curl -sv http://127.0.0.1:16443/health
```

WireGuard VPN exercise on `opsbox`:

```bash
sudo systemctl status wg-quick@wg0
sudo wg show
curl -sv http://10.200.0.1:9444/health
sudo tcpdump -ni any udp port 51820
```

User-linger persistence exercise on `busybox`:

```bash
loginctl user-status svc-sync
sudo -u svc-sync systemctl --user status session-cache.service
sudo tcpdump -ni any host 192.168.56.20 and tcp port 443
```

NetworkManager dispatcher persistence exercise on `busybox`:

```bash
sudo ls -la /etc/NetworkManager/dispatcher.d
sudo strace -f -s 256 -o /tmp/nm-dispatcher.strace -p "$(pgrep -x NetworkManager)"
sudo nmcli connection down lab-net
sudo nmcli connection up lab-net
```

OpenVPN protected-route exercise on `opsbox`:

```bash
sudo systemctl status openvpn-client@partner-admin
ip route get 10.88.14.25
curl -sv http://10.88.14.25:9443/health
sudo tcpdump -ni any 'udp port 1194 or host 10.88.14.25'
```

IPsec selector exercise on `opsbox`:

```bash
sudo ipsec statusall
ip route get 10.77.9.12
curl -sv http://10.77.9.12:8080/status
sudo tcpdump -ni any 'udp port 500 or udp port 4500 or esp'
```

DNS resolver exercise:

```bash
/opt/trouble-lab/bin/repo-health
cat /opt/trouble-lab/exercises/08-dns/resolver-note.txt
sudo tcpdump -ni any 'udp port 53 or tcp port 8443'
```

Child-exec `strace` exercise:

```bash
strace -f -s 256 -o /tmp/release-auditor.strace /opt/trouble-lab/bin/release-auditor
grep -n 'execve\\|manifest-lint\\|ENOENT' /tmp/release-auditor.strace
```

## Folder layout

```text
tcpdump-strace-troubleshooting-lab/
  README.md
  LAB-BACKGROUND.md
  Vagrantfile
  exercises/
  files/
  provision/
  scripts/
  src/
```

## Exercise design

Everything in the VM is staged under `/opt/trouble-lab`:

- `/opt/trouble-lab/bin`: lab executables and helper wrappers you investigate
- `/opt/trouble-lab/exercises`: scenario data and notes
- `/opt/trouble-lab/logs`: service-side logs
- `/opt/trouble-lab/backend`: backend service assets
- `/opt/trouble-lab/pki`: client-side material for the mTLS exercise
- `/opt/trouble-lab/busybox`: busybox-specific artifacts and notes

That makes it easy to add another drill later:

1. add a new source file or helper script in this repo
2. add an exercise doc under `exercises/`
3. update `provision/opsbox.sh` or `provision/backend.sh` to stage it
4. or add it to `provision/busybox.sh` if it belongs on the target host
5. optionally extend `labctl`

## Notes

- `strace` is installed from the base Ubuntu package during provisioning
- the PKI for the mTLS drill is generated during provisioning under `/vagrant/.lab-generated/pki`
