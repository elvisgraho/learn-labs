# Chapter 14 Review: Transparent Encryption

This chapter is about encrypting traffic without changing application code. It is a transport protection feature for the cluster network, not a replacement for policy or app-layer security.

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

Transparent encryption is about protecting traffic on paths where the network should not be trusted.

The key questions:

- Which traffic is encrypted?
- Where is it plaintext?
- Who can still see metadata?
- What threat does this address?
- What does it not address?

Encryption should always be tied to a threat model. "Encrypted" sounds safe, but you need to know safe from whom.

## Files To Revisit

- `kind.yaml`: lab cluster.
- `cilium.yaml`: Cilium configuration.
- `testbed.yaml`: workloads used for traffic tests.
- `01-deploy-clusters.sh`: cluster creation.
- `02-disable-encryption.sh`: baseline without encryption.
- `03-deploy-testbed.sh`: deploy traffic generators.
- `04-packet-capture.sh`: capture unencrypted traffic.
- `05-enable-encryption.sh`: enable encryption.
- `06-packet-capture-encrypted.sh`: capture encrypted traffic.
- `07-patch-testbed-to-node.sh`: placement experiment.
- `08-teardown.sh`: cleanup.

## Deep-Dive Notes

### Encryption Versus Encapsulation

Encapsulation wraps packets so they can cross the network. Encryption protects packet contents.

They answer different questions:

```text
encapsulation: how do we carry pod traffic across the underlay?
encryption: what can an observer read?
```

You can have encapsulated but unencrypted traffic. You can also have encrypted traffic that still reveals metadata.

### Threat Models

Transparent encryption can help if the attacker can observe parts of the node or underlay network.

It does not automatically solve:

- Compromised application.
- Compromised pod.
- Bad network policy.
- Stolen service account token.
- Malicious node with access before encryption or after decryption.

### Metadata Still Exists

Even if payload is encrypted, an observer may still infer:

- Node IPs.
- Packet timing.
- Packet sizes.
- Traffic volume.
- Connection patterns.

This may be enough for some traffic analysis.

### Placement Matters

Same-node and cross-node traffic can have different encryption behavior. The `07-patch-testbed-to-node.sh` script is useful because it forces you to think about placement rather than assuming every pod-to-pod flow has the same path.

## Specific Experiments

### 1. Before And After Capture

Run the unencrypted capture and encrypted capture scripts.

Compare:

- Source and destination addresses.
- Visible protocols.
- Visible payload.
- Ports.
- Packet size changes.

Expected learning:

- Packet capture is the clearest way to prove what encryption changed.

### 2. Same-Node Versus Cross-Node

Use pod placement to test:

- Pods on same node.
- Pods on different nodes.

Capture in both cases.

Ask:

- Is traffic encrypted in both cases?
- Does the path leave the node?
- Where would an attacker need to sit to observe it?

### 3. Policy Still Matters

Enable encryption, then attempt unauthorized traffic.

Expected learning:

- Encryption protects traffic confidentiality.
- Policy controls whether traffic should happen.
- You need both.

### 4. MTU And Payload Size

Send small and large responses before and after encryption.

Look for:

- Fragmentation.
- Hangs.
- Retransmissions.
- Latency changes.

Expected learning:

- Encryption can add overhead and expose MTU issues.

## Defensive Labs

### Underlay Sniffer Scenario

Assume an attacker can capture traffic between nodes but cannot access nodes or pods.

Answer before and after encryption:

- Can they read HTTP payload?
- Can they identify pod IPs?
- Can they infer service usage?
- Can they see DNS names?

### Compromised Pod Scenario

Assume an attacker has shell in a pod.

Ask:

- Does transparent encryption stop them from making requests?
- Does it hide data from the compromised process?
- Which controls matter more here?

Expected learning:

- For compromised workloads, network policy and identity controls are usually more relevant than transport encryption.

### Compliance Evidence

Create a short evidence note:

- What traffic was captured.
- Where it was captured.
- What was visible before.
- What was visible after.
- What remains visible.

This is useful practice for audit-style explanations.

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- What transparent encryption protects.
- What it does not protect.
- How to prove encryption with packet captures.
- Why same-node and cross-node traffic may differ.
- Why encryption and policy solve different security problems.

## Red-Team Lens: What Encryption Does Not Stop

Transparent encryption is often misunderstood as a general security fix. Red-team testing should prove both what it protects and what remains exposed.

### Attacker Stories

Scenario 1: underlay sniffer.

The attacker can capture traffic between nodes. Encryption should prevent reading payload, but metadata such as node IPs, timing, and volume may remain visible.

Scenario 2: compromised pod.

The attacker controls a workload. Transparent encryption does not stop the process from reading its own plaintext or initiating traffic.

Scenario 3: compromised node.

The attacker has node-level access. Depending on where they observe traffic, they may see plaintext before encryption or after decryption.

Scenario 4: false compliance confidence.

Teams enable encryption and stop maintaining network policy, app TLS, or workload identity controls.

### Lab-Only Simulations

- Capture the same HTTP flow before and after transparent encryption.
- Compare pod-level capture, node-level capture, and underlay capture.
- Attempt unauthorized traffic with encryption enabled.
- Generate large payloads and watch for MTU or fragmentation symptoms.
- Record what metadata remains visible after encryption.

### What This Should Prove

- Encryption protects confidentiality on selected network paths.
- It does not authorize traffic.
- It does not protect data from the workload that sends or receives it.
- It may not hide traffic volume or timing.
- Capture location determines what an observer can see.

### Defensive Controls To Validate

- Keep Cilium network policy enabled and tested.
- Use app-layer TLS where end-to-end identity matters.
- Monitor metadata patterns such as unexpected destinations or volumes.
- Include encryption validation in audit evidence.
- Document exactly which paths are encrypted.

## Version-Specific Advisory Check

Use this section as a version-specific checklist. Encryption behavior must be tested against your exact Cilium version and feature combination.

- `GHSA-gj49-89wh-h4gj` / `CVE-2026-41520`: `cilium-bugtool` or Cilium sysdump archives could include the WireGuard private key in affected versions. If a debug bundle was shared, rotate WireGuard keys on affected nodes after patching.
- `GHSA-5r23-prx4-mqg3`: host firewall policies could incorrectly permit pod traffic from other nodes when Native Routing, WireGuard, and Node Encryption were enabled together in affected Cilium `1.18.x` versions. This is directly relevant when experimenting with native routing options such as `autoDirectNodeRoutes`.
- `GHSA-5vxx-c285-pcq4`: packets from terminating endpoints may not be encrypted in WireGuard-enabled clusters in affected versions.
- `CVE-2024-28249`: in affected IPsec configurations with L7 policy, traffic between node proxies and pods on other nodes could be sent unencrypted.
- `CVE-2024-28860`: affected IPsec deployments could be vulnerable to cryptographic attacks due to ESP sequence-number collision when multiple nodes used the same key.

Practical lab check:

- After enabling encryption, verify with packet captures, not only configuration.
- Test proxy-related traffic paths separately from plain pod-to-pod paths.
- Treat debug archives as sensitive and rotate keys if exposed.
- Be careful combining Native Routing, WireGuard, and Node Encryption; verify host firewall behavior on your version.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

Encryption commands are about proving before/after visibility with captures and Cilium config.

```bash
# Use chapter scripts for the full lab flow
bash cilium-up-and-running/chapters/chapter14/01-deploy-clusters.sh
bash cilium-up-and-running/chapters/chapter14/03-deploy-testbed.sh
bash cilium-up-and-running/chapters/chapter14/04-packet-capture.sh
bash cilium-up-and-running/chapters/chapter14/05-enable-encryption.sh
bash cilium-up-and-running/chapters/chapter14/06-packet-capture-encrypted.sh

# Manual checks
cilium status --verbose
cilium config view | grep -E "encrypt|wireguard|ipsec"
kubectl -n kube-system get pods -l k8s-app=cilium -o wide
kubectl get ciliumnodes -o yaml | grep -E "wireguard|encryption|public-key|addresses"

# Capture from a node debug shell
kubectl debug node/NODE_NAME -it --image=nicolaka/netshoot -- chroot /host bash
tcpdump -ni any host POD_IP
tcpdump -ni any udp port 51871
tcpdump -ni any esp

# Generate traffic
kubectl exec -it POD_NAME -- sh
curl -svm2 http://TARGET
ping -c 3 TARGET_IP
```

Memory targets:

- WireGuard uses UDP `51871` by default in Cilium.
- IPsec captures show ESP traffic.
- Same-node traffic and cross-node traffic need separate tests.
- Encryption status is not proof; packet captures are proof.
