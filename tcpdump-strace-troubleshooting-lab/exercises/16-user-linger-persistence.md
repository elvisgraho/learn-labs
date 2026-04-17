# Exercise 16: outbound TLS with no active login session

`busybox` is generating periodic outbound TLS connections to the backend host. The connections appear on the wire every few minutes and are present overnight when no interactive sessions are open. No system-wide service accounts for the traffic. Running `loginctl list-sessions` shows no active sessions.

## Objective

Identify who owns the traffic without starting with a suspect account. There are multiple users on this host; determine which one is responsible from the network behavior outward — from IP traffic to process to unit to user. Prove that the service keeps running with zero active login sessions for that user, and explain the specific Linux mechanism that makes this possible. Inspect what the binary transmits: what host data does it collect, and to which endpoint. Give a containment recommendation that accounts for the fact that the host is shared and the account may have legitimate uses.

## Success criteria

- Identify the account, user-level unit, and binary responsible for the traffic, derived from runtime evidence not from guessing usernames
- State the linger setting for the identified user and explain the kernel/systemd mechanism that keeps their session manager alive without a login
- Name every file the binary reads before the outbound connection and state what each contains
- Give a containment recommendation with a specific command and explain why it stops the persistence while preserving the account's other access
