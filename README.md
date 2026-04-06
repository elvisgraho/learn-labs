# Learn Labs

This repository holds multiple networking labs.

It is structured like a book that will expand lab by lab:

- the repository root holds the shared platform
- each lab folder is one focused scenario
- new labs should reuse the same platform and repo conventions

Helpful root guides:

- [CML-QUICK-GUIDE.md](/mnt/c/Users/user/Desktop/learn-labs/CML-QUICK-GUIDE.md): recommended fresh-start platform guide
- [BOOK-ROADMAP.md](/mnt/c/Users/user/Desktop/learn-labs/BOOK-ROADMAP.md): planned chapter and lab direction
- [LAB-TEMPLATE.md](/mnt/c/Users/user/Desktop/learn-labs/LAB-TEMPLATE.md): pattern for adding the next lab

## Recommended model

Use:

- one shared Cisco Modeling Labs Free instance for the whole repository
- one folder per lab for endpoint VMs, configs, notes, and exercises

That means you import the CML `OVA` once in VMware Workstation, attach and import the `refplat` ISO once, and create separate topologies for each lab.

The shared CML VM should expose a small set of generic external lab links such as:

- `lab-core-1`
- `lab-core-2`
- `lab-core-3`
- `lab-core-4`

Those links stay stable at the repository root while each individual project decides how to use them.

## Platform split

Use CML Free for the parts that need real Cisco behavior:

- switches
- routers
- VLAN logic
- trunks
- Cisco-only features like DTP

Use each lab folder for normal endpoint VMs:

- Kali
- Ubuntu servers
- Windows clients
- utility boxes

## Workflow

1. Import the shared CML `OVA` in VMware Workstation.
2. Attach the `refplat` ISO and copy it to disk inside CML.
3. Start the endpoint VMs from the lab folder.
4. Build the Cisco topology inside CML.
5. Map CML external connectors to the shared `lab-core-*` networks the project uses.
6. Paste the provided configs.
7. Verify base connectivity.
8. Run the exercise.

## DTP lab

Start with:

- [dtp-vlan-hopping-vmware/README.md](/mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware/README.md)
- [dtp-vlan-hopping-vmware/POST-VAGRANT-SETUP.md](/mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware/POST-VAGRANT-SETUP.md)
- [dtp-vlan-hopping-vmware/LAB-BACKGROUND.md](/mnt/c/Users/user/Desktop/learn-labs/dtp-vlan-hopping-vmware/LAB-BACKGROUND.md)

## Expansion rule

Do not create a new shared platform for every chapter.

Keep:

- one shared CML Free instance
- one shared `images/` directory
- one shared set of `lab-core-*` links

Add:

- one new lab folder at a time
- only the endpoint and config assets that chapter actually needs
