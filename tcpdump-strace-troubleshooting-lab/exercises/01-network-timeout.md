# Exercise 1: Order Sync Fails Upstream

## Story

You have been dropped onto `opsbox` because a scheduled job called `order-sync` stopped delivering data to an internal API after a cutover window. The only application-side evidence is:

```text
fatal: upstream handshake failed
```

You are expected to explain the failure path with packet-level evidence and make the minimum host-side correction needed to restore service.

## Assignment

- establish what destination the client is really attempting to reach
- prove whether the failure is routing, name resolution, TCP setup, or application rejection
- distinguish the documented target from the live runtime target
- repair the local drift without changing the binary
- verify recovery with both the client and an independent check

## Initial access

On `opsbox`:

```bash
/opt/trouble-lab/bin/order-sync
getent hosts inventory-api.internal backend
```

Capture only what you need:

```bash
sudo tcpdump -ni any 'tcp port 8443'
```

## Deliverable standard

You should be able to answer all of these without hand-waving:

- What exact socket destination does the process attempt first?
- Which host mapping or resolver path causes that destination to be chosen?
- What does the packet flow show: SYN timeout, reset, or successful three-way handshake followed by application traffic?
- Why is the application message misleading relative to the real failure?
- What is the smallest corrective change that restores the intended backend path?

Your evidence should include:

- one packet capture or equivalent observation that proves the live destination
- one host-side artifact that explains why that destination was selected
- one independent validation that the documented backend is healthy

## Scope

The scenario relies on host-side runtime state and local name resolution evidence. If you need the runtime config path, derive it from process behavior and local artifacts rather than from the exercise text.

After you think you know the issue, correct only the stale local state and rerun:

```bash
/opt/trouble-lab/bin/order-sync
curl http://backend:8443/health
```

## Success criteria

- you can reconstruct the failure path from name resolution through TCP behavior
- you can justify why the fix belongs on the host rather than in the application
- `order-sync` finishes with a success message
