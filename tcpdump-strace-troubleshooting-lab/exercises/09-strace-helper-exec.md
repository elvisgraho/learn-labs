# Exercise 09: release-auditor fails, linter never runs

`release-auditor` exits "fatal: release audit failed". The wrapper binary forks a helper to lint a release manifest. No lint output is produced. The manifest file is untouched and valid. The binary itself has not changed.

## Objective

Prove whether the failure occurs inside the wrapper's own logic or in the child it spawns. Tracing only the parent process is not sufficient — the interesting failure happens in the child exec path. Recover the exact binary path the wrapper attempts to execute, identify the errno returned by the exec syscall, and determine what exists at that path versus what the wrapper expects. Fix only the stale path reference without changing the manifest or the wrapper binary.

## Success criteria

- Show the exact `execve` call from the trace, including the full path argument and the errno
- Explain why the path fails: missing binary, broken symlink, or wrong directory — with filesystem evidence
- Identify the specific path element that is stale and what the correct value should be
- Confirm `release-auditor` prints a successful validation after the fix
