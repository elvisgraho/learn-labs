# Exercise 08: repo-health fails, repository appears unreachable

`repo-health` exits "fatal: repository health check failed". The repository team confirms the service is running on the backend host. The binary has not changed, and the failure began after a maintenance window that included network configuration updates to `opsbox`.

## Objective

Prove whether the binary ever reaches the TCP connect phase or fails earlier. The hostname the binary resolves is hardcoded; do not assume the current resolver configuration is correct or complete. Capture DNS traffic during a run and determine whether any query leaves the host, where it goes, and whether a response arrives. Identify the resolver that should be authoritative for internal names, verify it answers correctly for the failing hostname, and fix only the resolver configuration. Do not modify `/etc/hosts` or the binary.

## Success criteria

- State the nameserver currently configured on `opsbox` and prove with packet capture that it doesn't answer
- Name the correct authoritative nameserver for internal names and verify it resolves the failing hostname to the right IP
- Show with a packet capture that the binary never attempts a TCP connection before the fix
- Confirm `repo-health` succeeds after updating only the resolver configuration
