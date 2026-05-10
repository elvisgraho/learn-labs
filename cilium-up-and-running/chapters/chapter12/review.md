# Chapter 12 Review: Network Policy

This chapter is the main security-policy foundation of the book. It explains how Cilium decides which workloads can talk to which other workloads, ports, CIDRs, entities, and services.

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

Cilium policy is identity-centric. Traditional firewalls often think in IP addresses. Cilium thinks in labels, identities, namespaces, entities, and selected endpoints.

The biggest mental shift:

```text
policy selects endpoints to protect
rules define what those endpoints may receive or send
identities, not pod names, drive decisions
```

By default, workloads are generally reachable. Once policy selects an endpoint for ingress or egress, that direction becomes restricted to what policy allows.

## Files To Revisit

- `webserver.yaml`: sample app with app and metrics ports.
- `webserver-8080-only.yaml`: restricts ingress to TCP 8080.
- `webserver-ingress-all.yaml`: broad ingress rule.
- `webserver-8080-from-endpoints.yaml`: source endpoint selector.
- `webserver-8080-serviceaccount.yaml`: service-account-oriented selection.
- `webserver-no-egress.yaml`: egress restriction.
- `clusterwide-metrics.yaml`: cluster-wide policy.
- `clusterwide-metrics-disabled-default-deny.yaml`: default-deny behavior nuance.
- `tocidr.yaml`: CIDR-based policy.
- `kube-api-deny.yaml`: deny rule example.
- `coredns.yaml`: DNS-related allowance.
- `invalid-policy.yaml`: useful for learning validation boundaries.

## Deep-Dive Notes

### Endpoint Selector

`endpointSelector` answers:

```text
Which endpoints does this policy apply to?
```

If you get this wrong, the whole policy is wrong. A policy can be perfectly written and still do nothing if it selects no endpoints.

### Ingress And Egress Are Separate

Ingress controls traffic entering the selected endpoint.

Egress controls traffic leaving the selected endpoint.

You can lock one direction without locking the other. That is useful, but it also creates common mistakes:

- App cannot be reached, but can still call out.
- App can be reached, but cannot resolve DNS.
- Metrics are blocked while app traffic works.

### Port Rules

`toPorts` limits allowed destination ports and protocols. In `webserver.yaml`, app traffic and metrics traffic use different ports. That makes it ideal for learning least privilege:

- App clients need app port.
- Monitoring needs metrics port.
- Random workloads need neither.

### Source Selection

`fromEndpoints` lets you allow based on source identity.

This is where label hygiene becomes security hygiene. If any pod can claim the label that policy trusts, the policy is weak.

### Default Deny

Default deny is not a single magic switch. In Cilium, policy enforcement begins when endpoints are selected by policy for a direction. Understanding that transition is critical.

The practical exercise:

- No policy: traffic flows.
- Ingress policy selects endpoint: ingress is restricted.
- Egress policy selects endpoint: egress is restricted.
- Add DNS allowance if egress needs names.

### Cluster-Wide Policy

Namespaced policy applies within a namespace. Cluster-wide policy can apply broadly across namespaces.

Use cluster-wide policy for shared security rules, but be cautious:

- A bad selector has a larger blast radius.
- Namespace assumptions must be explicit.
- Testing should include unrelated namespaces.

### Reserved Entities

Cilium has reserved entities and identities such as:

- `world`
- `cluster`
- `host`
- `kube-apiserver`

These let you write policies for conceptual sources or destinations, but you should understand exactly what each represents in your environment.

### Deny Rules

Deny rules are useful for emergency brakes and high-risk destinations. They can override broad allows.

Good use cases:

- Block ordinary workloads from kube-apiserver.
- Block egress to metadata endpoints.
- Block traffic to known dangerous CIDRs.

## Specific Experiments

### 1. App Port Versus Metrics Port

Apply `webserver-8080-only.yaml`.

Test:

- App service.
- Metrics service.
- Direct pod IP app port.
- Direct pod IP metrics port.

Expected learning:

- Service path and direct pod path should both hit endpoint policy.
- Metrics should require its own explicit allowance.

### 2. Source Identity Selection

Use `webserver-8080-from-endpoints.yaml`.

Try clients with:

- Correct label.
- Missing label.
- Extra label.
- Same label in another namespace.

Observe:

- Cilium identity.
- Hubble verdict.
- Whether namespace matters in the rule.

### 3. Egress Lockdown

Apply `webserver-no-egress.yaml`.

Test from the selected pod:

- DNS resolution.
- Cluster service access.
- External IP.
- kube-apiserver.

Then add only what is needed.

Expected learning:

- Egress lockdown often breaks DNS first.
- Useful policies usually need explicit DNS allowances.

### 4. Cluster-Wide Metrics Policy

Use `clusterwide-metrics.yaml`.

Try:

- Monitoring pod with correct identity.
- App pod trying metrics.
- Same monitoring labels in different namespace.
- New namespace not originally considered.

Expected learning:

- Cluster-wide policies are excellent for platform rules but dangerous when selectors are loose.

### 5. Deny Rule Override

Use `kube-api-deny.yaml`.

Create a broad allow and then deny kube-apiserver for selected workloads.

Observe:

- Which rule wins.
- Hubble denied verdict.
- Whether system components still function.

## Defensive Labs

### Lateral Movement Matrix

Create a table and test a compromised pod trying to reach:

- Web app port.
- Metrics port.
- DNS.
- kube-apiserver.
- Another namespace.
- External IP.
- Direct pod IP.

For each, record:

- Allowed or denied.
- Which policy caused the result.
- What Hubble showed.

### Label Spoofing

Create a pod with labels that match an allowed client.

Ask:

- Did policy allow it?
- Who can create pods with those labels?
- Should service accounts be used as an additional selector?
- Should admission control protect privileged labels?

### Metrics Protection

Metrics endpoints often expose sensitive operational details.

Build a policy where:

- App clients can reach app port.
- Only monitoring can reach metrics port.
- No one else can reach either.

### CIDR Boundary Test

Use `tocidr.yaml`.

Try:

- Allowed CIDR.
- Adjacent CIDR.
- DNS name resolving into allowed CIDR.
- Direct IP outside allowed CIDR.

Expected learning:

- CIDR policy is exact but can become brittle with dynamic destinations.

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- How an endpoint becomes policy-enforced.
- The difference between selecting protected endpoints and selecting allowed sources.
- Why DNS often needs explicit handling in egress policy.
- How deny rules interact with allow rules.
- Why policy selectors are security-critical.

## Red-Team Lens: Lateral Movement And Policy Bypass Thinking

Network policy is where red-team practice becomes most useful. The goal is not to "beat Cilium"; it is to find weak assumptions in selectors, namespaces, service accounts, and default-deny coverage.

### Attacker Stories

Scenario 1: label spoofing.

The attacker creates a pod with labels used by an allow rule. This is a Kubernetes RBAC/admission-control problem to test: Cilium enforces the labels and identities it is given.

Scenario 2: namespace ambiguity.

A policy allows a label from any namespace when the author intended only one namespace.

Scenario 3: metrics reconnaissance.

The app port is protected, but metrics are exposed and reveal versions, request paths, upstreams, or operational details.

Scenario 4: egress escape.

Ingress is locked down, but compromised workloads can still call DNS, external IPs, kube-apiserver, or cloud metadata.

Scenario 5: broad allow plus forgotten deny.

A broad allow policy remains in place and unintentionally reopens traffic.

### Lab-Only Simulations

- Create an unauthorized pod with allowed labels and test access.
- Repeat from the wrong namespace.
- Test app port and metrics port separately.
- Try direct pod IP, Service IP, and DNS name.
- Try kube-apiserver, DNS, and external egress from the selected workload.
- Add a targeted deny and confirm it overrides a broad allow.

### What This Should Prove

- Selectors are the policy attack surface.
- Metrics endpoints deserve first-class protection.
- Default-deny must cover both ingress and egress if you want real containment.
- Deny rules are useful emergency brakes but must be tested for collateral impact.
- Hubble denied flows are evidence; collect them intentionally.

### Defensive Controls To Validate

- Include namespace and service account constraints for sensitive paths.
- Protect trusted labels with admission control.
- Write separate policy for app traffic, metrics traffic, DNS, and kube-apiserver.
- Add regression tests for unauthorized clients.
- Review all policies that select the same endpoint to find accidental broad allows.

## Version-Specific Advisory Check

Use this section as a version-specific checklist for policy behavior. Verify each advisory against your Cilium version before treating it as current risk.

- `GHSA-xg58-75qf-9r67`: Layer 7 policy enforcement may not occur in affected versions when a broad L3/L4 allow policy selects a port range and a separate L7 allow policy selects a specific port inside that range. The practical lesson is to avoid assuming precise L7 rules always override broad port-range allows unless your version is patched and your tests prove it.
- `GHSA-3wwx-63fv-pfq6`: CIDR deny policies may not take effect when a more narrow CIDR allow is present in affected versions. The practical lesson is to test deny/allow precedence with concrete CIDRs, especially when using broad denies and narrower exceptions.
- `CVE-2023-39347`: an attacker with the ability to update pod labels could cause incorrect policy application in affected versions. This makes the label-spoofing lab more than theoretical: Kubernetes label mutation permissions and Cilium version matter.
- `GHSA-hxv8-4j4r-cqgv` / `CVE-2026-33726`: affected versions may not enforce ingress NetworkPolicies for pod traffic to L7 Services with a same-node local backend under specific routing settings. This is a reminder to test policy from same-node and cross-node clients.

Practical lab check:

- Do not mix broad port ranges and precise L7 rules without explicit tests.
- Test CIDR deny plus narrower allow combinations.
- Review who can create or update pod labels.
- Include same-node and cross-node policy tests in regression checks.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

Policy commands should become reflexes: select endpoint, apply policy, test allow, test deny, inspect Hubble.

```bash
# Deploy the target app
kubectl apply -f cilium-up-and-running/chapters/chapter12/webserver.yaml
kubectl get deploy,svc,pod -o wide --show-labels
kubectl get endpointslices -l kubernetes.io/service-name=webserver -o wide

# Run a client
kubectl run test -it --rm --image nicolaka/netshoot -- bash
curl -svm2 webserver
curl -svm2 webserver-metrics:9113/metrics

# Basic ingress policy
kubectl apply -f cilium-up-and-running/chapters/chapter12/webserver-8080-only.yaml
kubectl get cnp
kubectl describe cnp webserver
cilium endpoint list
hubble observe --to-pod default/webserver
hubble observe --verdict DROPPED

# Source identity policy
kubectl run allowed -it --rm --image nicolaka/netshoot --labels role=allowed -- bash
kubectl run denied -it --rm --image nicolaka/netshoot --labels role=denied -- bash
kubectl apply -f cilium-up-and-running/chapters/chapter12/webserver-8080-from-endpoints.yaml
kubectl get pods --show-labels

# Egress and entities
kubectl apply -f cilium-up-and-running/chapters/chapter12/webserver-no-egress.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter12/kube-api-deny.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter12/tocidr.yaml
kubectl get cnp,ccnp -A

# Policy cleanup
kubectl delete cnp --all
kubectl delete ccnp --all
```

Memory targets:

- `kubectl get pods --show-labels` is policy debugging oxygen.
- `kubectl describe cnp` shows the selected endpoints and rules.
- `cilium endpoint list` shows policy enforcement state.
- `hubble observe --verdict DROPPED` proves denials.
