# Exercise 4: Busybox Persistence And Beacon Triage

## Story

`busybox` is an overloaded utility host that several teams use for quick scripts. Someone noticed repeated outbound traffic to the backend collector that nobody claims to own, but the host also has a history of messy "temporary" maintenance jobs.

Your job is to investigate it like an operator who may need to recommend containment during business hours.

## Assignment

- identify the persistence mechanism and the exact execution chain
- determine whether the activity is scheduled, manually triggered, or both
- inspect what host data is collected and transmitted
- decide whether the behavior is legitimate operations work, dual-use collection, or suspicious persistence
- produce a risk assessment and an initial containment recommendation

## Initial access

On `busybox`:

```bash
systemctl list-timers --all
systemctl status syscache-refresh.timer
journalctl -u syscache-refresh.service
```

To observe the traffic:

```bash
sudo tcpdump -ni any host 192.168.56.20 and port 8081
sudo systemctl start syscache-refresh.service
```

## Useful places to look

```bash
systemctl cat syscache-refresh.service
ls -la /usr/local/bin
sed -n '1,220p' /usr/local/bin/.cache-sync
cat /opt/trouble-lab/busybox/notes/ops-ticket.txt
```

## Deliverable standard

- What is the persistence primitive: timer, service, cron, or something else?
- What binary or script actually runs, under which user, and on what cadence?
- What host data is collected before transmission?
- Where does the traffic go, and how much of the behavior can you prove from local artifacts versus packet capture?
- If you were on call, would you disable it immediately, isolate the host, or escalate for owner validation first?

## Success criteria

- you can name the persistence method and execution path
- you can show the exact script path and summarize the data it collects
- you can explain the network behavior and give a defensible triage recommendation
