# Chapter 11 Review: Cluster Egress

This chapter is about traffic leaving the cluster: masquerading, egress gateway, and bandwidth management. It is the outbound side of the security story.

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

Inbound exposure gets attention, but outbound traffic is where data exfiltration, dependency access, third-party allowlists, and tenant attribution live.

The core questions:

- What source IP does the outside world see?
- Can you map outbound traffic back to a workload?
- Can tenants be forced through different egress paths?
- Can high-volume traffic be controlled?
- Does egress policy prevent unexpected destinations?

## Files To Revisit

- `masquerade/kind.yaml`: masquerade lab cluster.
- `masquerade/cilium-masquerade-values.yaml`: Cilium masquerading behavior.
- `masquerade/ip-masq-agent-cm.yaml`: non-masquerade destination configuration.
- `masquerade/netshoot-client-pod.yaml`: client for testing.
- `egress-gateway/kind-egress.yaml`: egress gateway lab.
- `egress-gateway/cilium-egress-values.yaml`: egress gateway enablement.
- `egress-gateway/egress-gw-policy-sales.yaml`: egress policy for one tenant.
- `egress-gateway/egress-gw-policy-hr.yaml`: egress policy for another tenant.
- `egress-gateway/netshoot-client-pod.yaml`: test client.
- `bandwidth-manager/cilium-bm-values.yaml`: bandwidth manager enablement.
- `bandwidth-manager/bandwidth-manager-pods.yaml`: limited and unlimited pods.
- `bandwidth-manager/aks-bandwidth-manager.md`: managed-cloud context.

## Deep-Dive Notes

### Masquerading

Masquerading rewrites the source IP of traffic leaving the cluster, usually to a node IP.

Why it exists:

- External networks may not know pod CIDRs.
- Return traffic needs a routable destination.
- Some environments expect node IPs, not pod IPs.

Tradeoff:

- The destination sees the node as the source.
- Attribution to the original pod requires cluster-side logs or flow data.

### Non-Masquerade Destinations

Some destinations should not be masqueraded, such as internal routable networks that know pod CIDRs.

The `ip-masq-agent-cm.yaml` file is useful because exceptions are where mistakes often happen:

- Too broad: pod IPs leak to networks that cannot route them.
- Too narrow: traffic gets NATed when you wanted pod identity preserved.

### Egress Gateway

Egress Gateway assigns selected workloads to leave through specific gateway nodes and source IPs.

Use cases:

- Tenant-specific egress IPs.
- External partner allowlists.
- Audit attribution.
- Separating production and non-production outbound paths.

Mental model:

```text
selected workload -> selected destination -> gateway node -> fixed source IP
```

### Bandwidth Manager

Bandwidth Manager controls traffic rate. This matters for:

- Noisy neighbor protection.
- Cost control.
- Preventing accidental overload.
- Containing suspicious high-volume egress.

It is not a replacement for policy. It limits volume; it does not decide whether the destination is appropriate.

## Specific Experiments

### 1. Observe Source IP

From `netshoot-client-pod.yaml`, connect to something that reports your source IP, or use a controlled endpoint in your lab.

Compare:

- Masquerade enabled.
- Non-masquerade destination.
- Egress Gateway path.

Expected learning:

- The source IP seen externally depends on datapath configuration.
- Without Hubble or logs, pod attribution may be lost after NAT.

### 2. Tenant Egress Separation

Use the sales and HR egress gateway policies.

Try:

- Correct namespace labels.
- Wrong namespace labels.
- Pod moved between namespaces.
- Destination not covered by policy.

Observe:

- Which egress IP is used.
- Whether unmatched traffic falls back or fails.
- How policy status reports selection.

### 3. Gateway Failure

In a disposable lab, disrupt the gateway node.

Observe:

- Does traffic fail closed or reroute?
- Do policies report errors?
- Does Hubble show dropped flows?

Security question:

- If the gateway is unavailable, should workloads be allowed to use another path?

### 4. Bandwidth Limit Comparison

Use `bandwidth-manager-pods.yaml`.

Generate traffic from:

- Limited pod.
- Unlimited pod.
- Multiple limited pods.

Observe:

- Throughput.
- Latency.
- Drops or shaping behavior.

## Defensive Labs

### Egress Allowlist Scenario

Pretend an external partner allows only the sales egress IP.

Test:

- Sales pod can reach partner.
- HR pod cannot reach through sales IP.
- A mislabeled pod cannot steal sales egress identity.

Defensive addition:

- Pair Egress Gateway with Cilium egress policy so the source IP and destination are both controlled.

### Exfiltration Drill

From a compromised test pod, attempt:

- Direct IP egress.
- DNS-based egress.
- HTTP request to unexpected host.
- High-volume transfer.

Then combine:

- Egress Gateway.
- DNS/FQDN policy from Chapter 13.
- Bandwidth Manager.
- Hubble monitoring.

### NAT Attribution Review

Generate outbound traffic and answer:

- What does the destination see?
- What does a node-level log see?
- What does Hubble see?
- Can you identify namespace, pod, and service account?

### Non-Masquerade Mistake

Make a non-masquerade CIDR too broad in a lab.

Expected learning:

- Some destinations may receive pod IPs they cannot route back to.
- Other destinations may now see more internal addressing than intended.

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- Why masquerading is used.
- What attribution is lost or preserved after NAT.
- How Egress Gateway gives tenants stable outbound identity.
- Why gateway failure behavior matters for security.
- How bandwidth limits complement, but do not replace, egress policy.

## Red-Team Lens: Exfiltration, Tenant Egress Theft, And NAT Blindness

Egress is where adversaries try to leave with data or establish command-and-control. The defensive goal is to make outbound paths intentional, attributable, and restricted.

### Attacker Stories

Scenario 1: direct-IP exfiltration.

DNS policy exists, but the attacker sends data to a hard-coded IP.

Scenario 2: tenant egress identity theft.

An attacker labels a pod or namespace to match another tenant's Egress Gateway policy, gaining access to an allowlisted external partner.

Scenario 3: NAT hides attribution.

External systems see only node IPs, so defenders cannot quickly map suspicious traffic back to the pod.

Scenario 4: low-and-slow transfer.

Bandwidth Manager limits large transfers, but the attacker sends small amounts over a long time to avoid volume-based detection.

### Lab-Only Simulations

- Attempt external access by DNS name and direct IP.
- Move a pod between namespaces or labels and see whether it changes egress IP.
- Generate traffic through expected and unexpected egress gateways.
- Apply bandwidth limits and test both bursty and slow transfer patterns.
- Use Hubble to map every egress attempt back to workload identity.

### What This Should Prove

- Egress Gateway controls source IP, not destination safety by itself.
- DNS/FQDN policy, L3/L4 egress policy, and HTTP policy cover different bypass paths.
- Label or namespace selection for egress is security-sensitive.
- NAT can hide attribution unless Cilium/Hubble evidence is retained.

### Defensive Controls To Validate

- Pair Egress Gateway with explicit destination policy.
- Protect namespace and pod labels that select tenant egress.
- Alert on traffic that bypasses expected gateway IPs.
- Keep flow logs long enough to map NATed connections back to pods.
- Use bandwidth controls as containment, not as the only exfiltration defense.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

Egress commands are about proving source IP, destination policy, and volume control.

```bash
# Masquerading config
kubectl -n kube-system get cm cilium-config -o yaml | grep -E "masq|egress|native-routing|ipv4"
cilium config view | grep -E "masq|egress|routing|bandwidth"
kubectl apply -f cilium-up-and-running/chapters/chapter11/masquerade/netshoot-client-pod.yaml
kubectl exec -it netshoot -- bash
curl -svm3 https://ifconfig.me
curl -svm3 https://api.ipify.org

# ip-masq-agent style exceptions
kubectl apply -f cilium-up-and-running/chapters/chapter11/masquerade/ip-masq-agent-cm.yaml
kubectl -n kube-system get cm ip-masq-agent -o yaml

# Egress Gateway
kubectl apply -f cilium-up-and-running/chapters/chapter11/egress-gateway/netshoot-client-pod.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter11/egress-gateway/egress-gw-policy-sales.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter11/egress-gateway/egress-gw-policy-hr.yaml
kubectl get ciliumegressgatewaypolicies
kubectl describe ciliumegressgatewaypolicy
hubble observe --from-pod default/netshoot
hubble observe --to-identity world

# Bandwidth Manager
kubectl apply -f cilium-up-and-running/chapters/chapter11/bandwidth-manager/bandwidth-manager-pods.yaml
kubectl get pods -o wide
kubectl describe pod POD_NAME | grep -i bandwidth -A3
kubectl exec -it POD_NAME -- sh
iperf3 -c SERVER_IP
```

Memory targets:

- `curl ifconfig.me` tells you what source IP the internet sees.
- `hubble observe --to-identity world` shows egress leaving the cluster.
- `kubectl get ciliumegressgatewaypolicies` is the CRD to remember.
- Bandwidth Manager limits volume; it does not choose safe destinations.
