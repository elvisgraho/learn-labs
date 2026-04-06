# Exercise 2: Render Pipeline `strace` Triage

## Story

A short-lived rendering binary crashes when a specific job file is processed. The application team says they "cannot reproduce anything useful" because the process dies too fast and the last console output is incomplete.

You need to reconstruct the crash path from syscall evidence and explain what class of input defect triggered it.

## Assignment

- trace the process from startup without losing the failure
- identify the last meaningful file and output activity before termination
- determine whether the process exits cleanly, aborts, or dies on a signal
- compare failing and non-failing inputs to isolate the triggering condition
- explain what application-side validation is missing

## Initial access

On `opsbox`:

```bash
strace -f -s 256 -o /tmp/render-pipeline.strace \
  /opt/trouble-lab/bin/render-pipeline /opt/trouble-lab/exercises/02-crash/jobs/bad-job.txt
```

## Suggested workflow

Keep the trace on disk so you can inspect it after the process dies:

```bash
tail -n 40 /tmp/render-pipeline.strace
grep -n 'SIGSEGV\|SIGABRT\|read(\|write(' /tmp/render-pipeline.strace
```

Run the good input only after you understand the failing one:

```bash
/opt/trouble-lab/bin/render-pipeline /opt/trouble-lab/exercises/02-crash/jobs/good-job.txt
```

## Deliverable standard

You should be able to answer all of these:

- Which file is read immediately before the crash path becomes visible?
- What was the program able to parse successfully, and what field is absent or invalid?
- Which terminating signal appears in the trace?
- Why is `strace` sufficient here, and what would justify escalating to `gdb`?

## Success criteria

- a trace file is written by `strace`
- you can identify the terminating signal and the final useful syscall sequence
- you can explain how the bad job file differs from the good one and why that produces a crash instead of a handled error
