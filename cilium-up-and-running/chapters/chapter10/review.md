# Chapter 10 Review: Cluster Access

This chapter is about making cluster services reachable from outside Kubernetes. The two big mechanisms are L2 Announcements and BGP. Both solve reachability, but they belong to different network worlds.

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

Kubernetes can create a `LoadBalancer` Service, and Cilium can allocate an IP, but the outside network still needs to know where to send packets.

Separate the jobs:

```text
Service wants an external IP
LB IPAM allocates an external IP
L2 or BGP advertises reachability
network sends traffic to a node
Cilium forwards traffic to a backend
```

If you blur these jobs together, troubleshooting gets painful.

## Files To Revisit

- `l2/kind-cluster-config.yaml`: L2 lab cluster.
- `l2/cilium-l2-values.yaml`: enables L2 announcement behavior.
- `l2/pool.yaml`: LoadBalancer address pool.
- `l2/l2policy.yaml`: controls which services are announced.
- `l2/app.yaml`: exposed test app.
- `l3/kind-cluster-config.yaml`: BGP lab cluster.
- `l3/cilium-bgp-values.yaml`: BGP enablement.
- `l3/cilium-bgp-cluster-config.yaml`: cluster-level BGP config.
- `l3/cilium-bgp-peer-config.yaml`: peer settings.
- `l3/cilium-bgp-advertisement.yaml`: what Cilium advertises.
- `l3/pool.yaml`: LoadBalancer pool.
- `l3/app-l3.yaml`: exposed app.
- `l3/frr/`: local router simulation.

## Deep-Dive Notes

### L2 Announcements

L2 Announcements let Cilium answer ARP or neighbor discovery for service IPs. This is useful in flat local networks.

Mental model:

```text
client asks: who has this LoadBalancer IP?
Cilium-selected node answers: I do
traffic reaches that node
Cilium forwards to service backend
```

Important operational detail: usually one node is responsible for answering for a given IP. That means leader election and failover matter.

### BGP

BGP is for routed environments. Cilium peers with routers and advertises routes for selected prefixes or services.

Mental model:

```text
Cilium tells router: this service IP is reachable through me
router installs route
external clients follow routing table
```

BGP is powerful because it integrates with real routing infrastructure. It is dangerous for the same reason.

### Allocation Versus Advertisement

A service can have an IP but not be reachable externally if it is not announced. A service can also be selected for advertisement accidentally if selectors are too broad.

When debugging, always ask:

- Does the Service have an external IP?
- Does Cilium intend to announce it?
- Is it actually announced?
- Does the upstream network accept the announcement?
- Does backend policy allow the traffic?

## Specific Experiments

### 1. L2 Leader Failover

Deploy the L2 app and identify which node owns the service IP.

Try:

- Stop or drain that node.
- Delete the Cilium pod on that node.
- Restart the backend only.

Observe:

- How quickly another node answers.
- Whether clients see interruption.
- Cilium status and events.

Expected learning:

- L2 exposure has failover behavior that must be measured, not assumed.

### 2. L2 Policy Selector Tightness

Modify `l2policy.yaml`.

Try:

- Selector that matches only one service.
- Selector that matches all services.
- Selector that accidentally matches a sensitive service.
- No matching selector.

Expected learning:

- Selectors are publication controls.
- A bad selector can expose the wrong IP.

### 3. BGP Advertisement Scope

Modify `cilium-bgp-advertisement.yaml`.

Try advertising:

- Only selected LoadBalancer services.
- A different label set.
- A service that should not be public.

Check:

- Cilium BGP status.
- FRR routes.
- Client reachability.

Expected learning:

- BGP config is part of your security boundary.

### 4. Peer Failure

Break BGP peer settings in `cilium-bgp-peer-config.yaml`.

Try:

- Wrong peer address.
- Wrong ASN.
- Router down.
- Cilium restart.

Observe:

- Session state.
- Route withdrawal.
- Service reachability.

### 5. Source IP And Backend Policy

Expose the app through L2 or BGP, then add backend network policy.

Test:

- External client allowed.
- External client denied.
- Direct pod IP from inside cluster.

Expected learning:

- External reachability does not remove the need for endpoint policy.

## Defensive Labs

### Accidental Route Publication

Create a dummy internal service and label it so it accidentally matches the advertisement policy.

Ask:

- Does it receive an external IP?
- Is it announced?
- Can an external client reach it?
- Which alert would fire?

### BGP Trust Boundary

Think like a route hijack:

- Who is allowed to peer?
- How are peers authenticated or constrained?
- What prefixes may Cilium advertise?
- Would upstream routers filter unexpected routes?

### Service Exposure Review

For every LoadBalancer service, record:

- IP address.
- Announcement mechanism.
- Owning namespace.
- Selector labels.
- Backend policy.
- Business purpose.

Security point:

- Public reachability should be inventory-backed, not accidental.

### L2 Spoofing Thought Exercise

In a flat network, ask what prevents another machine from answering for the same IP.

Defensive ideas:

- Network controls.
- ARP inspection where available.
- Tight lab or production segmentation.
- Monitoring for MAC/IP movement.

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- The difference between allocating and announcing a LoadBalancer IP.
- When L2 Announcements make sense.
- When BGP makes sense.
- Why selectors in announcement policy are security-sensitive.
- How route advertisement failure appears from Cilium, router, and client perspectives.

## Red-Team Lens: Route Leaks, Rogue Exposure, And BGP Trust

Cluster access features are security-sensitive because they publish internal services to networks outside Kubernetes. The adversarial question is simple: what can make a private service reachable from a place it should not be?

### Attacker Stories

Scenario 1: selector-caused route leak.

A service receives labels that match an L2 or BGP advertisement policy. It gets announced even though the app team believed it was internal. Treat this as a misconfiguration/governance scenario around documented selector-driven publication behavior, not a default Cilium failure mode.

Scenario 2: rogue or misconfigured BGP peer.

An unauthorized peer announces or accepts routes it should not, causing traffic redirection, blackholing, or unintended exposure.

Scenario 3: L2 ownership confusion.

In a flat network, another system answers for the same IP or clients keep stale neighbor-cache entries after failover.

Scenario 4: backend trust mistake.

The service becomes externally reachable, and backend policy is absent because the team assumed "only internal clients can get here."

### Lab-Only Simulations

- Label an internal test service so it accidentally matches the advertisement selector.
- Verify whether the IP is allocated, announced, and reachable.
- Break BGP peer settings and verify routes are withdrawn.
- Simulate L2 owner failover and inspect client behavior.
- Add backend Cilium policy and prove external reachability still requires authorization.

### What This Should Prove

- Advertisement selectors are publication controls.
- BGP trust is network security, not only routing configuration.
- L2 failover depends on client and network behavior, not only Cilium.
- External reachability should always be paired with workload policy.

### Defensive Controls To Validate

- Require explicit labels such as `exposure=public-approved` for advertised services.
- Filter BGP prefixes on upstream routers.
- Restrict BGP peers by address, ASN, and network path.
- Alert on new LoadBalancer IP announcements.
- Keep an inventory of every externally announced service and owner.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

Cluster access commands are about proving three different things: IP allocated, IP announced, backend reachable.

```bash
# L2 announcements
kubectl apply -f cilium-up-and-running/chapters/chapter10/l2/pool.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter10/l2/l2policy.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter10/l2/app.yaml
kubectl get ippools
kubectl get ciliuml2announcementpolicies
kubectl get svc -o wide
kubectl describe svc APP_SERVICE

# Find who owns a LoadBalancer IP
kubectl get nodes -o wide
kubectl -n kube-system get pods -l k8s-app=cilium -o wide
cilium service list
ip neigh show | grep LOADBALANCER_IP
arp -an | grep LOADBALANCER_IP

# BGP control plane
kubectl apply -f cilium-up-and-running/chapters/chapter10/l3/pool.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter10/l3/cilium-bgp-cluster-config.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter10/l3/cilium-bgp-peer-config.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter10/l3/cilium-bgp-advertisement.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter10/l3/app-l3.yaml
kubectl get ciliumbgpclusterconfigs,ciliumbgppeerconfigs,ciliumbgpadvertisements
cilium bgp peers
cilium bgp routes

# Router-side checks inside FRR/container labs
vtysh -c 'show bgp summary'
vtysh -c 'show bgp ipv4 unicast'
vtysh -c 'show ip route'
```

Memory targets:

- LB IPAM allocates; L2/BGP announces.
- `kubectl get svc -o wide` shows allocated external IP.
- `cilium bgp peers` shows session health.
- Router route tables are just as important as Kubernetes objects.
