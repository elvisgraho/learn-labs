# Exercise 17: NetworkManager Dispatcher Persistence During Link Events

## Story

`busybox` has intermittent outbound HTTPS traffic that seems to appear immediately after interface churn, VPN reconnects, or maintenance toggles. No one sees a long-lived process, and the host looks quiet between events. That pattern raises concern that execution may be hiding behind a network event hook instead of a timer or always-on service.

Your job is to determine whether a dispatcher script is being abused for persistence, prove the trigger chain, and assess how dangerous the behavior is on a multi-purpose operations host.

## Assignment

- identify whether NetworkManager dispatcher scripts are in play
- prove which link event triggers the suspicious execution
- determine what helper or payload is launched and under which user context
- inspect what is transmitted after the event fires
- recommend the smallest safe containment step that breaks the persistence without destabilizing networking

## Initial access

On `busybox`:

```bash
sudo ls -la /etc/NetworkManager/dispatcher.d
sudo journalctl -u NetworkManager -n 40
nmcli device status
```

To trigger and observe the behavior:

```bash
sudo tcpdump -ni any host 192.168.56.20 and tcp port 8443
sudo strace -f -s 256 -o /tmp/nm-dispatcher.strace -p "$(pgrep -x NetworkManager)"
sudo nmcli connection down lab-net
sudo nmcli connection up lab-net
```

## Useful follow-up

```bash
grep -n 'dispatcher\\|execve\\|connect' /tmp/nm-dispatcher.strace
sudo sed -n '1,220p' /etc/NetworkManager/dispatcher.d/91-route-cache
sudo sed -n '1,220p' /usr/local/libexec/route-cache-sync
sudo systemctl status NetworkManager-dispatcher.service
sudo journalctl -u NetworkManager-dispatcher.service -n 40
cat /opt/trouble-lab/exercises/17-dispatcher/change-ticket.txt
```

## Deliverable standard

- Which dispatcher script is executed, and for which connection state or interface event?
- What exact helper command is launched from the dispatcher path?
- What evidence ties the network traffic to the link-event trigger rather than to a timer or interactive operator action?
- Does the helper look like legitimate route-state collection, opportunistic credential harvesting, or a suspicious dual-use shim?
- Why is a dispatcher hook attractive as persistence on a real Linux host?
- What is the least disruptive containment: remove one script, disable dispatcher integration, or take broader NetworkManager action?

## Scope

Relevant artifacts:

```text
/etc/NetworkManager/dispatcher.d/91-route-cache
/usr/local/libexec/route-cache-sync
/opt/trouble-lab/exercises/17-dispatcher/change-ticket.txt
```

## Success criteria

- you can prove the persistence trigger is a NetworkManager dispatcher event
- you can show the execution chain from network event to helper to outbound traffic
- you can articulate why this is harder to spot than a normal timer or service
