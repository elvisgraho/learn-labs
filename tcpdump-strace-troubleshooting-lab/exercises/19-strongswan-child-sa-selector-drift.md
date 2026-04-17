# Exercise 19: IKE SA is established, traffic to 10.77.9.12 does not flow

On `opsbox`, the strongSwan IKE SA establishes and rekeys normally. `ipsec statusall` shows the connection as ESTABLISHED. Traffic to the backend IPsec admin service at 10.77.9.12 fails. The backend operator insists their service is running.

## Objective

Prove that the IKE SA being established does not mean protected traffic flows, and identify the specific CHILD SA policy mismatch that prevents encapsulation of traffic to 10.77.9.12. Inspect the XFRM policy and state tables to understand what traffic the kernel will actually encapsulate. Use a packet capture to prove whether a connection attempt to 10.77.9.12 produces ESP-encapsulated output or exits the host in cleartext. Compare opsbox's local traffic selector with the backend's configured subnet to find the discrepancy. Fix only the selector and confirm the service becomes reachable over the IPsec tunnel.

## Success criteria

- State the `rightsubnet` value currently in the opsbox IPsec config and the subnet it must cover to reach 10.77.9.12, with the specific reason the current value fails
- Show with `ip xfrm policy` that the installed XFRM policy does not cover 10.77.9.12 before the fix
- Prove with a packet capture that traffic to 10.77.9.12 exits the host outside the tunnel before the fix, and inside ESP encapsulation after
- Confirm the service at 10.77.9.12 responds after correcting the selector and reloading the policy
