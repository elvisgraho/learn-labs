# Exercise 19: IKEv2 Tunnel Comes Up But The `CHILD_SA` Selectors Are Wrong

## Story

`opsbox` has a `strongSwan` profile used to reach an internal assessment segment over IKEv2. The responder who built it insists the VPN is "up" because the IKE security association establishes and rekeys normally, but the actual target subnet inside the tunnel remains unreachable.

Your job is to separate IKE control-plane success from usable protected traffic, identify the selector mismatch, and correct the local policy with the smallest safe change.

## Assignment

- confirm whether the IKE SA is established even while protected traffic fails
- inspect the negotiated or configured traffic selectors for the `CHILD_SA`
- prove whether packets to the protected subnet ever enter IPsec encapsulation
- identify the stale local or remote subnet definition responsible for the mismatch
- verify that the intended protected host becomes reachable after correcting the selectors

## Initial access

On `opsbox`:

```bash
sudo systemctl status strongswan-starter
sudo ipsec statusall
ip route get 10.77.9.12
curl -sv http://10.77.9.12:8080/status
```

To observe negotiation and traffic:

```bash
sudo tcpdump -ni any 'udp port 500 or udp port 4500 or esp'
sudo journalctl -u strongswan-starter -n 60
```

## Useful follow-up

```bash
sudo sed -n '1,260p' /etc/ipsec.conf
sudo sed -n '1,220p' /etc/ipsec.secrets
sudo ip xfrm policy
sudo ip xfrm state
cat /opt/trouble-lab/exercises/19-ipsec/peer-mail.txt
```

## Deliverable standard

- What evidence shows the IKE SA exists even though the application path is broken?
- Which traffic selectors or subnet definitions are configured for the tunnel?
- Do you observe IKE packets only, or does protected traffic to `10.77.9.12` ever result in ESP or UDP/4500 data-plane encapsulation?
- Which local configuration value is stale, and what should it be changed to?
- Why does "VPN connected" materially overstate the situation in this case?
- What is the smallest fix that restores the assessment segment without changing credentials or crypto suites?

## Scope

Relevant artifacts:

```text
/etc/ipsec.conf
/etc/ipsec.secrets
/opt/trouble-lab/exercises/19-ipsec/peer-mail.txt
```

After correcting the selectors, reload and verify:

```bash
sudo ipsec reload
sudo ipsec restart
sudo ipsec statusall
curl http://10.77.9.12:8080/status
```

## Success criteria

- you can distinguish an established IKE SA from a usable protected path
- you can prove the `CHILD_SA` selector mismatch from local evidence and packet behavior
- the protected host becomes reachable after a precise selector fix
