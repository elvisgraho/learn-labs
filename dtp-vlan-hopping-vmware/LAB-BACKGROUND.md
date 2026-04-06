# Lab Background

This document explains what the lab is for and why all of its parts exist.

## What this lab teaches

This lab demonstrates a classic Layer 2 network weakness:

- a switch port is left in a mode that can negotiate trunking
- an attacker connects to that port
- the attacker convinces the switch to form a trunk
- the attacker gains access to traffic from multiple VLANs

The goal is not just to run commands. The goal is to understand why a default switch behavior can become a security problem.

## What DTP is

DTP means Dynamic Trunking Protocol.

It is a Cisco protocol used between network devices to decide whether a link should become a trunk automatically. A trunk is a link that can carry traffic for multiple VLANs at the same time, usually with `802.1Q` tags.

In older and legacy Cisco-style deployments, this was convenient because administrators could connect switches and let them negotiate trunk links automatically instead of forcing the trunk configuration by hand on both sides.

## Why trunking exists

Switch ports usually work in one of two broad ways:

- access port: carries traffic for one VLAN only
- trunk port: carries traffic for many VLANs

Trunks are useful between:

- switch to switch
- switch to router
- switch to firewall
- switch to virtualization host

Without trunks, every VLAN would need a separate physical interface. Trunks make multi-VLAN networks practical.

## Why DTP can be dangerous

DTP itself was built for convenience, not security.

If a port is left in a dynamic mode such as `dynamic auto`, the switch may be willing to become a trunk if the neighbor asks for it correctly. That is fine when the neighbor is another trusted switch. It is not fine when the neighbor is an attacker laptop.

That is the core issue shown in this lab.

## What the attacker is abusing

In this lab, the attacker connects to a switch port that should not become a trunk, but is left in a dynamic negotiation state.

The attacker sends crafted DTP frames. If the switch accepts them, the access-facing port changes behavior and starts carrying multiple VLANs.

Once that happens, the attacker can create VLAN-tagged subinterfaces and talk to networks that were supposed to be separated.

That is why this is often described as VLAN hopping through DTP abuse.

## What CML is

CML means Cisco Modeling Labs.

It lets you build virtual network topologies with routers, switches, firewalls, and hosts.

In this project, CML Free is used because the vulnerable behavior we care about is Cisco switching behavior. A normal Linux bridge or a basic VM switch does not behave like a Cisco switch running DTP.

## What the Cisco nodes are

The Cisco nodes are the Cisco network operating system instances running inside CML.

For this lab:

- the L2 node acts as `SW1`
- the L3 node acts as `R1`

They simulate Cisco device behavior closely enough for the DTP and trunking logic to matter.

Without those nodes, you would have VMs but not the Cisco-specific protocol behavior that the lab depends on.

## Why Vagrant is also used

Vagrant is not replacing CML here.

Vagrant is only used to create the endpoint machines quickly and consistently:

- attacker VM
- workstation VM
- fileshare VM

That makes the lab repeatable. Instead of manually building three separate endpoint VMs, the project creates them from code.

So the split is:

- Vagrant: endpoint systems
- CML: network devices and Cisco behavior

## What each machine does

- `attacker`: tries to negotiate trunking and then access multiple VLANs
- `workstation`: a normal host in VLAN 10
- `fileshare`: a normal host in VLAN 30
- `SW1`: the vulnerable switch
- `R1`: router-on-a-stick gateway between VLAN 10 and VLAN 30

This gives you both a victim network and a realistic attack path.

## Why the router is needed

The router is there to simulate a normal enterprise design.

VLAN 10 and VLAN 30 are separate Layer 2 domains. `R1` provides inter-VLAN routing using subinterfaces on a trunk link. That is a common design pattern called router-on-a-stick.

This matters because it shows two things at once:

- VLANs are meant to isolate traffic at Layer 2
- a misconfigured switch port can break that isolation

## What this looks like in the real world

Historically, many networks used dynamic trunk negotiation because it reduced manual configuration effort, especially in all-Cisco environments.

In real environments, problems appeared when:

- user-facing ports were left in default dynamic modes
- access closets were not physically controlled
- security hardening was weak
- administrators assumed a port would stay an access port without forcing it

An attacker with physical access or access through an exposed wall port could potentially negotiate a trunk and reach more than one VLAN.

## Why this matters today

This attack is older, but it still matters for learning because it teaches several important ideas:

- convenience defaults can create security risk
- Layer 2 security is easy to overlook
- segmentation is only as strong as the edge-port configuration
- legacy protocols remain in production longer than people expect

Even if you do not see DTP often in modern greenfield networks, the thinking behind the attack is still relevant.

## What replaces DTP in better practice

Modern best practice is usually:

- disable dynamic trunk negotiation on user-facing ports
- force access ports explicitly with `switchport mode access`
- force trunk ports explicitly with `switchport mode trunk`
- disable DTP with `switchport nonegotiate` where appropriate
- use port security and NAC where needed
- shut down unused ports
- place unused ports in an unused VLAN

So the modern replacement is not really a new protocol. It is explicit configuration and hardening.

## Is DTP completely gone

Not necessarily.

You may still encounter it in:

- older enterprise networks
- lab environments
- inherited Cisco deployments
- training materials

That is why the topic still matters. Legacy behavior often survives much longer than expected.

## What technologies are more common now

In modern networks, you are more likely to see:

- explicit `802.1Q` trunks instead of negotiated trunks
- virtualization and overlay networks
- NAC products such as Cisco ISE
- port-based authentication like `802.1X`
- microsegmentation in virtualized or cloud-heavy environments

These do not make Layer 2 mistakes impossible, but they reduce dependence on automatic trunk negotiation.

## What a successful attack means in this lab

If the attack works, it means:

- the attacker port negotiated or obtained trunk behavior
- the attacker can create VLAN interfaces
- the attacker can reach systems in VLAN 10 and VLAN 30 over one physical connection

That demonstrates failure of intended isolation.

## The point of all this

The point of the lab is to connect theory with behavior:

- DTP is the negotiation mechanism
- trunking is the transport mechanism
- VLANs are the segmentation mechanism
- CML provides the Cisco network behavior
- Vagrant provides the endpoint systems

Together, they let you see how a small switch-port mistake can break network separation in a realistic way.
