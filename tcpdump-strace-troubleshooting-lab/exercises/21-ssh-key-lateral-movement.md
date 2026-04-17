# Exercise 21: lateral movement via SSH key extracted from a persistent tunnel service

On `busybox`, a systemd service maintains a long-running SSH tunnel to the backend host. You have a shell as `vagrant`. The identity file the service uses to authenticate is not directly readable by your current user.

## Objective

Establish a direct, independent SSH session to the backend host by recovering the private key used by the tunnel service — without modifying the service, without reading any config files from disk as root first, and without using the tunnel itself. The key path must be derived from process metadata that is accessible to an unprivileged user. Once you have the path, acquire the key content through whatever means your privilege level permits, and prove that the key authenticates you to the backend host as a fully interactive session. Explain the operational implication: why keys held by persistent tunnel services represent a reliable lateral movement target, and what rotation or access control policy would eliminate this exposure.

## Success criteria

- State the full path to the private key file derived from unprivileged process inspection, with the exact source (cmdline, maps, etc.) used to find it
- Confirm the key file's owner, mode, and which privilege level is required to read it
- Establish an interactive SSH session to the backend host using the recovered key and confirm the authenticated username
- Identify which `authorized_keys` file on the backend grants access to this key and explain how it got there
