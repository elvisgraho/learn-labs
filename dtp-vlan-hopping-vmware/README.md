# DTP VLAN Hopping Lab

This project gives you a clean lab for learning DTP abuse:

- Vagrant builds the endpoint machines
- CML Free runs the Cisco switch and router
- the included Cisco configs make the vulnerable topology repeatable

## Quick path

1. Start the endpoint VMs with this folder's [Vagrantfile](/mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware/Vagrantfile).
2. In CML Free, build `SW1`, `R1`, and three external connectors.
3. Map those connectors to `lab-core-1` through `lab-core-3`.
4. Paste the configs from `configs/`.
5. Verify normal traffic first.
6. Run the DTP abuse exercise from `attacker`.

## What gets created

- `attacker`: Kali Linux, connected to `SW1 Ethernet0/1`, no lab IP by default
- `workstation`: Ubuntu host on VLAN `10`, IP `10.120.10.4/24`
- `fileshare`: Ubuntu host on VLAN `30`, IP `10.120.30.2/24`, Samba installed

## What you need

- VMware Workstation
- Vagrant
- `vagrant-vmware-desktop`
- Cisco Modeling Labs Free

## Files in this folder

- [Vagrantfile](/mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware/Vagrantfile): endpoint VMs
- [LAB-BACKGROUND.md](/mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware/LAB-BACKGROUND.md): educational background and purpose of the lab
- [POST-VAGRANT-SETUP.md](/mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware/POST-VAGRANT-SETUP.md): exact steps after `vagrant up`
- [configs/sw1.txt](/mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware/configs/sw1.txt): switch config
- [configs/r1.txt](/mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware/configs/r1.txt): router config

## Lab networks

This lab consumes three shared repository links:

- `lab-core-1`: attacker to `SW1 Ethernet0/1`
- `lab-core-2`: workstation to `SW1 Ethernet0/3`
- `lab-core-3`: fileshare to `SW1 Ethernet0/2`

Each VM also keeps its default NAT adapter for provisioning.

## Addressing

- `R1 Ethernet0/0.10`: `10.120.10.254/24`
- `R1 Ethernet0/0.30`: `10.120.30.254/24`
- `workstation`: `10.120.10.4/24`
- `fileshare`: `10.120.30.2/24`
- `attacker`: no IP until after trunk abuse and VLAN subinterfaces

## Setup

1. Start the endpoint VMs:

```bash
cd /mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware
vagrant up --provider=vmware_desktop
```

2. In CML Free, create:

- one `IOL-L2` switch as `SW1`
- one `IOL` router as `R1`
- three external connectors in bridge mode

3. Wire them like this:

- `R1 Ethernet0/0` <-> `SW1 Ethernet0/0`
- attacker segment <-> `SW1 Ethernet0/1`
- VLAN 30 segment <-> `SW1 Ethernet0/2`
- VLAN 10 segment <-> `SW1 Ethernet0/3`

4. Paste the included configs into the Cisco devices:

- [configs/sw1.txt](/mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware/configs/sw1.txt)
- [configs/r1.txt](/mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware/configs/r1.txt)

5. Verify normal traffic first:

- `workstation` should reach `10.120.10.254`
- `fileshare` should reach `10.120.30.254`
- inter-VLAN traffic should work through `R1`

6. Perform the DTP exercise from `attacker`:

- negotiate trunking on the vulnerable port
- create VLAN subinterfaces on the attacker
- test access to hosts in VLAN `10` and VLAN `30`

## Success criteria

The lab is working correctly when:

- `SW1` keeps the attacker-facing port in a DTP-negotiating state before the attack
- `workstation` and `fileshare` both have normal reachability to their gateway
- `R1` routes between VLAN `10` and VLAN `30`
- the attacker can only reach the other VLANs after trunk abuse and VLAN subinterface setup

## Why this lab is a good first chapter

It establishes the pattern that future labs can reuse:

- shared CML platform at the repository root
- shared `lab-core-*` attachment links
- lab-local endpoint VMs
- lab-local ready-to-paste Cisco configs

## Learning goal

The point of the lab is to show that a switch port left in `dynamic auto` can become a trunk when the attacker sends DTP frames, which then exposes multiple VLANs on one physical connection.

## Note

This project does not emulate Cisco DTP inside Vagrant. The Cisco behavior comes from the CML devices.

For this repository, the recommended device path is:

- `IOL-L2` as the switch
- `IOL` as the router
