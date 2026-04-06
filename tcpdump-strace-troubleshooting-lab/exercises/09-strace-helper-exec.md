# Exercise 9: Release Auditor Fails On Helper Exec

## Story

A release validation wrapper called `release-auditor` is supposed to run a manifest linter before a deployment is approved. The wrapper now exits with:

```text
fatal: release audit failed
```

The manifest looks normal, and the deployment team says nothing changed in the wrapper itself. You need to determine whether the breakage is in wrapper logic, helper discovery, or the helper binary itself.

## Assignment

- trace the wrapper and all child processes it starts
- determine whether linting ever actually begins
- identify the failing `execve` path and the runtime state that produced it
- explain why the wrapper message is too generic to diagnose the issue by itself
- correct the stale runtime path and verify that the helper executes successfully

## Initial access

On `opsbox`:

```bash
/opt/trouble-lab/bin/release-auditor
strace -f -s 256 -o /tmp/release-auditor.strace /opt/trouble-lab/bin/release-auditor
```

Useful follow-up:

```bash
grep -n 'execve\|manifest-lint\|ENOENT\|release-auditor.conf' /tmp/release-auditor.strace
cat /opt/trouble-lab/exercises/09-exec/release-auditor.conf
ls -l /opt/trouble-lab/tools/releases
```

## Deliverable standard

- Which helper path is the wrapper trying to execute?
- Does the failure happen before linting starts, or inside the linter?
- Which `execve` call fails, and with what error?
- What local runtime path needs to be corrected?
- Why do you need `strace -f` here instead of tracing only the parent?

## Scope

The relevant files are:

```text
/opt/trouble-lab/exercises/09-exec/release-auditor.conf
/opt/trouble-lab/tools/releases/
```

After correcting the local runtime path, rerun:

```bash
/opt/trouble-lab/bin/release-auditor
```

## Success criteria

- a trace file is written by `strace`
- you can point to the exact failing `execve`
- the wrapper succeeds after fixing the stale helper path
