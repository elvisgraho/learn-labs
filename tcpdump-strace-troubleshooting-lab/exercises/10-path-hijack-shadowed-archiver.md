# Exercise 10: Shadowed Archiver In A Root Maintenance Job

## Story

On `busybox`, a root-owned maintenance task called `inventory-snapshot` still succeeds, but a reviewer flagged its execution chain as a potential privilege-escalation path. The team that owns the host says it is "just a compatibility shim" left over from an older tooling migration.

Your job is to determine whether the concern is real, which binary actually runs when the job calls `tar`, and how serious the pathing mistake would be on a host used by many operators.

## Assignment

- trace the root-owned job closely enough to see which executable really handles archive creation
- determine whether command resolution depends on a nonstandard `PATH`
- identify whether the first matching helper lives in a writable or delegated location
- distinguish "works today" from "safe to leave in production"
- produce a short risk statement from a red-team or pentest perspective

## Initial access

On `busybox`:

```bash
systemctl cat inventory-snapshot.service
sudo strace -f -s 256 -o /tmp/inventory-snapshot.strace /usr/local/sbin/inventory-snapshot
```

Useful follow-up:

```bash
grep -n 'execve' /tmp/inventory-snapshot.strace
sed -n '1,220p' /usr/local/sbin/inventory-snapshot
namei -l /opt/ops-tools /opt/ops-tools/tar
cat /opt/trouble-lab/exercises/10-path/maintenance-note.txt
```

## Deliverable standard

- Which `tar` implementation actually runs when the job executes?
- What `PATH` order causes that resolution to happen?
- Is the shadowed helper in a location that would concern an operator or assessor?
- Does the current behavior indicate an already-compromised host, or a latent escalation opportunity?
- What is the narrowest fix that removes the risk without redesigning the whole job?

## Scope

The scenario files and supporting artifacts live at:

```text
/usr/local/sbin/inventory-snapshot
/opt/ops-tools/
/opt/trouble-lab/exercises/10-path/maintenance-note.txt
```

After you think you understand the issue, correct only the unsafe execution path and rerun:

```bash
sudo strace -f -s 256 -o /tmp/inventory-snapshot-fixed.strace /usr/local/sbin/inventory-snapshot
```

## Success criteria

- you can prove the exact helper resolution path with `strace`
- you can explain why a root-owned job that uses a shadowed binary is dangerous even if it currently succeeds
- you can remove the unsafe path dependency and keep the job functional
