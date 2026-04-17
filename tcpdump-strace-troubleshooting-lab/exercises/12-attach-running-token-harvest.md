# Exercise 12: recover auth material from a running uploader

A root-owned upload service has been running on `busybox` for days. The token file it reads is protected: `root:root 0600`. A pentest lead wants to know whether that protection means the token is unrecoverable to a non-root operator, or whether live process state tells a different story.

## Objective

Attach to the running process without restarting it and recover the authentication token as it appears in live execution. The service spawns a child process on a fixed interval; the token does not appear in `/proc/<pid>/environ` or the parent's command line — it becomes visible only during child execution. Determine the interval, attach early enough to catch the next child spawn, and extract the token from the exec arguments. Explain specifically why the file permission model fails to prevent this class of credential observation post-exploitation.

## Success criteria

- State the PID of the process you attach to and the interval between child spawns
- Show the exact `execve` syscall from the trace with the full argument vector containing the token
- State the token value and the URL the child is called with
- Explain the gap between "file is 0600 root-only" and "token is unrecoverable," and name one host hardening measure that would close it
