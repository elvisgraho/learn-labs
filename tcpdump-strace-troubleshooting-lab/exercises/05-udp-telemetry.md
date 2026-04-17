# Exercise 05: telemetry-probe rejected

`telemetry-probe` exits "fatal: telemetry collector unavailable". The collector team says their service is running and receiving traffic, but not traffic they will respond to. The probe has worked before and the binary has not changed.

## Objective

Determine exactly where in the probe's execution the failure occurs: at socket creation, source port binding, connect, send, or receive. The probe's behavior is more constrained than a typical UDP client — characterize what it does to its local socket before sending, explain why, and prove whether the failure is local (port already claimed) or remote (collector rejecting the probe's identity). Correlate strace output with a packet capture to separate "traffic never left" from "traffic left but collector didn't reply." Fix the configuration that causes the collector to reject the probe and verify a full request-reply exchange.

## Success criteria

- State exactly which syscall fails or which recv return value indicates rejection, with the errno or received data
- Prove whether UDP traffic leaves the host and whether any reply arrives, using packet capture
- Identify the specific config key whose value causes the collector to reject the probe's identity
- Confirm `telemetry-probe` reports the collector is reachable after the fix
