# Exercise 02: render-pipeline crash triage

`render-pipeline` crashes when fed a specific job file. The application team says the output is useless: the process dies before printing anything meaningful. The same binary processes other jobs without issue. No source is available on the host.

## Objective

Reconstruct the crash path entirely from syscall evidence. Trace the process from startup through the fatal signal without attaching a debugger. Determine which input field is missing or malformed relative to a known-good job, and identify the exact system call and signal that terminates the process. Decide from the trace alone whether this warrants escalation to gdb or whether strace evidence is sufficient to diagnose the root cause and characterize the missing input validation.

## Success criteria

- Name the terminating signal and the last user-visible syscall sequence in the trace preceding it
- Identify which job field is absent in the failing input and present in the working one
- Explain specifically why the absent field causes a crash rather than a handled error, given what the trace shows
- Give a verdict on whether gdb would add material information beyond what the strace trace already proves
