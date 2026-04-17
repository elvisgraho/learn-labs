# Exercise 03: partner-check mTLS failure

`partner-check` returns "fatal: partner status check failed". The backend team confirms their service is up and reachable. The only output on the client side is that single line.

## Objective

Determine whether the failure is transport (TCP), server-side TLS, or local credential access, and prove each layer's state independently. The probe is a shell script that invokes a subprocess; tracing only the parent process will not be sufficient. Identify the exact file the probe attempts to access as its client credential, what permission condition blocks it, and why that condition exists. Fix the access problem with the minimum change that doesn't weaken the TLS configuration or broaden access to the key material beyond what the probe requires.

## Success criteria

- Prove with packet evidence whether TCP reaches the backend and whether TLS negotiation begins
- Name the specific syscall, file path, and errno that block client certificate presentation
- Explain the permission model that causes the access failure and who owns the key material
- Confirm `partner-check` returns a healthy response after the fix, without changing TLS parameters
