# Exercise 12: Attach To A Running Mirror Uploader And Recover Its Token

## Story

On `busybox`, a root-owned mirror uploader has been running for days and operations does not want it restarted during the maintenance window. A pentest lead wants to know what internal endpoint it talks to and whether its authentication material can be recovered from live execution.

Your job is to attach to the already-running process, wait for its next upload cycle, and extract the high-value data without modifying the service.

## Assignment

- identify the long-lived parent process that owns the upload loop
- attach `strace` to the running process instead of starting a fresh trace from launch
- follow child processes closely enough to catch the helper it spawns on each upload interval
- recover the internal endpoint and bearer token used for authentication
- explain why this is a realistic post-exploitation data-exposure path

## Initial access

On `busybox`:

```bash
systemctl status mirror-uploader.service
pgrep -af mirror-uploader
sudo strace -f -s 256 -e execve -p <running-pid>
```

Useful follow-up:

```bash
systemctl cat mirror-uploader.service
sed -n '1,220p' /usr/local/sbin/mirror-uploader
cat /opt/trouble-lab/exercises/12-attach-token/ops-note.txt
journalctl -u mirror-uploader.service -n 20
```

## Deliverable standard

- Which already-running process should you attach to?
- Which child process actually performs the network request?
- What exact internal URL does the job hit?
- What bearer token or equivalent credential appears in live execution?
- Why is passing this data through helper arguments dangerous even on an internal host?

## Scope

Relevant files and runtime evidence:

```text
/usr/local/sbin/mirror-uploader
/etc/systemd/system/mirror-uploader.service
/opt/trouble-lab/exercises/12-attach-token/ops-note.txt
```

You do not need to restart the service. Wait for the next interval and collect the evidence live.

## Success criteria

- you can attach to the live process and follow the right child execution path
- you can recover the internal endpoint and token from the trace
- you can explain why `strace -f -p` is useful here when startup tracing is not practical
