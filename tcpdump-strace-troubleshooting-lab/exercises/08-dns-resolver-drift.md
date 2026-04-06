# Exercise 8: Resolver Drift Breaks Repository Health Check

## Story

An internal repository health probe called `repo-health` stopped working after a network maintenance window. The application team says the repository is online, but the probe now only reports:

```text
fatal: repository health check failed
```

Operations suspects the issue is somewhere between name resolution and the actual HTTP connection path. You need to prove whether the failure happens before TCP ever begins.

## Assignment

- determine which resolver the host is currently using
- observe whether DNS requests leave the host and whether any answers return
- compare default resolution with a direct query to the documented resolver
- prove whether the application ever attempts a TCP connection before the fix
- restore only the resolver path and verify end-to-end recovery

## Initial access

On `opsbox`:

```bash
/opt/trouble-lab/bin/repo-health
cat /opt/trouble-lab/exercises/08-dns/resolver-note.txt
cat /etc/resolv.conf
sudo tcpdump -ni any 'udp port 53 or tcp port 8443'
```

Useful follow-up:

```bash
dig repo.internal
dig @192.168.56.20 repo.internal
```

## Deliverable standard

- Which nameserver does the host consult by default?
- Do DNS requests leave the host, and do they receive any response?
- If you query the documented resolver directly, does `repo.internal` resolve?
- Before the fix, does the application ever reach TCP connect at all?
- Why is this incident better framed as resolver drift than repository outage?

## Scope

The host-side evidence and note are:

```text
/opt/trouble-lab/exercises/08-dns/resolver-note.txt
/etc/resolv.conf
```

After correcting the resolver path, rerun:

```bash
/opt/trouble-lab/bin/repo-health
```

## Success criteria

- you can explain the failed DNS path with packet evidence
- you can show that the documented resolver answers correctly
- the health probe succeeds after a sensible local fix
