# Exercise 04: unowned outbound traffic on busybox

A SIEM alert shows periodic outbound HTTP POST traffic from `busybox` to an internal backend host. No team has claimed ownership. The host is shared by multiple operations teams, and there is a history of scripts being left running after maintenance.

## Objective

Identify the exact mechanism driving the traffic — timer, cron, service, or something else — and trace the full execution chain from the persistence primitive to the running code to the network activity. Inspect what data is collected and transmitted before deciding whether this is sanctioned collection, leftover maintenance automation, or a persistence implant. Your triage recommendation must be based on what the execution chain actually does, not on the name of the unit or the age of the script.

## Success criteria

- Name the persistence primitive (exact unit name and type), the binary or script it executes, and the full path on disk
- State what host data the running code collects and to which IP, port, and HTTP path it transmits
- Give a triage verdict — legitimate automation, dual-use collection, or suspicious persistence — and justify it from the payload content, not just the mechanism
- Identify which user context the code runs under and whether that matches the claimed operational purpose
