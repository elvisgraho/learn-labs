# Exercise 20: recover credentials from process heap without a tracer

A root-owned service on `busybox` reads object-store credentials from a protected file every 20 seconds and holds them in memory during the sleep interval. The file is `root:root 0600`. You have established a shell as `vagrant`. You want the credential material but you do not want to attach a child tracer process — no `strace`, no `gdb`.

## Objective

Recover the object-store credentials from the running process's memory directly using the `/proc` filesystem, without spawning any tracer subprocess. The process reads multiple fields from the credential file each cycle; not all of them are retained in named variables — determine from the binary's behavior which fields are resident in memory between reads and for how long. Parse `/proc/<pid>/maps` to identify the relevant memory region, then read from `/proc/<pid>/mem` at the correct offset. Recover the exact credential values and explain why this technique leaves a different forensic signature than `strace -p` and which OS control would prevent it.

## Success criteria

- Identify the target process and the memory region type where the credential material is resident during the sleep interval
- Recover the values of `ACCESS_KEY_ID` and `SECRET_ACCESS_KEY` from process memory using only `/proc/<pid>/maps` and `/proc/<pid>/mem`
- Explain why these fields are present in process memory even though the binary's source logic only explicitly retains one field across loop iterations
- State the forensic difference between this technique and `strace -p` attachment, and name the Linux security mechanism that governs access to `/proc/<pid>/mem`
