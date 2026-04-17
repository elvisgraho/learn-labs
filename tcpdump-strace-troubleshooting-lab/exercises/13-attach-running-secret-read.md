# Exercise 13: extract credentials from a running backup agent

A root-owned backup agent on `busybox` holds a refresh loop that periodically reads a credential file. The file is `root:root 0600`. You have a shell as `vagrant`. Direct file access is blocked.

## Objective

Without restarting the agent and without reading the file directly, recover the credential material by attaching to the running process and observing its next read cycle. Determine how frequently the agent rereads credentials and which specific fields it accesses. The goal is not just to recover data — it is to understand what class of host access level is required to perform this observation, and whether that level is realistic for a post-exploitation scenario on a shared Linux host. Explain the gap between file ACL protection and process-level observability, and name what OS or kernel-level control would actually prevent this.

## Success criteria

- State how frequently the agent rereads the credential file and which syscalls are visible in the attach trace
- Recover the specific credential fields (key names and values) from the trace's read output
- Explain exactly what privilege level is required to attach `strace` to a root-owned process and why that matters for the threat model
- Name one Linux security control (not just file permissions) that would prevent syscall observation of a privileged process
