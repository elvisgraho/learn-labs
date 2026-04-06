# Exercise 15: WireGuard Peer Endpoint Drift

## Story

On `opsbox`, a WireGuard tunnel called `wg0` is supposed to provide access to a backend-only maintenance API over a small point-to-point VPN. After a maintenance change, the tunnel interface still comes up locally, but the protected service is no longer reachable.

Your job is to determine whether the failure is interface setup, peer identity, routing, or endpoint reachability, and restore the VPN path without changing the service behind it.

## Assignment

- inspect the local WireGuard interface, peer configuration, and route state
- determine whether any handshake traffic leaves the host and whether the peer ever responds
- distinguish "interface exists" from "peer control plane is working"
- identify the stale peer endpoint and correct it
- verify that the protected backend service becomes reachable over the VPN

## Initial access

On `opsbox`:

```bash
sudo systemctl status wg-quick@wg0
sudo wg show
ip addr show wg0
curl -sv http://10.200.0.1:9444/health
sudo tcpdump -ni any udp port 51820
```

Useful follow-up:

```bash
ip route get 10.200.0.1
sudo cat /etc/wireguard/wg0.conf
cat /opt/trouble-lab/exercises/15-vpn/peer-note.txt
```

## Deliverable standard

- Which peer public key and endpoint does the local config use?
- Does the host have a route for the VPN destination through `wg0`?
- Do WireGuard handshake packets leave the host, and does any peer reply?
- Why is `wg0` being present locally not enough to prove the VPN works?
- What single stale setting is preventing the peer from completing handshakes?

## Scope

Relevant files and artifacts:

```text
/etc/wireguard/wg0.conf
/opt/trouble-lab/exercises/15-vpn/peer-note.txt
```

After correcting the peer endpoint, restart the tunnel and verify:

```bash
sudo systemctl restart wg-quick@wg0
sudo wg show
curl http://10.200.0.1:9444/health
```

## Success criteria

- you can explain WireGuard endpoint, route, and handshake behavior from evidence
- you can prove the failure was peer-endpoint drift rather than generic VPN breakage
- the backend maintenance API becomes reachable over `wg0`
