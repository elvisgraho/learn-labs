# Exercise 14: backend admin endpoint unreachable despite tunnel being "up"

On `busybox`, operators connect to a backend admin API through a local SSH forward maintained as a systemd service. The service is in the `active (running)` state. The local listener exists. Connecting to it returns an error.

## Objective

Determine why the local listener exists but the admin endpoint is unreachable. Do not assume the SSH session state tells you whether the forwarded application path works — prove each layer independently. Recover the exact forward specification from the running process, identify where the tunnel terminates on the remote host, and determine whether the remote service actually listens at that destination. Compare the running service definition against the maintained local SSH client profile and explain the drift. Fix only the stale forward target; do not rebuild the tunnel from scratch or change the remote host.

## Success criteria

- State the local port, remote host, and remote port specified in the running `ssh` process arguments
- Prove with a connection attempt whether the remote service is reachable at the configured destination
- Identify the client profile file that represents the intended configuration and state what it specifies versus what the service runs
- Confirm the admin endpoint responds after correcting the forward target and restarting the service
