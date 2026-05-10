# Chapter 16 Review: Operations

This chapter is about running Cilium safely after the lab is over: installs, upgrades, migrations, monitoring, troubleshooting, Gateway API operations, L2 Announcements, and BGP reliability.

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

Cilium is critical infrastructure. It sits in the path for:

- Pod networking.
- Service networking.
- Network policy.
- External ingress.
- Egress.
- Observability.
- Route advertisement.

That means operational discipline matters as much as feature knowledge. The question is not just "can I enable this?" It is "can I upgrade, monitor, debug, and roll it back under pressure?"

## Files To Revisit

- `cilium-prometheus-values.yaml`: metrics configuration.
- `monitoring-example.yaml`: monitoring stack example.
- `Cilium Metrics Grafana Dashboard.png`: reference for Cilium dashboard shape.
- `Hubble Metrics Grafana Dashboard.png`: reference for Hubble dashboard shape.
- `figure-16-3.png` and `figure-16-4.png`: visual operational references.

## Deep-Dive Notes

### Installation Method Is An Operational Choice

Cilium CLI is excellent for labs and fast validation. Helm is more explicit and better for controlled operations. GitOps tools such as Argo CD or Flux introduce another layer of ownership and drift detection.

Ask:

- Where is the desired state stored?
- Who can change it?
- How are changes reviewed?
- How do you roll back?
- How do you detect drift?

### Upgrades

Upgrades must preserve connectivity and policy behavior.

Before upgrading, know:

- Current Cilium version.
- Target version.
- Kubernetes compatibility.
- Enabled features.
- Deprecated values.
- Rollback path.
- Known risky workloads.

During upgrade, watch:

- Cilium agent readiness.
- Endpoint regeneration.
- Service reachability.
- Drop rates.
- Hubble flow volume.
- Operator errors.

### Migration From Other CNIs

CNI migration is high risk because it touches every pod's network lifecycle.

Important questions:

- Will pods need recreation?
- Can nodes be drained gradually?
- What happens to existing NetworkPolicies?
- Are IP ranges changing?
- Is kube-proxy being replaced at the same time?

### Monitoring And Capacity

Capacity is not just CPU and memory.

Watch:

- Endpoint count.
- Service count.
- Policy count and complexity.
- Cilium identity count.
- eBPF map pressure.
- Envoy/L7 proxy usage.
- Hubble event volume.
- Drop reasons.

### Troubleshooting

Debug from layers:

```text
Kubernetes object exists?
Cilium endpoint exists?
Identity assigned?
Policy imported?
Service/backend known?
Route or tunnel works?
Hubble verdict?
Packet capture evidence?
```

This layered approach prevents random command chasing.

### L2 And BGP Operations

External route features extend Cilium's blast radius outside the cluster.

For L2:

- Leader election timing matters.
- Client ARP/neighbor caches matter.
- Node failure behavior matters.

For BGP:

- Peering health matters.
- Route filters matter.
- Advertisement scope matters.
- Upstream router behavior matters.

## Specific Experiments

### 1. Upgrade Rehearsal

In a lab, perform a version or values upgrade.

Before:

- Record Cilium status.
- Record Hubble status.
- Run connectivity tests.
- Save key metrics.

During:

- Watch Cilium pods roll.
- Watch endpoint regeneration.
- Keep traffic flowing.

After:

- Rerun tests.
- Compare metrics.
- Check policy import status.

Expected learning:

- You need a known-good baseline before you can judge upgrade success.

### 2. Bad Value Rollback

Apply a deliberately bad non-production value that causes a visible problem.

Practice:

- Detecting the issue.
- Finding the changed value.
- Rolling back.
- Proving recovery.

Security point:

- A bad networking value can become an outage. Change control matters.

### 3. Monitoring Baseline

Use `monitoring-example.yaml` and `cilium-prometheus-values.yaml`.

Build a small baseline:

- Normal drop rate.
- Normal flow volume.
- Normal agent CPU/memory.
- Normal endpoint regeneration rate.
- Normal DNS error rate.

Then create a failure and compare.

### 4. L2 Failure Drill

If using Chapter 10 L2 labs, disrupt the announcing node.

Observe:

- Leader change.
- Client interruption.
- ARP/neighbor cache behavior.
- Service reachability.

### 5. BGP Failure Drill

If using Chapter 10 BGP labs, disrupt FRR or peer configuration.

Observe:

- Session state.
- Route withdrawal.
- External reachability.
- Cilium status.

## Defensive Labs

### Change Permission Review

List who can modify:

- Cilium Helm values.
- CiliumNetworkPolicy.
- CiliumClusterwideNetworkPolicy.
- Gateway and HTTPRoute objects.
- LB IP pools.
- L2 policies.
- BGP advertisements.

Expected learning:

- Cilium administration is security administration.

### Policy Push Incident

Push a bad policy in a lab that blocks a critical path.

Practice:

- Detect with Hubble.
- Identify the policy.
- Roll back.
- Prove traffic restored.
- Write a short incident note.

### Route Publication Incident

Create or simulate a wrongly advertised LoadBalancer service.

Ask:

- Which dashboard or alert notices?
- Which object caused it?
- How do you withdraw the route?
- How do you confirm external reachability stopped?

### Observability Data Governance

Review Hubble and metrics exports.

Ask:

- Do they include internal service names?
- Do they include URLs or DNS names?
- Who can query them?
- How long are they retained?
- Should redaction be enabled?

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- Why Cilium upgrades need rehearsals.
- Which metrics show datapath health.
- How to approach troubleshooting by layers.
- Why L2 and BGP features require network-team thinking.
- Which Cilium permissions are security-sensitive.

## Red-Team Lens: Operational Attack Paths

Operations is where many real compromises happen. The adversary may not exploit the datapath; they may abuse permissions, deployment pipelines, route configuration, or observability systems.

### Attacker Stories

Scenario 1: policy tampering.

An attacker with permission to modify Cilium policies opens a path between namespaces or disables a deny rule.

Scenario 2: Helm values tampering.

An attacker changes Cilium configuration through Helm or GitOps, weakening policy enforcement, observability, or routing controls.

Scenario 3: route advertisement abuse.

An attacker creates or modifies BGP/L2 advertisement objects to publish an internal service.

Scenario 4: observability snooping.

An attacker queries Hubble or metrics systems to learn service names, traffic paths, and sensitive URLs.

Scenario 5: upgrade-window exploitation.

During upgrades or migrations, policies are loosened, agents restart, or teams ignore alerts because "maintenance is happening."

### Lab-Only Simulations

- Modify a policy to allow a previously denied path and verify whether review or alerts catch it.
- Change a Cilium value in a lab and observe how quickly drift is detected.
- Publish an internal LoadBalancer service through a test advertisement selector.
- Query Hubble as a low-privilege user and check what sensitive metadata is visible.
- Run an upgrade rehearsal while keeping traffic and security tests active.

### What This Should Prove

- Cilium admin permissions are equivalent to powerful network/security permissions.
- GitOps review and RBAC are part of the datapath defense.
- Route advertisement objects can create external exposure.
- Monitoring data needs access control.
- Maintenance windows need the same security visibility as normal operations.

### Defensive Controls To Validate

- Separate duties for app teams, platform teams, and network-route publishers.
- Require review for Cilium Helm values, cluster-wide policies, Gateway routes, and BGP/L2 advertisements.
- Alert on changes to high-risk Cilium resources.
- Restrict Hubble and metrics access by role.
- Keep rollback and isolation runbooks tested.

## Version-Specific Advisory Check

Operations is where advisories become action items. Treat this as a version-review checklist before upgrades, audits, or incident drills.

- `GHSA-gj49-89wh-h4gj` / `CVE-2026-41520`: sysdump and `cilium-bugtool` archives could include WireGuard private keys in affected versions. Patch and rotate keys if archives were shared.
- `CVE-2024-37307`: `cilium-bugtool --envoy-dump` could expose sensitive Envoy/TLS material in affected versions. Restrict debug bundle handling and retention.
- `GHSA-h78m-j95m-5356`: Hubble UI CORS information leak in affected versions. Treat observability UIs as sensitive surfaces.
- `GHSA-9m5p-c77c-f9j7`: DNS proxy DoS from crafted DNS responses in affected versions. Monitor agent restarts and DNS-proxy health.
- `GHSA-hxv8-4j4r-cqgv` / `CVE-2026-33726`: same-node L7 Service NetworkPolicy bypass under specific routing conditions in affected versions. Include same-node/cross-node policy tests after upgrades.
- `GHSA-5r23-prx4-mqg3`: host firewall enforcement issue when Native Routing, WireGuard, and Node Encryption are enabled together in affected versions. This belongs in any review involving `autoDirectNodeRoutes`, WireGuard, or node encryption.
- `GHSA-24qp-4xx8-3jvj`: Gateway API load balancer egress-policy bypass in affected versions. Include Gateway/LB-IPAM/BGP combinations in regression tests.

Practical ops checklist:

- Before upgrades, read Cilium security advisories for your current and target versions.
- After upgrades, rerun policy tests for L3/L4, L7, Gateway, DNS, and encryption paths.
- Store debug bundles in restricted locations and delete them when no longer needed.
- Add advisory-specific tests to your runbooks instead of relying only on `cilium status`.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

Operations commands are the ones you need under pressure. Practice them when nothing is broken.

```bash
# Baseline health
cilium status
cilium status --verbose
cilium connectivity test
kubectl -n kube-system get pods -o wide
kubectl -n kube-system get ds,deploy,cm,secret

# Helm state
helm -n kube-system list
helm -n kube-system status cilium
helm -n kube-system get values cilium
helm -n kube-system get manifest cilium > /tmp/cilium-rendered.yaml
helm repo update

# Upgrade dry-run style inspection
helm upgrade cilium cilium/cilium \
  -n kube-system \
  --version 1.18.4 \
  --values cilium-up-and-running/base/helm-values.yaml \
  --dry-run

# Logs and previous crashes
kubectl -n kube-system logs ds/cilium -c cilium-agent --tail=200
kubectl -n kube-system logs ds/cilium -c cilium-agent --previous --tail=200
kubectl -n kube-system logs deploy/cilium-operator --tail=200
kubectl -n kube-system describe pod -l k8s-app=cilium

# Cilium runtime views
cilium endpoint list
cilium service list
cilium policy get
cilium config view
cilium debuginfo

# CRDs you should recognize
kubectl get cnp,ccnp -A
kubectl get ciliumnodes
kubectl get ciliumendpoints -A
kubectl get ciliumpodippools
kubectl get ciliumegressgatewaypolicies
kubectl get ciliumbgpclusterconfigs,ciliumbgppeerconfigs,ciliumbgpadvertisements

# Sysdump: sensitive artifact, handle carefully
cilium sysdump --output-filename /tmp/cilium-sysdump.zip
ls -lh /tmp/cilium-sysdump.zip
```

Memory targets:

- `helm get values cilium` tells you what you meant to install.
- `kubectl logs --previous` catches crash-loop fatal lines.
- `cilium endpoint list` and `cilium service list` are the core runtime views.
- `cilium sysdump` is powerful but sensitive; do not casually share it.
