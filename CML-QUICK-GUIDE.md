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

Each `lab-core-*` name maps to a VMware host-only network (VMnet). Vagrant creates these VMnets automatically the first time you run `vagrant up` in any lab that uses them. The CML VM adapters must be bound to those same VMnets so traffic flows between Vagrant VMs and the CML topology.

## Proper VMware setup

### Step 1 — Run `vagrant up` first to create the VMnets

Before you import the CML OVA, bring up at least one lab so Vagrant creates the `lab-core-*` host-only networks in VMware Workstation:

```bash
cd /mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping
vagrant up --provider=vmware_desktop
```

Open VMware Workstation → Edit → Virtual Network Editor. You should now see host-only entries named `lab-core-1`, `lab-core-2`, and `lab-core-3`. Note their VMnet numbers (e.g., VMnet2, VMnet3, VMnet4).

### Step 2 — Import and configure the CML VM

1. Import `images/cml2_f_2.9.1-7_amd64-7.ova` into VMware Workstation.
2. Open the VM settings and configure the network adapters:
   - Adapter 1: Bridged (management — pick the physical NIC with internet access)
   - Adapter 2: Host-only — the VMnet that corresponds to `lab-core-1`
   - Adapter 3: Host-only — the VMnet that corresponds to `lab-core-2`
   - Adapter 4: Host-only — the VMnet that corresponds to `lab-core-3`
   - Adapter 5: Host-only — the VMnet that corresponds to `lab-core-4`
3. Attach `images/refplat-20250616-free.iso` to the VM as a CD/DVD.

### Step 3 — Boot and complete the setup wizard

1. Power on the CML VM.
2. The first boot runs the setup wizard in the console:
   - Set the `sysadmin` password.
   - Set the `developer` password (used for SSH and API).
   - Confirm or change the management IP (DHCP by default on Adapter 1).
3. Once the wizard finishes, the login prompt appears. Note the management IP shown.

### Step 4 — Open the CML interfaces

- CML Web UI: `https://<management-ip>`
- Cockpit admin panel: `https://<management-ip>:9090`

Default login for the Web UI: username `admin`, password set during wizard (or `admin` if skipped).

### Step 5 — Install the refplat node definitions

The refplat ISO contains the IOL, IOL-L2, and other node images required by the labs.

1. Log in to the CML Web UI at `https://<management-ip>`.
2. In the top navigation, click **Tools**.
3. Click **Node and Image Definitions**.
4. In the upper-right corner, click the **Import** button (cloud/upload icon).
5. Select **Import from CD-ROM** (the attached `refplat-20250616-free.iso`).
6. Wait for the import to complete. IOL and IOL-L2 should now appear in the node list.

If the CD-ROM option is not visible, the ISO may not have been attached before boot. Power off the VM, attach the ISO in VMware settings, then power on again.

## Exact setup for `dtp-vlan-hopping`

1. Make sure the shared CML VM is already imported and the refplat node definitions are installed.
2. Start the endpoint VMs:

```bash
cd /mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping
vagrant up --provider=vmware_desktop
```

3. In CML, create a new lab.
4. Add these nodes:
   - `SW1` as `IOL-L2`
   - `R1` as `IOL`
   - three external connectors in bridge mode
5. Bind the external connectors to the matching shared links:
   - attacker connector -> `lab-core-1`
   - VLAN 10 connector -> `lab-core-2`
   - VLAN 30 connector -> `lab-core-3`
6. Wire the topology like this:
   - `R1 Ethernet0/0` <-> `SW1 Ethernet0/0`
   - attacker connector <-> `SW1 Ethernet0/1`
   - VLAN 30 connector <-> `SW1 Ethernet0/2`
   - VLAN 10 connector <-> `SW1 Ethernet0/3`
7. Paste these configs:
   - [sw1.txt](dtp-vlan-hopping/configs/sw1.txt)
   - [r1.txt](dtp-vlan-hopping/configs/r1.txt)
8. Start the CML nodes.
9. Verify:
   - `workstation` can ping `10.120.10.254`
   - `fileshare` can ping `10.120.30.254`
   - routed traffic between VLAN 10 and VLAN 30 works
10. Run the DTP exercise from `attacker` — see [dtp-vlan-hopping/POST-VAGRANT-SETUP.md](dtp-vlan-hopping/POST-VAGRANT-SETUP.md).

## Rule for future labs

Keep this pattern:

- one shared CML Free instance
- CML runs Cisco nodes
- Vagrant runs endpoints
- `lab-core-*` links act as the shared attachment points
- run `vagrant up` in a lab before configuring the CML VM adapters so the VMnets exist first
- each lab maps the links it needs to its own external connectors
