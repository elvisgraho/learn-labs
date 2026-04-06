# Exercise 6: Artifact Puller Secret Access Failure

## Story

A deployment helper called `artifact-puller` is supposed to fetch release metadata from a protected internal repository. The job fails with a useless message:

```text
fatal: repository sync failed
```

The application owner insists the config is correct and the repository is healthy. You need to prove whether this is really a remote dependency problem or a local preflight failure.

## Assignment

- trace the helper from startup
- identify the last relevant configuration and secret-access syscalls before failure
- determine whether the breakage is pathing, permissions, or file contents
- explain why the program never gets far enough for repository health to matter
- restore access with a sensible local fix and verify success

## Initial access

On `opsbox`:

```bash
/opt/trouble-lab/bin/artifact-puller
strace -f -s 256 -o /tmp/artifact-puller.strace /opt/trouble-lab/bin/artifact-puller
```

Useful follow-up:

```bash
grep -n 'artifact-puller.conf\|repo-token.txt\|EACCES\|ENOENT' /tmp/artifact-puller.strace
cat /opt/trouble-lab/exercises/06-auth/artifact-puller.conf
ls -l /opt/trouble-lab/exercises/06-auth
```

## Deliverable standard

- Which config file is successfully read before the failure?
- Which secret path is attempted next?
- Which syscall and errno prove the real failure mode?
- Why is blaming the repository incorrect here?
- What is the minimum fix that restores the helper without making the secret broadly readable?

## Scope

The scenario files live in:

```text
/opt/trouble-lab/exercises/06-auth/
```

After correcting the local issue, rerun:

```bash
/opt/trouble-lab/bin/artifact-puller
```

## Success criteria

- a trace file is written by `strace`
- you can point to the exact failing syscall and explain its operational impact
- the helper succeeds after a sensible fix
