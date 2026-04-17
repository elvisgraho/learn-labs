# Exercise 10: inventory-snapshot runs, but what does it actually execute?

`inventory-snapshot` succeeds and produces an archive. A security reviewer flagged the job's execution environment as a potential privilege-escalation surface, but the job owner dismissed it as "just a compatibility shim." The binary runs as root.

## Objective

Prove what binary actually handles archive creation when the job runs — not what you'd expect from the system PATH, but what the job's runtime environment resolves to. The job configures its own execution environment before calling external tools; read the script after you have confirmed the binary resolution from trace evidence, not before. Determine whether the resolved binary is in a location where an unprivileged user could substitute it. Assess whether this is a latent escalation path or already-exploited compromise, and state what the minimum fix is.

## Success criteria

- Name the exact binary path that handles `tar` when the job runs, as confirmed by strace
- State what PATH ordering causes that resolution and where that PATH is set
- Give the ownership and permissions of the resolved binary's parent directory, and explain the escalation implication for a host used by multiple operators
- State the minimum config change that routes `tar` calls to the system binary without breaking the job
