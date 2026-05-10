# Chapter 5 Review: The Cilium Datapath

This chapter is about how packets actually move once Cilium is responsible for the cluster network. The goal is to stop thinking of Kubernetes networking as magic and start tracing the path: pod, node, eBPF program, tunnel or route, remote node, remote pod.

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

Cilium's datapath is where the control plane becomes real. Labels become identities, Services become load-balancing decisions, policies become allow/deny verdicts, and routes or tunnels decide how packets cross nodes.

There are two major cases:

- Intranode traffic: source and destination pods are on the same node.
- Internode traffic: traffic must cross from one node to another.

For internode traffic, Cilium can use:

- Native routing: the network knows how to route pod CIDRs.
- Encapsulation: pod traffic is wrapped inside node-to-node packets using VXLAN or Geneve.

## Files To Revisit

- `kind.yaml`: multi-node lab topology.
- `intra-node-example.yaml`: useful for same-node traffic tests.
- `netshoot-deployment.yaml`: traffic generator and debugging shell.
- `cilium-native-auto-node-routes.yaml`: native routing mode.
- `cilium-geneve-values.yaml`: Geneve encapsulation mode.
- `aks-byocni.md`: cloud-provider context.
- `../pcaps/intra_pod.pcap`, `../pcaps/vxlan_traffic.pcap`, `../pcaps/geneve.pcap`, `../pcaps/cilium_host.pcap`: packet-level evidence.

## Deep-Dive Notes

### Same Kubernetes Request, Different Datapath

A request from pod A to pod B may take very different paths depending on placement:

```text
same node:
pod A -> node datapath -> pod B

different nodes with native routing:
pod A -> node A -> underlay route -> node B -> pod B

different nodes with encapsulation:
pod A -> node A -> tunnel packet -> node B -> pod B
```

Same application. Same Kubernetes objects. Different packet reality.

### Native Routing

Native routing means the surrounding network can route pod CIDRs. This can be efficient and transparent, but it requires the underlay to understand where pod IPs live.

Good fit:

- Cloud or data center networks that can route pod CIDRs.
- Environments where pod IP visibility is desired.

Tradeoffs:

- The underlay sees pod IPs.
- Routing correctness moves partly outside Kubernetes.
- Misrouted pod CIDRs can break traffic in ways Cilium alone cannot fix.

### Encapsulation

Encapsulation hides pod IP routing from the underlay. The physical or virtual network only needs node-to-node connectivity.

Good fit:

- Simpler labs.
- Networks where you cannot program pod routes.
- Environments where node reachability is easy but pod reachability is not.

Tradeoffs:

- Extra headers reduce effective MTU.
- Packet captures on the underlay show tunnel traffic.
- Troubleshooting requires knowing inner versus outer packet fields.

### MTU Is Not Boring

Encapsulation adds overhead. If MTU is wrong, small requests may work and larger ones may hang or fragment.

Symptoms to look for:

- `curl` connects but large responses stall.
- DNS works but image pulls fail.
- Hubble shows retries or resets.
- Packet captures show fragmentation or missing replies.

## Specific Experiments

### 1. Same-Node Versus Cross-Node

Force two pods onto the same node, then force them onto different nodes.

Try:

- `nodeSelector`.
- `podAntiAffinity`.
- Scaling replicas and checking placement.

Observe:

- Latency differences.
- Hubble flows.
- Packet captures.
- Whether the underlay sees pod IPs or tunnel packets.

### 2. Native Routing Versus Geneve

Deploy once with native routing values and once with Geneve values.

Compare:

- Node routes.
- Cilium status.
- Interfaces.
- Packet captures between nodes.
- Visible source and destination addresses on the underlay.

Expected learning:

- Native routing exposes pod-to-pod addressing to the network.
- Encapsulation exposes node-to-node tunnel traffic instead.

### 3. Read The PCAPs As Evidence

Open the provided PCAPs and identify:

- Source pod IP.
- Destination pod IP.
- Source node IP.
- Destination node IP.
- Tunnel protocol if present.
- Inner and outer headers.

The goal is to practice seeing the datapath instead of trusting diagrams.

### 4. MTU Failure Drill

In a disposable lab, reduce MTU or use a path that makes encapsulation overhead visible.

Test:

- Small HTTP response.
- Large HTTP response.
- Ping with payload size changes.
- DNS query.

Expected learning:

- MTU problems are often size-dependent.
- Encapsulation can turn a hidden MTU mismatch into a real app symptom.

## Defensive Labs

### Underlay Observer Threat Model

Compare what a network observer can see in:

- Native routing.
- VXLAN.
- Geneve.
- Transparent encryption from Chapter 14.

Ask:

- Can the observer see pod IPs?
- Can they see ports?
- Can they see payload?
- Can they infer service names from timing and endpoints?

### Direct Pod IP Access

Discover pod IPs and try to connect directly.

Then add network policy:

- Allow through Service only is not a real concept in basic network policy.
- Cilium protects endpoints by identity and port, regardless of whether the Service was used.

Expected learning:

- Service bypass should not equal policy bypass.
- If it does, inspect selectors and enforcement state.

### Compromised Node Versus Compromised Pod

Think through two attackers:

- A pod with shell access.
- A node-level attacker with packet capture access.

For each, ask what they can see and what Cilium feature reduces risk:

- Network policy.
- L7 policy.
- Hubble.
- Encryption.

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- The difference between intranode and internode traffic.
- Why native routing and encapsulation solve the same reachability problem differently.
- How tunnel overhead affects MTU.
- What a packet capture can prove about the datapath.
- Why policy enforcement is separate from the route a packet takes.

## Red-Team Lens: Sniffing, Path Confusion, And MTU Pressure

The datapath chapter is ideal for adversarial thinking because many attacks are about where the packet really goes, not where the diagram says it goes.

### Attacker Stories

Scenario 1: underlay observer.

An attacker can capture traffic somewhere between nodes. In native routing, they may see pod IPs directly. In encapsulation, they may see node-to-node tunnel traffic. Without transparent encryption, payload may still be readable depending on the application protocol.

Scenario 2: direct endpoint probing.

An attacker in one pod enumerates pod IPs and tries to bypass Services by connecting directly to endpoints.

Scenario 3: path-based blind spot.

The defender captures at one interface and assumes no traffic exists because DSR, tunneling, or same-node forwarding moved the traffic somewhere else.

Scenario 4: MTU disruption.

An attacker or misconfiguration creates conditions where small health checks pass but larger application responses fail, causing noisy intermittent outages.

### Lab-Only Simulations

- Capture cross-node traffic in native routing and encapsulation modes and compare what is visible.
- Attempt direct pod-IP access before and after policy.
- Generate same-node and cross-node traffic and capture at pod, node, and underlay perspectives.
- Send progressively larger payloads and watch for fragmentation, stalls, or retransmits.

### What This Should Prove

- Service bypass should not bypass endpoint policy.
- An underlay packet capture may reveal metadata even when the app uses TLS.
- Encapsulation hides pod routing from the underlay but does not equal encryption.
- Packet captures are only meaningful when you know the path and interface.

### Defensive Controls To Validate

- Enable transparent encryption where the underlay is not trusted.
- Use network policy for endpoint protection, not only service exposure controls.
- Keep known-good packet captures for native, tunnel, and encrypted paths.
- Monitor for unusual direct pod-to-pod probing patterns.
- Include MTU tests in networking change validation.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

Datapath learning is about proving the path with placement, routes, interfaces, and packet captures.

```bash
# Placement and IPs
kubectl get nodes -o wide
kubectl get pods -A -o wide
kubectl -n kube-system get pods -l k8s-app=cilium -o wide
cilium status --verbose

# Deploy traffic generators
kubectl apply -f cilium-up-and-running/chapters/chapter05/intra-node-example.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter05/netshoot-deployment.yaml
kubectl get pods -o wide

# Inspect routes from a node or debug pod
kubectl debug node/NODE_NAME -it --image=nicolaka/netshoot -- chroot /host bash
ip addr
ip route
ip link
ip neigh

# Cilium view of endpoints and services
cilium endpoint list
cilium service list
cilium bpf tunnel list
cilium bpf ipcache list

# Same-node and cross-node traffic
kubectl exec -it deploy/netshoot -- bash
curl -svm2 POD_IP
ping -c 3 POD_IP
tracepath POD_IP

# Packet capture, adjust interface after checking `ip link`
tcpdump -ni any host POD_IP
tcpdump -ni eth0 udp port 8472
tcpdump -ni eth0 udp port 6081
```

Memory targets:

- VXLAN uses UDP `8472`; Geneve uses UDP `6081`.
- `cilium bpf tunnel list` helps you think in tunnel endpoints.
- `ip route` on the node tells you whether you are in native-routing territory.
- `tracepath` is your friend for MTU and path weirdness.
