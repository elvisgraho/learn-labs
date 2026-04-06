# Book Roadmap

This repository is meant to grow chapter by chapter.

The model is simple:

- one shared Cisco Modeling Labs Free platform at the repository root
- one lab folder per chapter or focused scenario
- each lab folder contains only the assets that chapter needs

## Current foundation

- `dtp-vlan-hopping-vmware/`: first Cisco Layer 2 attack lab

## Planned directions

These are roadmap topics only. They are not implemented labs yet.

### Layer 2 attack track

- DTP abuse and VLAN segmentation bypass
- VTP abuse and VLAN database manipulation
- double-tagging VLAN hopping
- STP root hijacking
- CAM table flooding
- DHCP starvation
- DHCP spoofing
- ARP harvesting
- ARP cache poisoning

### Cisco attack track

- CDP reconnaissance and abuse
- EIGRP abuse
- HSRP and GLBP abuse
- SNMP enumeration and config theft
- Smart Install abuse

### Defensive track

- disabling DTP and hardening trunks
- DHCP Snooping
- DAI and IPSG
- STP hardening
- first-hop redundancy hardening
- routing protocol authentication

### MikroTik track

- RouterOS discovery and abuse
- VRRP abuse
- RouterOS traffic hijacking
- pivoting with provider and overlay protocols
- MikroTik hardening labs

## Lab design rule

Every new lab should follow the same structure:

- a short `README.md` for setup and run steps
- a `LAB-BACKGROUND.md` for the theory
- a `POST-VAGRANT-SETUP.md` when manual CML steps are required
- a lab-local `Vagrantfile` for endpoints only
- `configs/` for ready-to-paste device configs when needed

## Shared platform rule

The repository root should stay stable:

- shared CML Free VM helper
- shared `images/` directory
- shared generic `lab-core-*` links

That keeps future chapters small, focused, and easy to extend.
