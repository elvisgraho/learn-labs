# CML Free Quick Guide

This is the shared-platform setup for this repository.

Use Cisco Modeling Labs Free for the Cisco devices and use Vagrant only for the endpoint VMs.

## What you need in `images/`

Required:

- `cml2_f_2.9.1-7_amd64-7.ova`
- `refplat-20250616-free.iso`

## Shared network model

The repository assumes one shared CML VM with generic external lab links:

- `lab-core-1`
- `lab-core-2`
- `lab-core-3`
- `lab-core-4`

Think of these as reusable attachment points between the shared CML instance and whichever project you are running.

## Proper VMware setup

1. In VMware Workstation, import `images/cml2_f_2.9.1-7_amd64-7.ova`.
2. Give the CML VM these adapters:
   - Adapter 1: bridged management
   - Adapter 2: `lab-core-1`
   - Adapter 3: `lab-core-2`
   - Adapter 4: `lab-core-3`
   - Adapter 5: `lab-core-4`
3. Attach `images/refplat-20250616-free.iso` to the VM as a CD/DVD.
4. Boot the CML appliance.
5. Complete the initial setup wizard:
   - create the `sysadmin` password
   - create the initial CML user
   - confirm the management IP
6. Open:
   - `https://<management-ip>` for the CML UI
   - `https://<management-ip>:9090` for the system administration cockpit
7. In CML, copy the refplat ISO contents to disk.

## Exact setup for `dtp-vlan-hopping-vmware`

1. Make sure the shared CML VM is already imported from `images/cml2_f_2.9.1-7_amd64-7.ova`.
2. Make sure the refplat ISO has been copied to disk inside CML.
3. Start the endpoint VMs:

```bash
cd /mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware
vagrant up --provider=vmware_desktop
```

4. In CML, create a new lab.
5. Add these nodes:
   - `SW1` as `IOL-L2`
   - `R1` as `IOL`
   - three external connectors in bridge mode
6. Bind the external connectors to the matching shared links:
   - attacker connector -> `lab-core-1`
   - VLAN 10 connector -> `lab-core-2`
   - VLAN 30 connector -> `lab-core-3`
7. Wire the topology like this:
   - `R1 Ethernet0/0` <-> `SW1 Ethernet0/0`
   - attacker connector <-> `SW1 Ethernet0/1`
   - VLAN 30 connector <-> `SW1 Ethernet0/2`
   - VLAN 10 connector <-> `SW1 Ethernet0/3`
8. Paste these configs:
   - [sw1.txt](/mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware/configs/sw1.txt)
   - [r1.txt](/mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware/configs/r1.txt)
9. Start the CML nodes.
10. Verify:
   - `workstation` can ping `10.120.10.254`
   - `fileshare` can ping `10.120.30.254`
   - routed traffic between VLAN 10 and VLAN 30 works
11. Run the DTP exercise from `attacker`.

## Rule for future labs

Keep this pattern:

- one shared CML Free instance
- CML runs Cisco nodes
- Vagrant runs endpoints
- `lab-core-*` links act as the shared attachment points
- each lab maps the links it needs to its own external connectors
