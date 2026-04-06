# Exercise 18: OpenVPN Control Channel Is Up But The Protected Route Is Missing

## Story

On `opsbox`, an OpenVPN client profile called `partner-admin` is used to reach a restricted maintenance subnet during assessments and incident response. Operators report that the tunnel authenticates cleanly and `tun0` appears, but the target host inside the enclave is still unreachable.

Your job is to prove whether the failure is transport, authentication, or routing, and restore only the missing path instead of rebuilding the tunnel from scratch.

## Assignment

- confirm that the OpenVPN control channel establishes successfully
- distinguish "VPN interface exists" from "protected subnet is actually routed through it"
- prove where traffic to the target enclave host is sent before the fix
- identify the missing or stale route statement in the client profile
- verify that traffic to the protected host moves over `tun0` after a targeted correction

## Initial access

On `opsbox`:

```bash
sudo systemctl status openvpn-client@partner-admin
ip addr show tun0
ip route get 10.88.14.25
curl -sv http://10.88.14.25:9443/health
```

To observe the transport and data plane:

```bash
sudo tcpdump -ni any 'udp port 1194 or host 10.88.14.25'
sudo journalctl -u openvpn-client@partner-admin -n 40
```

## Useful follow-up

```bash
sudo sed -n '1,220p' /etc/openvpn/client/partner-admin.conf
cat /opt/trouble-lab/exercises/18-openvpn/partner-note.txt
ip route
sudo grep -n 'Initialization Sequence Completed\\|route' /var/log/syslog
```

## Deliverable standard

- What evidence shows the TLS control channel and OpenVPN session setup succeed?
- Which interface and route are present locally after the client starts?
- Before the fix, does traffic to `10.88.14.25` enter `tun0`, leak toward the default gateway, or fail another way?
- Which single missing or stale route line in the client profile causes the breakage?
- Why is packet capture useful here even though the VPN daemon logs "connected"?
- What is the minimal correction that restores the intended enclave path?

## Scope

Relevant artifacts:

```text
/etc/openvpn/client/partner-admin.conf
/opt/trouble-lab/exercises/18-openvpn/partner-note.txt
```

After correcting the route, restart and verify:

```bash
sudo systemctl restart openvpn-client@partner-admin
ip route get 10.88.14.25
curl http://10.88.14.25:9443/health
```

## Success criteria

- you can explain why a healthy OpenVPN control plane was not enough
- you can prove the protected subnet was not routed through `tun0`
- the enclave service becomes reachable after a surgical route fix
