# Exercise 17: outbound POST fires during interface events but not between them

A threat hunt on `busybox` found periodic outbound HTTP to the backend host. Unlike other findings on this host, the traffic does not correlate to any timer or running service. It appears immediately after network interface state changes and is otherwise absent. Systemd service listings look clean.

## Objective

Identify the mechanism triggering the traffic without being handed the dispatcher directory as a starting point — discover it from the network timing correlation. Determine which interface event is the trigger, which script or hook executes as a result, and what helper it ultimately runs. Map the full execution chain: event → dispatcher → transient unit → binary → network. Inspect what the binary transmits. Explain why this persistence mechanism survives reboots, resists timer-based detection, and is harder to notice than a cron job or systemd service, and state what you would look for in a real IR to find it quickly.

## Success criteria

- Name the dispatcher script responsible, its exact path, and the interface and event state that triggers it
- Describe the full execution chain from the NM event to the outbound HTTP call with each intermediate step
- State the data transmitted and the destination URL
- Explain why `systemctl list-timers` and `systemctl list-units` both return clean results, and name the specific command that would have surfaced this during triage
