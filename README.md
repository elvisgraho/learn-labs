# Learn Labs

This repository is a collection of offensive security and troubleshooting labs.

Not every lab uses the same platform:

- some labs are self-contained and run entirely from the lab folder with Vagrant and local VM provisioning
- some labs need Cisco Modeling Labs Free because the scenario depends on real Cisco router or switch behavior

The root of the repository is the index for the whole collection, not a promise that every project shares one mandatory platform.

## Lab Types

Use this rule of thumb:

- if the lab depends on Cisco-specific control plane or forwarding behavior, use CML
- if the lab is Linux-, Windows-, or service-focused and does not need Cisco emulation, CML is not required

## Current Labs

### Self-Contained Labs

- [koth-linux-lab/README.md](koth-linux-lab/README.md)
  King of the Hill Linux terminal tactics lab. Six autonomous bots fight you for `/root/king.txt`.
  Covers session enumeration, privesc (sudo/SUID/cron), persistence, `chattr`, `inotifywait`, tmux hijacking, and `/proc` deep-dives.
  Live scoring dashboard. Tunable difficulty via `Vagrantfile`. Does not require CML.

- [juice-shop/Vagrantfile](juice-shop/Vagrantfile)
  OWASP Juice Shop running in Docker inside a single VM.
  Target for local scanner testing (ZAP, Nuclei, Burp, custom tools).
  Reachable at `http://localhost:3000` from the host and `http://192.168.56.200:3000` from other lab VMs.
  Does not require CML.

- [openshift-k8s-attack-lab/README.md](openshift-k8s-attack-lab/README.md)
  Three-node Kubernetes cluster on Rocky Linux 9 with OpenShift-compatible configuration.
  Intentionally misconfigured: privileged pods, RBAC escalation, exposed etcd, BuildConfig RCE, hostPath escapes.
  Optional upgrade path to full OKD 4.x documented in POST-VAGRANT-SETUP.md.
  Does not require CML.

- [tcpdump-strace-troubleshooting-lab/README.md](tcpdump-strace-troubleshooting-lab/README.md)
  Linux troubleshooting and post-exploitation style exercises using `tcpdump`, `strace`, persistence triage, tunnels, and VPN failure analysis.
  Runs from the lab folder with Vagrant and provisioned hosts.
  Does not require CML.

### CML-Backed Labs

- [dtp-vlan-hopping/README.md](dtp-vlan-hopping/README.md)
  DTP abuse and VLAN hopping with Cisco switch and router behavior.
  Requires CML Free plus the endpoint VMs in the lab folder.

- [gre-tunnel-exploit-lab/README.md](gre-tunnel-exploit-lab/README.md)
  GRE tunnel trust abuse and spoofed tunnel traffic against a more complex routed topology.
  This is the lab in the repo that currently needs the more involved CML-style setup with Cisco router emulation.

## Shared Guides

- [CML-QUICK-GUIDE.md](CML-QUICK-GUIDE.md)
  Shared setup guide for the labs that actually need Cisco Modeling Labs Free.

- [LAB-TEMPLATE.md](LAB-TEMPLATE.md)
  Template for adding another lab in a way that stays consistent with this repository.

- [BOOK-ROADMAP.md](BOOK-ROADMAP.md)
  Planned direction for future chapters and lab coverage.

## How To Choose A Lab

If you want a fast start:

- use [tcpdump-strace-troubleshooting-lab/README.md](tcpdump-strace-troubleshooting-lab/README.md) if you want a self-contained lab with no CML dependency
- use [dtp-vlan-hopping/README.md](dtp-vlan-hopping/README.md) if you specifically want Cisco switching behavior
- use [gre-tunnel-exploit-lab/README.md](gre-tunnel-exploit-lab/README.md) if you want the more complex router-emulation setup

## Vagrant Boxes

To minimise download size, labs are consolidated onto two base boxes:

| Box | Used by |
|-----|---------|
| `bento/ubuntu-22.04` | cilium-up-and-running, gre-tunnel-exploit-lab, koth-linux-lab, tcpdump-strace-troubleshooting-lab, dtp-vlan-hopping (all VMs), juice-shop |
| `generic/rocky9` | openshift-k8s-attack-lab (CRC requires libvirt/dnf — cannot use Ubuntu) |

Run `vagrant box list` to see what is already cached locally. Once `bento/ubuntu-22.04` is downloaded for one lab it is reused by all others automatically.

## Repository Pattern

Each lab folder should carry its own operational README that answers:

- what the lab teaches
- what gets created
- whether CML is required
- the shortest working setup path
- what success looks like

The root README should only describe the collection and the platform split across labs.
