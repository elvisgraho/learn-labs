# Exercise 5: UDP Telemetry Probe Is Silently Dropped By Collector Policy

## Story

An internal telemetry helper called `telemetry-probe` is supposed to validate that a backend collector is reachable before a scheduled export job runs. Operators only see:

```text
fatal: telemetry collector unavailable
```

The collector team insists their service is online and still listening on the documented destination. They also mention that the probe path is policy-controlled because downstream ingestion only accepts datagrams from a narrowly expected client identity.

Your job is to determine whether the failure is caused by no traffic, wrong traffic, or silent policy rejection, and to prove it without resorting to blind UDP scanning.

## Assignment

- establish whether the client emits UDP traffic at all and whether it uses a connected UDP socket or one-off `sendto`
- prove the exact destination IP and destination port chosen by the process
- prove the exact local source port the client binds before transmission
- determine whether the collector is down, elsewhere, or silently dropping probes that do not match policy
- identify the stale runtime setting responsible for the wrong client identity
- verify recovery with a successful request-reply exchange

## Initial access

On `opsbox`:

```bash
/opt/trouble-lab/bin/telemetry-probe
sudo strace -f -s 256 -o /tmp/telemetry-probe.strace /opt/trouble-lab/bin/telemetry-probe
sudo tcpdump -ni any 'host 192.168.56.20 and (udp or icmp)'
cat /opt/trouble-lab/exercises/05-udp/deployment-note.txt
```

Useful follow-up:

```bash
grep -n 'openat\|bind\|connect\|sendto\|recvfrom' /tmp/telemetry-probe.strace
ip route get 192.168.56.20
ss -uanp
```

## Deliverable standard

- Which destination IP and UDP port does the client actually use?
- Which local source port does the process bind before it transmits?
- Do packets leave the host, and if so, do any replies or ICMP errors come back?
- Does the evidence support "collector down," "wrong destination," or "collector policy silently dropping the probe"?
- Which runtime setting is stale, and how did you discover its path?
- Why are `tcpdump` and `strace` together more useful here than the application log alone?

Use local evidence, not guessing:

- compare the discovered runtime configuration with `/opt/trouble-lab/exercises/05-udp/deployment-note.txt`
- confirm both destination and source port behavior with `tcpdump` and `strace`
- use one validation change, not a trial-and-error scan

## Scope

The probe's runtime configuration is intentionally not named here. If you need its path, derive it from process behavior, trace evidence, or adjacent local artifacts rather than from the exercise text.

The documented destination is not the interesting part of the exercise. The hard part is proving the client identity the collector actually sees and why UDP silence is misleading in this case.

After correcting it, rerun:

```bash
/opt/trouble-lab/bin/telemetry-probe
```

## Success criteria

- you can describe the full UDP path, including destination choice, local source-port binding, and absence of reply
- you can prove the failure was silent collector-side policy rejection rather than generic collector outage
- you can identify the wrong setting without trial-and-error scanning
- the probe reports that the collector is reachable
