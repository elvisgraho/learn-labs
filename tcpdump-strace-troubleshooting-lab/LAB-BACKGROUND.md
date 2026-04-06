# Lab Background

This lab is about host-centric troubleshooting, not exploitation.

It is also intentionally not a first-contact lab. The scenarios assume you already know how to run `tcpdump`, `strace`, `ss`, `systemctl`, and basic TLS or DNS validation tools. The value is in interpreting ambiguous evidence and choosing the right narrow fix.

You are practicing how to answer two operational questions:

1. What is this process actually doing on the network?
2. What is this process doing right before it fails, and which syscalls prove it?

The extended lab also adds two more operator questions:

3. Is this failure an application problem, or is TLS policy blocking it?
4. Is this scheduled activity legitimate maintenance, or persistence that deserves investigation?
5. Is this UDP service actually unreachable, or is the client simply aimed at the wrong place?
6. Did the program fail because the remote system is bad, or because local file access is broken?
7. Is this unexpected listener a harmless bridge, or a relay that widens access in a dangerous way?
8. Did the service fail because the backend is down, or because the host no longer resolves it correctly?
9. Did the wrapper fail in its own logic, or in a child helper it tried to `execve`?
10. Does a privileged maintenance job resolve helpers safely, or is it one writable path away from escalation?
11. Is a helper running on its own merits, or is the dynamic linker injecting extra code before `main()`?
12. If you cannot restart a live service, can you still recover its tokens by attaching to the running parent and following child execs?
13. If a privileged daemon rereads secrets periodically, can you capture that material from the live process without direct file access?
14. Is the encrypted tunnel itself broken, or is the forwarded destination behind it wrong?
15. Does the VPN fail because the local interface is down, or because the peer endpoint no longer matches reality?

## Why `tcpdump`

Many application errors hide the real cause:

- wrong destination IP
- wrong port
- failed handshake
- reset by peer
- retries that never reach the intended service

When the program log only says "upstream failed", packet capture gives you the truth. In a real engagement that often matters more than the app log.

## Why `strace`

Many Linux failures are easier to understand once you stop treating the program as a black box. `strace` shows you the system calls a process makes, the files it opens, the sockets it touches, the data lengths it reads and writes, and the signals that terminate it.

In this lab, the traced programs are small on purpose so you can learn the workflow quickly:

- trace a short-lived process from startup
- watch config and input files being opened and read
- identify the last useful syscalls before failure
- correlate a terminating signal with the observed behavior

## Why the busybox extension

Real admin and red-team troubleshooting rarely happens on a perfectly clean single-purpose host. Mixed-role systems accumulate:

- forgotten timers
- brittle certificate settings
- home-grown automation
- ambiguous logs that could mean "broken" or "compromised"

The `busybox` VM is there to give you that texture without making the lab too large.

## Learning goals

By the end of the lab you should be comfortable doing all of these without guessing:

- choosing a focused `tcpdump` filter
- telling the difference between silence, resets, and a working handshake
- using `strace -o` on a short-lived process without losing the trace
- reading `openat`, `read`, `connect`, `write`, and signal lines to reconstruct failure flow
- recognizing when `strace` is enough and when deeper debugging with `gdb` would be the next step
- recognizing an mTLS handshake failure from symptoms and packet behavior
- recognizing when a host-side mapping or local credential file is the real problem, not the remote service
- tracing suspicious scheduled activity through `systemd`, logs, scripts, and network traffic
- reasoning about UDP flows where the important evidence is an absent reply
- using `strace` to prove a permissions problem instead of blaming the remote service
- identifying when a box is relaying traffic between networks or services in a way that creates pivot opportunities
- separating DNS-path failures from application or TCP failures
- following forked child processes in `strace` until the failing `execve`
- recognizing privileged helper-resolution patterns that create realistic path-hijack opportunities
- recognizing userland persistence through `LD_PRELOAD` and dynamic linker behavior
- attaching to live processes with `strace -p` or `strace -f -p` without losing the useful event
- recognizing how helper arguments and secret rereads can expose high-value data during post-exploitation
- understanding how SSH local forwards behave when the transport is healthy but the remote target is wrong
- understanding how WireGuard interface state, peer endpoint, and handshakes fit together

## Success looks like

- you can explain exactly why `order-sync` fails before changing anything
- you can correct the network scenario and verify the fixed behavior
- you can trace `render-pipeline` and identify the bad-input path before the crash
- you can identify the terminating signal and the file activity that leads up to it
- you can explain why `partner-check` fails before editing its config
- you can prove when `partner-check` is blocked by local key access rather than backend reachability
- you can identify the suspicious persistence path on `busybox`
- you can explain why `telemetry-probe` fails and which UDP port should be used
- you can identify the exact failing file-access syscall in `artifact-puller`
- you can identify and explain the forwarding path of a suspicious relay service on `busybox`
- you can prove when `repo-health` fails before TCP because the wrong resolver is in use
- you can identify the stale helper path that breaks `release-auditor`
- you can identify when a privileged maintenance job is vulnerable because it resolves a shadowed helper first
- you can prove when a helper is running with an injected preload library rather than standing alone
- you can recover a useful bearer token by attaching to a running process at the right point in its execution cycle
- you can recover protected credential material when a running privileged agent rereads it
- you can prove why an SSH tunnel can look healthy while still forwarding to the wrong backend target
- you can prove when a WireGuard peer endpoint has drifted even though `wg0` still exists locally

Across all of those, success also means:

- you avoid blind trial-and-error changes
- you can defend your conclusion from artifacts or packets, not intuition
- you choose the smallest fix that restores function without weakening the system

## How future exercises fit in

The lab is structured so you can add more scenarios without rebuilding the topology:

- network drills can reuse `opsbox` and `backend`
- syscall-tracing drills can reuse the same `/opt/trouble-lab/bin` staging area
- host triage drills can reuse `busybox` and the backend collector
- `labctl` can grow into a simple scenario manager over time
