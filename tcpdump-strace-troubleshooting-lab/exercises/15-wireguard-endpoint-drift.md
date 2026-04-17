# Exercise 15: WireGuard interface is up, VPN service is not reachable

On `opsbox`, the `wg0` interface is up, the tunnel address is assigned, and routes exist. The backend VPN admin service is unreachable over the VPN address. No error is reported by the WireGuard service itself.

## Objective

Determine why the VPN is locally configured but non-functional. There are multiple reasons a WireGuard interface can appear healthy while delivering no traffic — route misconfiguration, wrong endpoint address, and wrong peer public key all produce the same symptom. Work through each independently. Use `wg show` output and a packet capture on UDP/51820 to determine whether handshake attempts are leaving the host and whether the peer ever acknowledges them. A reference peer configuration exists on the host; use it to identify the specific field that has drifted. Fix only that field.

## Success criteria

- State the peer public key currently in `wg0.conf` and the key that should be there, and explain why the wrong key prevents handshake completion
- Show with a packet capture that WireGuard initiation packets leave the host and that no handshake response arrives before the fix
- Confirm `wg show` shows a completed handshake and a recent last-handshake timestamp after the fix
- Confirm the backend VPN service is reachable at its VPN address after the fix
