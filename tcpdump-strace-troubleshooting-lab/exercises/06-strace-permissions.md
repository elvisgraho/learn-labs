# Exercise 06: artifact-puller fails before touching the network

`artifact-puller` exits "fatal: repository sync failed". The repository is healthy. The binary exits before any network traffic is generated.

## Objective

Prove whether the failure is a local preflight condition or a remote dependency. Use syscall tracing to identify the last successful file access and the first failing one, and determine from the errno whether the problem is a wrong path, a missing file, or a permission denial. Do not assume the binary reads only one file before failing — trace the full sequence. Fix the access condition with the smallest change that doesn't leave sensitive material broadly readable, and verify the binary succeeds.

## Success criteria

- Name every file the binary opens before the failure, in order, and state which open succeeds and which fails
- State the exact syscall, file path, and errno at the point of failure
- Explain the permission model on the failing file: owner, mode, and which user the process runs as
- Confirm `artifact-puller` succeeds after the fix without making the protected file world-readable
