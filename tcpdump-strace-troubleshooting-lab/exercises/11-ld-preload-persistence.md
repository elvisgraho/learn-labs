# Exercise 11: support-report behaves differently as a service

`support-report` runs cleanly when invoked from the shell. Under systemd it produces the same output, but something executes before the binary's own logic runs. The binary has not changed. The service unit has not been visibly modified by operators.

## Objective

Determine why the binary's runtime behavior differs between a direct shell invocation and execution under the service. Tracing the binary directly from your shell is a starting point, not a solution — the interesting activity only appears when the binary runs in its service context. Identify the mechanism injecting code before the binary reaches `main()`, recover the exact shared object involved, prove from trace evidence the order in which file opens occur, and explain why this technique is more operationally relevant than patching the binary directly. Remove only the injection mechanism and verify the service still functions.

## Success criteria

- Name the shared object loaded before the binary's own logic, the exact config path that causes it to be loaded, and which service environment variable is responsible
- Show from a trace taken in the correct execution context that the injected constructor runs before the binary opens its first normal file
- Explain why tracing the binary from a clean shell produces a misleading result
- Confirm the service still runs successfully after removing the injection, and that the injected log entry no longer appears
