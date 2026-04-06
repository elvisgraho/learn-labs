# Lab Template

Use this template when adding the next lab.

## Folder contents

Recommended structure:

```text
new-lab-name/
  README.md
  LAB-BACKGROUND.md
  POST-VAGRANT-SETUP.md
  Vagrantfile
  configs/
```

## What goes where

`README.md`

- what the lab is
- what gets created
- what you need
- the shortest setup path
- verification goals

`LAB-BACKGROUND.md`

- protocol or attack background
- why the weakness matters
- what success looks like
- what defense looks like

`POST-VAGRANT-SETUP.md`

- only the manual Cisco Modeling Labs steps
- node types
- connector mapping
- interface wiring
- config paste order
- assume the shared CML appliance is already deployed from the `OVA`

`Vagrantfile`

- endpoint VMs only
- no Cisco devices here
- map endpoints to the shared `lab-core-*` links they need

`configs/`

- switch configs
- router configs
- firewall configs
- any ready-to-paste device snippets

## Naming guidance

- prefer descriptive lab folder names
- keep root infrastructure generic
- reuse `lab-core-*` at the repository level
- keep attack-specific names inside the lab docs, not in shared infrastructure
