# Exercise 11: `LD_PRELOAD` Userland Persistence On A Support Helper

## Story

On `busybox`, a support utility called `support-report` still completes successfully, but a responder noticed signs that extra code may be running before the binary's own `main()` logic. No crash is visible, and the helper's stdout looks normal.

Your job is to determine whether the helper is being launched with an injected shared object, how that injection is applied, and why it matters to a red teamer or penetration tester evaluating persistence and post-exploitation risk.

## Assignment

- determine whether the helper's runtime environment injects a shared object before execution
- prove the injected object is loaded by the dynamic linker rather than by the application itself
- identify where the preload is configured
- assess whether the current setup looks like benign instrumentation, stealthy persistence, or a high-risk foothold
- remove the unsafe preload and verify the helper still works normally

## Initial access

On `busybox`:

```bash
systemctl cat support-report.service
sudo strace -f -s 256 -o /tmp/support-report.strace \
  /usr/bin/env LD_PRELOAD=/opt/trouble-lab/busybox/lib/libsessiontap.so /opt/trouble-lab/bin/support-report
```

Useful follow-up:

```bash
grep -n 'libsessiontap\|ld\.so\|openat\|execve' /tmp/support-report.strace
strings /opt/trouble-lab/busybox/lib/libsessiontap.so | head
cat /opt/trouble-lab/exercises/11-preload/ops-note.txt
journalctl -u support-report.service -n 20
```

## Deliverable standard

- Which shared object is injected into the helper at runtime?
- What evidence shows the object is loaded by the dynamic linker before the helper starts doing its own work?
- Where is the preload configured?
- Why is this more dangerous than a normal plugin or optional helper library?
- What is the smallest fix that preserves the helper while removing the persistence mechanism?

## Scope

The relevant files and configuration are:

```text
/etc/systemd/system/support-report.service
/opt/trouble-lab/bin/support-report
/opt/trouble-lab/busybox/lib/libsessiontap.so
/opt/trouble-lab/exercises/11-preload/ops-note.txt
```

After you think you know the issue, remove only the preload mechanism and rerun:

```bash
sudo systemctl daemon-reload
sudo systemctl start support-report.service
/opt/trouble-lab/bin/support-report
```

## Success criteria

- you can prove the preload chain with `strace`
- you can explain why this is a realistic userland persistence technique
- the helper still runs successfully after the preload is removed
