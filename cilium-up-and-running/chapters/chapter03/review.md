# Chapter 3 Review: Getting Started with Cilium

This chapter is your first complete Cilium loop: create a Kubernetes cluster, install Cilium, deploy an app, secure it with policy, and observe the result with Hubble. Treat it as the baseline lab you can come back to whenever later chapters feel too abstract.

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

Cilium is not just "the thing that gives pods IP addresses." In this first hands-on chapter you see several roles at once:

- Cilium as the CNI that wires pods into the cluster network.
- Cilium as a kube-proxy replacement or service-aware datapath, depending on install settings.
- Cilium as a policy engine that uses labels and identities instead of static IPs.
- Cilium as an observability source through Hubble.

The important shift is from Kubernetes objects to Cilium's runtime view. Kubernetes has Pods, Services, Deployments, Labels, and NetworkPolicies. Cilium turns those into endpoints, identities, eBPF map entries, proxy rules, and flow records.

## Files To Revisit

- `kind.yaml`: the Kubernetes lab substrate.
- `helm-values.yaml`: the install-time Cilium configuration.
- `nginx-deployment.yaml`: the protected workload.
- `nginx-service.yaml`: service abstraction in front of the workload.
- `netshoot-client-pod.yaml`: a reusable client for connectivity tests.
- `policy.yaml`: basic Cilium network policy.
- `policy-with-l7.yaml`: HTTP-aware policy.
- `unauthorized-client.yaml`: a deliberately non-matching client.

## Deep-Dive Notes

### Installation Shape Matters

The book shows both Cilium CLI and Helm-style installation. The difference matters:

- CLI install is fast for labs and validates the environment nicely.
- Helm values make the operational contract explicit.
- Any feature you depend on later should be visible in values, GitOps config, or documented install flags.

When rereading this chapter, do not just ask "did Cilium install?" Ask:

- Which features were enabled?
- Was kube-proxy replacement enabled or left default?
- Was Hubble enabled at install time or afterward?
- Which values would you commit if this were a real cluster?

### Endpoint Identity Is The Big Concept

The app is selected by labels, and policy decisions are made using identities derived from labels. Pod names and IPs are incidental. This is the first place where Cilium starts to feel different from a traditional firewall.

Example mental model:

```text
pod labels -> Cilium identity -> policy decision -> datapath verdict
```

If two pods have the same security-relevant labels, Cilium may treat them as the same identity. That is powerful, but it means sloppy labels become a security problem.

### L7 Policy Changes The Enforcement Layer

`policy.yaml` is about network reachability. `policy-with-l7.yaml` goes further and cares about HTTP details such as method and path.

That means:

- TCP connection allowed does not imply HTTP request allowed.
- A denied L7 request can look different from a denied L3/L4 flow.
- Envoy becomes part of the datapath for this traffic.

## Specific Experiments

### 1. Label Drift Experiment

Change the labels on `nginx-deployment.yaml` so the policy no longer selects it.

Try these variations:

- Change only the Deployment labels.
- Change only the Pod template labels.
- Change the Service selector.
- Change the policy selector.

Observe:

- Does the Service still route to the pods?
- Does Cilium still enforce policy?
- Does Hubble show traffic as allowed because the workload is no longer selected?

This teaches the difference between Kubernetes service selection and Cilium policy selection.

### 2. Authorized Versus Unauthorized Clients

Use `netshoot-client-pod.yaml` and `unauthorized-client.yaml` as two identities.

Try:

- Give the unauthorized client the same label as the authorized client.
- Put the unauthorized client in another namespace.
- Add a namespace selector requirement to the policy.
- Remove a required label from the authorized client.

Expected learning:

- Labels are the security boundary.
- Namespaces can strengthen that boundary.
- If users can freely set labels, policy can be bypassed socially even if not technically.

### 3. Service IP Versus Pod IP

Access NGINX through:

- Service DNS name.
- ClusterIP.
- Pod IP directly.

Then apply policy and repeat.

What to look for:

- Cilium policy should protect the endpoint even if the client bypasses the Service.
- Service routing and endpoint policy are different layers.
- If direct Pod IP works before policy, that is normal; after policy, identity should matter.

### 4. L7 Path Control

Modify `policy-with-l7.yaml` to allow only one HTTP path.

Example changes to try:

```yaml
rules:
  http:
    - method: GET
      path: /
```

Then try:

- `GET /`
- `GET /anything`
- `POST /`
- lowercase or unusual paths if your backend handles them

Expected learning:

- L7 policy is precise, but only for traffic Cilium can parse.
- Your app's behavior still matters. If unsafe actions are exposed through allowed methods or paths, policy cannot fix the application design.

## Defensive Labs

### Label Spoofing Drill

Pretend an attacker can create a pod in the namespace. Can they add labels that match the policy's allowed client?

Defensive question:

- Which RBAC rules prevent ordinary users from creating pods with privileged labels?
- Should you use namespace selectors, service accounts, or admission control to harden this?

### Mini Incident Investigation

Generate one allowed request and one denied request. Use Hubble to answer:

- Source pod and namespace.
- Destination pod and namespace.
- Source identity labels.
- Destination identity labels.
- Verdict.
- L4 port.
- L7 method/path if visible.

Write the answer as if you were sending it to an incident channel.

### Default-Deny Hardening

Start with no policy, then build toward:

- Deny all ingress to the app.
- Allow only the intended client.
- Allow only the intended port.
- Add L7 restriction for only the intended HTTP path.

The goal is to feel how policy gets safer as selectors become more intentional.

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- Why Cilium identities are more stable than pod IPs.
- How a Kubernetes Service differs from Cilium policy enforcement.
- Why Hubble is useful for proving policy behavior.
- What changes when traffic is subject to L7 policy.

## Red-Team Lens: First Foothold And Policy Proof

This chapter is a good place to practice the smallest red-team loop in a cluster you own: get a low-privilege pod, discover reachable services, attempt movement, then prove which controls stop you.

### Attacker Story

Assume an attacker can run a pod in the `default` namespace but has no Kubernetes admin privileges. Their goals are:

- Discover services.
- Reach the NGINX app.
- Reach the app by direct pod IP.
- Impersonate an authorized client by copying labels.
- Find whether L7 policy blocks dangerous HTTP paths.

This is realistic because many cluster incidents begin with "some workload can run code" rather than "the attacker already owns the control plane."

### Lab-Only Simulations

Create an unauthorized client pod and test these attempts:

- Service discovery: query Kubernetes DNS for obvious service names.
- Direct service access: call the NGINX Service DNS name.
- Direct endpoint access: call the backing pod IP.
- Label impersonation: add the same labels as the authorized client.
- HTTP probing: try allowed path, disallowed path, wrong method, and weird path variants.

Do this only inside your lab cluster. The purpose is to validate your own controls, not to scan other people's clusters.

### What This Should Prove

- If direct pod IP works when service access is blocked, your policy is not selecting the endpoint you think it is.
- If label impersonation works, the problem may be Kubernetes RBAC or admission control, not Cilium.
- If L7 policy allows unexpected paths, your path matching is too broad or your app exposes unsafe behavior on allowed routes.
- If Hubble does not show useful evidence, observability is not ready for incident response.

### Defensive Controls To Validate

- Use namespace selectors and service account selectors where labels alone are too easy to spoof.
- Protect privileged labels with admission control.
- Start important namespaces from default-deny.
- Keep a known unauthorized client manifest for regression tests.
- Record Hubble evidence for both allow and deny cases.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

Type these by hand until the shape sticks. Change names, labels, and namespaces as you go.

```bash
# Cluster and Cilium health
kubectl get nodes -o wide
kubectl -n kube-system get pods -l k8s-app=cilium -o wide
cilium status
cilium status --verbose
cilium connectivity test

# Install or re-apply the sample app
kubectl apply -f cilium-up-and-running/chapters/chapter03/nginx-deployment.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter03/nginx-service.yaml
kubectl get deploy,svc,pod -o wide
kubectl get endpointslices -l kubernetes.io/service-name=nginx

# Run a temporary client
kubectl run netshoot -it --rm --image nicolaka/netshoot -- bash
curl -svm2 nginx
curl -svm2 nginx.default.svc.cluster.local

# Compare authorized and unauthorized clients
kubectl apply -f cilium-up-and-running/chapters/chapter03/unauthorized-client.yaml
kubectl get pods --show-labels
kubectl apply -f cilium-up-and-running/chapters/chapter03/policy.yaml
kubectl describe cnp

# L7 policy and Hubble
kubectl apply -f cilium-up-and-running/chapters/chapter03/policy-with-l7.yaml
hubble observe --from-pod default/netshoot
hubble observe --verdict DROPPED
hubble observe --protocol http

# Cleanup
kubectl delete -f cilium-up-and-running/chapters/chapter03/policy-with-l7.yaml --ignore-not-found
kubectl delete -f cilium-up-and-running/chapters/chapter03/policy.yaml --ignore-not-found
```

Memory targets:

- `kubectl get pods -o wide` tells you placement and IPs.
- `kubectl get endpointslices` tells you which pods back a Service.
- `kubectl describe cnp` is your first stop for Cilium policy shape.
- `hubble observe --verdict DROPPED` is the fastest denied-flow view.
