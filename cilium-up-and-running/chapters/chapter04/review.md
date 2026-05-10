# Chapter 4 Review: IP Address Management

This chapter is about how pods receive IP addresses, why different environments need different allocation models, and how IPv4, IPv6, dual-stack, cloud-native IPAM, and multi-pool IPAM affect your mental model of the cluster.

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

IPAM sounds like plumbing until it breaks. Then it becomes the reason pods cannot start, services have unreachable backends, policies appear confusing, and external systems cannot route to workloads.

Cilium supports multiple IPAM modes because the "right" source of pod IPs depends on where the cluster runs:

- In a simple lab, Kubernetes or Cilium can allocate pod CIDRs.
- In cloud environments, pod IPs may need to come from cloud networking objects.
- In multi-tenant environments, different workload groups may need different address pools.
- In IPv6 and dual-stack clusters, every test needs to consider address family behavior.

## Files To Revisit

- `cilium-ipam-kubernetes.yaml`: Cilium using Kubernetes pod CIDR allocation.
- `cilium-ipam-cluster-scope.yaml`: Cilium-managed cluster-wide IPAM.
- `cilium-ipam-cluster-scope-small.yaml`: useful for exhaustion testing.
- `cilium-ipam-multi-pool.yaml`: enables multi-pool allocation.
- `acme-pool.yaml` and `foobar-pool.yaml`: separate pools for different workloads or tenants.
- `cilium-eni-values.yaml`: cloud ENI-oriented configuration.
- `kind-dual-stack.yaml` and `cilium-dual-stack-values.yaml`: IPv4 and IPv6 together.
- `kind-ipv6-only.yaml`, `kind-ipv6-only-mac.yaml`, and `cilium-ipv6-only-values.yaml`: IPv6-only labs.
- `echo-deployment.yaml`, `echo-service-dualstack.yaml`, `echo-service-ipv6.yaml`: simple targets for testing address family behavior.

## Deep-Dive Notes

### Pod CIDR, Service CIDR, And Node IPs Are Different Things

Keep these separate:

```text
node IP      -> address of the Kubernetes node
pod IP       -> address assigned to a workload endpoint
service IP   -> virtual stable frontend for a set of endpoints
external IP  -> address reachable from outside the cluster
```

When something fails, identify which address type you are debugging. Many confusing Kubernetes networking problems come from mixing these layers together.

### Kubernetes Host-Scope IPAM

With Kubernetes host-scope IPAM, Kubernetes allocates a PodCIDR to each node, and Cilium uses that range for pods on that node.

Useful mental model:

```text
node gets a PodCIDR -> pods scheduled there get IPs from that node's range
```

This is easy to understand, but the per-node allocation can waste addresses if nodes are unevenly utilized.

### Cluster-Scope IPAM

Cluster-scope IPAM lets Cilium allocate from a larger cluster pool. This can improve utilization and give Cilium more control.

The `cilium-ipam-cluster-scope-small.yaml` file is especially useful because a tiny pool lets you force failure quickly. That makes exhaustion behavior visible instead of theoretical.

### Multi-Pool IPAM

Multi-pool IPAM is where IPAM becomes a design tool. You can allocate different address ranges to different workload classes.

Examples:

- Tenant A gets `acme-pool.yaml`.
- Tenant B gets `foobar-pool.yaml`.
- Infrastructure workloads get a separate pool.
- Externally routable workloads get a different pool from private-only workloads.

Do not treat this as security by itself. IP pools can support security architecture, but Cilium identity and policy should still carry the main enforcement.

### ENI IPAM

ENI IPAM is cloud-specific thinking. Instead of inventing an overlay-only world, pod IPs are integrated with cloud network interfaces and VPC routing.

Questions to ask:

- Are pod IPs visible in the VPC?
- Are cloud route tables or security groups involved?
- Does pod density depend on instance type limits?
- How does IP exhaustion show up: in Kubernetes, Cilium, or the cloud provider?

### IPv6 And Dual-Stack

Dual-stack does not mean "IPv4, plus some IPv6 decoration." It means clients, services, DNS, policies, and troubleshooting can take either path.

In dual-stack, always ask:

- Which address family did DNS return first?
- Which address family did the client prefer?
- Does policy cover both?
- Are services and endpoint slices populated for both?

## Specific Experiments

### 1. Force Pool Exhaustion

Use the small cluster-scope pool and scale a deployment beyond available addresses.

Observe:

- Pod scheduling state.
- Cilium endpoint state.
- Events on the pod.
- Cilium operator or agent logs.

Expected learning:

- A pod can be scheduled but fail to become network-ready.
- IPAM failures often surface as CNI or endpoint creation failures.

### 2. Tenant Pools With `acme` And `foobar`

Use `acme-pool.yaml` and `foobar-pool.yaml` to put different workloads into different pools.

Try:

- Correct pool selector.
- Missing selector.
- Two selectors that could both match.
- A workload moved from one namespace to another.

Observe:

- Which pool assigned the pod IP?
- Did the result match labels or namespace assumptions?
- What happens when a selector is too broad?

### 3. Direct Pod IP Versus Identity

From a client pod, connect directly to a pod IP from a different pool.

Then apply Cilium policy and repeat.

Expected learning:

- IP pool separation does not automatically block traffic.
- Cilium policy should be identity-aware even when you bypass Services.
- IPAM and network policy complement each other, but they solve different problems.

### 4. Dual-Stack Service Behavior

Deploy `echo-deployment.yaml` with `echo-service-dualstack.yaml`.

Inspect:

- Service `ipFamilies`.
- Service `clusterIPs`.
- EndpointSlice address types.
- DNS answers from inside a pod.

Then test explicitly:

```text
curl IPv4 service address
curl IPv6 service address
curl service DNS name
```

Expected learning:

- DNS name testing alone can hide which address family is being used.
- A policy or route problem may affect only one family.

### 5. IPv6-Only Assumption Breaker

Use the IPv6-only kind files and look for assumptions in your own commands:

- Did you assume IPv4 literals?
- Did a tool need bracket syntax for IPv6?
- Did any YAML include IPv4-only CIDRs?
- Did DNS resolution still behave as expected?

## Defensive Labs

### Dual-Stack Policy Gap

Create a policy that allows or denies an IPv4 CIDR. Then test whether IPv6 traffic is still possible.

Defensive point:

- In dual-stack clusters, incomplete policy coverage can create an unintended second path.

### Pool As A Soft Trust Zone

Put "frontend" and "database" workloads into separate pools. Then:

- Verify that they can still communicate without policy.
- Add identity-based policy.
- Add CIDR-based policy only as a secondary guard.

Expected learning:

- Address layout can make operations clearer.
- Identity-based policy is still the safer primary security model.

### IP Exhaustion As Denial Of Service

In a lab namespace, create enough pods to consume a small pool.

Ask:

- Can one tenant exhaust addresses needed by another tenant?
- Are pools separated enough?
- Would quotas or admission control prevent this?

### Cloud IPAM Threat Thinking

For ENI IPAM, think through:

- Could a compromised workload reach VPC resources because it has a routable VPC IP?
- Are cloud firewalls aware of pod identity, or only IP?
- How would you map a suspicious VPC flow log entry back to a pod?

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- Which component allocates pod IPs in each IPAM mode.
- Why pod IPs are not ideal security identities.
- How multi-pool IPAM can support tenant or workload separation.
- Why dual-stack testing must explicitly cover IPv4 and IPv6.
- How IP exhaustion would look during troubleshooting.

## Red-Team Lens: IPAM Abuse And Address-Family Bypass

IPAM is an attack surface when address allocation, tenant boundaries, or dual-stack assumptions are weak. The attacker usually does not need to exploit Cilium directly; they abuse the way workloads receive addresses or the way defenders reason about those addresses.

### Attacker Stories

Scenario 1: tenant denial of service.

An attacker with permission to create pods in one namespace tries to consume all addresses from a shared or overly broad IP pool. The goal is to stop other workloads from becoming network-ready. This is a defensive resource-abuse hypothesis based on documented pool allocation behavior, not a published Cilium vulnerability.

Scenario 2: soft-zone confusion.

The platform team treats IP pools as trust zones, but policy does not enforce the same boundary. The attacker deploys a pod in a less trusted namespace and reaches workloads in a more trusted pool.

Scenario 3: IPv6 policy gap.

The defender writes IPv4-only CIDR controls in a dual-stack cluster. A lab client uses IPv6 service or pod addresses to check whether the second address family was actually covered by policy. This is a test for incomplete policy design, not a claim that Cilium ignores IPv6.

### Lab-Only Simulations

- Use a tiny pool and scale a deployment until addresses are exhausted.
- Create two pools, place workloads into each, and test whether traffic is blocked by pool membership alone.
- In dual-stack mode, test every policy decision twice: once with IPv4 and once with IPv6.
- Try service DNS, explicit IPv4 address, and explicit IPv6 address separately.
- Move a workload between namespaces and see whether pool selection follows labels, namespace, or default behavior.

### What This Should Prove

- IP exhaustion is a practical denial-of-service condition.
- IP pools are useful for organization and routing, but weak as the only security boundary.
- Dual-stack clusters double the number of paths you must test.
- If you cannot map an IP address back to namespace, pod, and pool quickly, incident response will be slow.

### Defensive Controls To Validate

- Use ResourceQuota and admission controls to limit pod creation per tenant.
- Keep tenant pools separate when exhaustion blast radius matters.
- Pair IP pool design with identity-based Cilium policy.
- In dual-stack clusters, require policy review for both IPv4 and IPv6.
- Monitor pool usage and alert before exhaustion.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

IPAM debugging is mostly about asking "who allocated this address, from which range, and for which node or workload?"

```bash
# Node and pod CIDR basics
kubectl get nodes -o wide
kubectl get nodes -o jsonpath='{range .items[*]}{.metadata.name}{" podCIDR="}{.spec.podCIDR}{" podCIDRs="}{.spec.podCIDRs}{"\n"}{end}'
kubectl get pods -A -o wide

# Cilium IPAM config
kubectl -n kube-system get cm cilium-config -o yaml | grep -E "ipam|cluster-pool|ipv4|ipv6|routing"
cilium config view | grep -E "ipam|cluster-pool|ipv4|ipv6"
kubectl get ciliumnodes -o wide
kubectl get ciliumnodes -o yaml | grep -E "name:|podCIDRs|ipam|pool|cidrs"

# Apply chapter examples
kubectl apply -f cilium-up-and-running/chapters/chapter04/namespaces.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter04/echo-deployment.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter04/echo-service-dualstack.yaml
kubectl get svc echo -o yaml | grep -E "ipFamily|clusterIP|clusterIPs"
kubectl get endpointslices -l kubernetes.io/service-name=echo -o wide

# Multi-pool objects, when that mode is enabled
kubectl apply -f cilium-up-and-running/chapters/chapter04/acme-pool.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter04/foobar-pool.yaml
kubectl get ciliumpodippools
kubectl describe ciliumpodippool acme

# Force yourself to check address families explicitly
kubectl run netshoot -it --rm --image nicolaka/netshoot -- bash
getent hosts echo
curl -g -6 -svm2 http://[IPv6_ADDRESS]
curl -4 -svm2 http://IPv4_ADDRESS
```

Memory targets:

- `kubectl get nodes -o jsonpath=...podCIDR...` shows node allocations.
- `kubectl get ciliumnodes` is Cilium's node/IPAM view.
- `kubectl get endpointslices` is better than old `kubectl get endpoints`.
- In dual-stack, test `curl -4` and `curl -6` separately.
