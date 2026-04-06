# Exercise 13: Attach To A Running Backup Agent And Capture Secret Reads

## Story

On `busybox`, a root-owned backup agent periodically refreshes object-store credentials from a protected local file and then continues its sync loop. The file is not readable to ordinary users, but a red-team operator wants to know whether live syscall tracing can still expose the material when the process rereads it.

Your job is to attach to the running agent, catch the next credential refresh, and extract the sensitive data from the agent's own file reads.

## Assignment

- identify the long-lived process that performs the credential refresh loop
- attach `strace` to the running process rather than restarting it
- capture the next `openat` and `read` sequence against the protected credential file
- recover the useful fields from the live file read
- explain why protected file permissions alone do not stop this class of observation

## Initial access

On `busybox`:

```bash
systemctl status backup-agent.service
pgrep -af backup-agent
sudo strace -s 256 -e openat,read -p <running-pid>
```

Useful follow-up:

```bash
systemctl cat backup-agent.service
cat /opt/trouble-lab/exercises/13-attach-read/ops-note.txt
ls -ld /opt/trouble-lab/busybox/secrets
ls -l /opt/trouble-lab/busybox/secrets
```

## Deliverable standard

- Which protected file does the running process reread?
- What sensitive fields become visible in the trace?
- How can you tell the data came from the process's own `read()` calls rather than from a command-line argument?
- Why is this a realistic technique for post-exploitation collection or lateral-movement prep?
- What host hardening or policy would reduce this exposure?

## Scope

Relevant files and runtime evidence:

```text
/etc/systemd/system/backup-agent.service
/opt/trouble-lab/bin/backup-agent
/opt/trouble-lab/exercises/13-attach-read/ops-note.txt
/opt/trouble-lab/busybox/secrets/
```

You do not need to restart the service. Wait for the next refresh interval and capture the live read activity.

## Success criteria

- you can attach to the live process and catch the next secret refresh
- you can recover useful credential material from the trace
- you can explain why attaching to a privileged running process can bypass the practical protection of file permissions
