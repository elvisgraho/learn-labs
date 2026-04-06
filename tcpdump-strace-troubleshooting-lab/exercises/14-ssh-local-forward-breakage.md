# Exercise 14: SSH Local Forward Exists But The Remote Side Is Wrong

## Story

On `busybox`, a long-lived SSH tunnel is supposed to expose a backend-only admin endpoint on a local maintenance port. The tunnel process stays up, the local listener exists, and operations assumes that means the path is healthy.

It is not. Your job is to prove where the forward terminates, why the encrypted transport is misleading, and what minimal change restores the intended path.

## Assignment

- identify the systemd unit and live `ssh` process that own the local forward
- prove that the local listener is created by an SSH tunnel rather than by the target application
- determine which remote host and remote port the tunnel actually targets
- distinguish "SSH transport is established" from "the forwarded application path works"
- correct only the stale forwarding target and verify recovery

## Initial access

On `busybox`:

```bash
systemctl status backend-admin-tunnel.service
ss -ltnp | grep 16443
curl -sv http://127.0.0.1:16443/health
sudo tcpdump -ni any host 192.168.56.20 and tcp port 22
```

Useful follow-up:

```bash
systemctl cat backend-admin-tunnel.service
ps -fp "$(pgrep -f 'ssh -NT')"
journalctl -u backend-admin-tunnel.service -n 20
cat /opt/trouble-lab/exercises/14-ssh-tunnel/ops-note.txt
```

## Deliverable standard

- Which local port is being forwarded?
- Which backend host and remote port does the tunnel actually target?
- What evidence shows the SSH transport is healthy even though the application path is not?
- Why can a local forward look "up" while the remote service behind it is still unreachable?
- What is the smallest safe fix?

## Scope

Relevant files and runtime artifacts:

```text
/etc/systemd/system/backend-admin-tunnel.service
/opt/trouble-lab/exercises/14-ssh-tunnel/ops-note.txt
/opt/trouble-lab/busybox/ssh/
```

After correcting the stale forward target, reload the unit and verify:

```bash
sudo systemctl daemon-reload
sudo systemctl restart backend-admin-tunnel.service
curl http://127.0.0.1:16443/health
```

## Success criteria

- you can explain how the local SSH forward works end to end
- you can prove why the tunnel stayed established while the application path still failed
- the forwarded admin endpoint becomes reachable after a targeted fix
