# Exercise 18: OpenVPN is "connected" but the enclave host is unreachable

On `opsbox`, the OpenVPN client profile `partner-admin` connects successfully. The daemon logs show "Initialization Sequence Completed." The `tun0` interface exists and holds the expected tunnel address. The enclave host at 10.88.14.25 is unreachable.

## Objective

Prove that the VPN control plane and data plane can disagree and identify the exact reason they disagree here. Determine where packets to 10.88.14.25 actually go before the fix — do they enter the tunnel, leak to the default gateway, or fail another way — using a combination of route table inspection and packet capture. The OpenVPN client uses an external script to apply routes on tunnel startup; that script is the failure domain. Identify what it applies versus what it should apply, fix only the route source, and confirm the enclave host becomes reachable over `tun0`.

## Success criteria

- Show with `ip route get 10.88.14.25` and a packet capture where traffic goes before the fix
- Identify the specific file the `up` script reads and state the route it applies versus the route required to cover 10.88.14.25
- Confirm traffic to 10.88.14.25 enters `tun0` and the enclave service responds after the fix
- Explain in one sentence why "Initialization Sequence Completed" in the OpenVPN log is an unreliable indicator of data-plane correctness
