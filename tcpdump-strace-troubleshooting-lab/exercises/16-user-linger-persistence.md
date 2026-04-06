# Exercise 16: User-Level `systemd` Linger Persistence On Busybox

## Story

`busybox` has a low-privilege service account that should only run short-lived reporting tasks during business hours. During a routine review, someone noticed outbound TLS sessions leaving the host long after all expected jobs had finished, and there is concern that a user-scoped service may be surviving independently of any active login session.

Your job is to investigate it the way a red team operator or responder would: prove the persistence primitive, map the execution chain, and decide whether the behavior looks like sanctioned automation, dual-use collection, or a quiet foothold.

## Assignment

- determine whether a user-scoped `systemd` service is being kept alive with linger
- identify the user, unit, and executable responsible for the outbound sessions
- prove whether the service survives without an interactive login
- inspect what local artifacts are read before the connection is made
- make a containment recommendation that preserves legitimate access as much as possible

## Initial access

On `busybox`:

```bash
loginctl list-users
loginctl user-status svc-sync
sudo -u svc-sync systemctl --user list-units --type=service
sudo -u svc-sync systemctl --user status session-cache.service
```

To observe the network behavior:

```bash
sudo tcpdump -ni any host 192.168.56.20 and tcp port 443
sudo -u svc-sync systemctl --user restart session-cache.service
```

## Useful follow-up

```bash
loginctl show-user svc-sync
sudo -u svc-sync systemctl --user cat session-cache.service
sudo -u svc-sync journalctl --user -u session-cache.service -n 30
sed -n '1,220p' /home/svc-sync/.config/systemd/user/session-cache.service
sed -n '1,220p' /home/svc-sync/.local/bin/session-cache
sudo strace -f -s 256 -o /tmp/session-cache.strace \
  sudo -u svc-sync /home/svc-sync/.local/bin/session-cache
grep -n 'openat\\|connect\\|execve' /tmp/session-cache.strace
cat /opt/trouble-lab/exercises/16-linger/operator-note.txt
```

## Deliverable standard

- Is linger enabled for `svc-sync`, and why does that matter for persistence?
- Which user-scoped unit starts the activity, and what exact executable path does it launch?
- What evidence shows the service can run without an active interactive session?
- What files, identifiers, or host metadata are accessed before the outbound TLS connection?
- Does the evidence support legitimate background automation, stealthy persistence, or an ambiguous dual-use implant?
- If you were containing this during working hours, would you disable linger, mask the unit, isolate the account, or escalate for owner validation first?

## Scope

Relevant artifacts:

```text
/home/svc-sync/.config/systemd/user/session-cache.service
/home/svc-sync/.local/bin/session-cache
/opt/trouble-lab/exercises/16-linger/operator-note.txt
```

## Success criteria

- you can name the persistence primitive as user-level `systemd` plus linger
- you can prove the execution path from the user unit to the executable and outbound connection
- you can explain why lingering user services are a realistic persistence mechanism on shared Linux infrastructure
