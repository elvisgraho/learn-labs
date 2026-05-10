# Chapter 7 Review: Ingress and Gateway API

This chapter moves from basic service reachability to application-aware entry points. You are no longer just asking "can traffic reach a pod?" You are asking "which hostname, path, header, TLS listener, or gRPC route should handle this request?"

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

Cilium can use Envoy to implement north-south traffic management through Ingress and Gateway API.

Ingress is familiar and widely supported, but limited. Gateway API is more expressive and models real platform ownership better:

- Platform team owns GatewayClass and Gateways.
- Application teams own Routes.
- Policies control which Routes may attach where.

This separation matters because external traffic routing is both an app concern and a security boundary.

## Files To Revisit

- `ingress/kind.yaml`: lab substrate.
- `ingress/cilium-ingress-values.yaml`: Cilium Ingress enablement.
- `ingress/basic-ingress.yaml`: simplest Ingress routing.
- `ingress/tls-ingress.yaml`: TLS termination.
- `ingress/pool.yaml` and `ingress/l2policy.yaml`: external IP support.
- `ingress/bookinfo.yaml`: realistic sample app.
- `gateway/cilium-gatewayapi-values.yaml`: Gateway API enablement.
- `gateway/basic-gateway.yaml` and `gateway/basic-http-route.yaml`: core Gateway API objects.
- `gateway/tls-gateway.yaml` and `gateway/https-route.yaml`: HTTPS/TLS behavior.
- `gateway/load-balancing-http-route.yaml`: weighted backend routing.
- `gateway/request-header-modifier.yaml`, `response-header-modifier-http-route.yaml`, `echo-header-http-route*.yaml`: header modification.
- `gateway/redirect-route.yaml`: redirects.
- `gateway/grpc-route.yaml` and `demo.proto`: gRPC routing.
- `gateway/gamma-route.yaml` and `gamma-manifest.yaml`: east-west routing with GAMMA.

## Deep-Dive Notes

### Ingress Versus Gateway API

Ingress is compact:

```text
Ingress -> host/path -> Service
```

Gateway API is more structured:

```text
GatewayClass -> Gateway -> Listener -> Route -> BackendRef
```

That extra structure buys you cleaner ownership, multiple protocols, route attachment controls, better status, and richer traffic management.

### TLS Termination

When TLS terminates at the Cilium-managed proxy, plaintext exists after that point inside the cluster path.

Ask:

- Where is the certificate stored?
- Who can read the Secret?
- Is traffic from Gateway to backend encrypted?
- Does the backend trust headers added by the proxy?

### Weighted Routing

Weighted routing is useful for:

- Canary deployments.
- Gradual rollouts.
- Fast rollback.
- Testing a new backend with low traffic.

But it is probabilistic. Small request counts may not match exact percentages.

### Header Modification

Header modification is deceptively powerful. It can add useful headers like request IDs, but it can also create security problems if apps trust headers such as:

- `X-Forwarded-For`
- `X-Forwarded-Proto`
- `X-User`
- `X-Role`
- `X-Original-URI`

## Specific Experiments

### 1. Hostname Routing

Create two HTTPRoutes with different hostnames pointing to different services.

Test:

- Correct Host header.
- Missing Host header.
- Unexpected Host header.
- Similar hostname typo.

Expected learning:

- Hostname routing is only as strict as the Route match.
- Default backends or catch-all routes can accidentally expose services.

### 2. TLS Failure Modes

With the TLS Gateway or Ingress files, intentionally break:

- Secret name.
- Hostname.
- Certificate/key pairing.
- Listener port.

Observe:

- Gateway or Ingress status.
- Cilium/Envoy logs.
- Client error.

Expected learning:

- TLS failures can appear at configuration time or request time.
- Status fields are often faster than guessing from `curl`.

### 3. Weighted Backend Shift

Use `load-balancing-http-route.yaml`.

Try weights:

- 100/0
- 99/1
- 50/50
- 0/100

Generate enough requests to see distribution. Then kill one backend.

Expected learning:

- Weights guide distribution; health still matters.
- Small samples lie.

### 4. Header Modifier Probe

Add a request header in the Gateway route and make the echo server return it.

Then try:

- Client sends the same header.
- Route overwrites the header.
- Route appends a second value if supported.

Security point:

- Decide whether the proxy or the client is authoritative for each header.

### 5. gRPC Routing

Use `grpc-route.yaml` and `demo.proto`.

Compare:

- HTTPRoute behavior.
- GRPCRoute behavior.
- Hubble flow visibility.
- Error messages for wrong service/method.

## Defensive Labs

### Host Header Confusion

Send traffic with unexpected `Host` values. Look for any route that accepts too broadly.

Defensive goal:

- Sensitive services should not be reachable through catch-all hostnames.

### Route Attachment Boundary

Create a route in a different namespace and attempt to attach it to a Gateway.

Ask:

- Is cross-namespace attachment allowed?
- Is it intended?
- Could an app team publish a route through a shared public Gateway?

### Header Trust Audit

List all headers added or modified at the Gateway. For each, ask:

- Does the backend use this for auth?
- Can the client spoof it?
- Does the proxy overwrite spoofed values?

### TLS Secret Access Review

Identify who can read or update TLS Secrets used by Gateways.

Security point:

- Anyone who can replace the cert or key can affect external trust.

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- Why Gateway API is a better ownership model than basic Ingress.
- Where TLS terminates and what that implies.
- How weighted routing helps rollout safety.
- Why header modification is security-sensitive.
- How external routing interacts with backend network policy.

## Red-Team Lens: Gateway Abuse, Header Trust, And TLS Mistakes

Ingress and Gateway API sit at a natural attack boundary: they translate untrusted external requests into internal service traffic. Most adversarial testing here should focus on routing ambiguity, header trust, TLS handling, and route ownership.

### Attacker Stories

Scenario 1: host-header confusion.

The attacker sends requests with unexpected `Host` values hoping to hit a default route, wildcard route, or backend that was not meant to be public.

Scenario 2: route attachment abuse.

An app team or compromised namespace creates an HTTPRoute and attaches it to a shared public Gateway, exposing a service without platform approval.

Scenario 3: trusted-header spoofing.

The backend trusts `X-Forwarded-For`, `X-User`, `X-Role`, or similar headers. The attacker sends those headers directly and hopes the Gateway passes them through.

Scenario 4: TLS downgrade by architecture.

TLS terminates at the Gateway, but backend teams assume traffic remains encrypted all the way to the pod.

### Lab-Only Simulations

- Send requests with valid host, invalid host, missing host, and wildcard-like hostnames.
- Attempt to attach a Route from another namespace to the shared Gateway.
- Send spoofed `X-Forwarded-*` and auth-looking headers and inspect what the backend receives.
- Use weighted routing to send a small percentage to a "canary" backend and verify no sensitive routes leak there.
- Break TLS secret references and verify status surfaces the failure quickly.

### What This Should Prove

- Gateway API improves ownership, but only if attachment rules are strict.
- Header modification can accidentally create an auth bypass if apps trust proxy-supplied values without provenance.
- TLS termination location must be explicit in architecture and threat models.
- A catch-all route is convenient and risky.

### Defensive Controls To Validate

- Restrict cross-namespace route attachment.
- Avoid wildcard hostnames for sensitive services.
- Overwrite, do not append, security-sensitive forwarding headers at the Gateway.
- Require explicit approval labels for public Routes.
- Keep backend Cilium policy even when Gateway routing looks correct.

## Version-Specific Advisory Check

Use this section as a version-specific checklist. Before relying on any item, verify the advisory against the exact Cilium version you run and convert it into a regression test where applicable.

- `GHSA-hxv8-4j4r-cqgv` / `CVE-2026-33726`: Cilium L7 proxy may bypass Kubernetes NetworkPolicy for same-node traffic under a specific configuration: traffic from pods to L7 Services with a local backend on the same node, Per-Endpoint Routing enabled, and BPF Host Routing disabled. This matters when testing Gateway/GAMMA/L7 behavior because same-node placement can change the security result in affected versions.
- `GHSA-24qp-4xx8-3jvj`: east-west traffic was not subject to egress policy enforcement for requests via Gateway API load balancers in affected versions when Gateway API Ingress, LB-IPAM or BGP, and namespace egress policies were combined.
- `GHSA-vwf8-q6fw-4wcm`: Gateway resources continued to establish sessions using revoked ReferenceGrants in affected versions. This reinforces why route attachment and cross-namespace grants should be tested after revocation, not only at creation time.
- `GHSA-qcm3-7879-xcww`: Gateway API route matching order contradicted the specification in affected versions. This reinforces testing overlapping host/path routes rather than trusting your intended order.

Practical lab check:

- Test Gateway routes from same-node and cross-node clients.
- Test route attachment before and after ReferenceGrant removal.
- Test overlapping routes with explicit expected winners.
- Keep Cilium versions current before relying on fine-grained Gateway/L7 policy behavior.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

Gateway API muscle memory is about moving between GatewayClass, Gateway, Route, Service, and backend pods.

```bash
# Confirm Gateway API CRDs and Cilium support
kubectl get crd | grep gateway.networking.k8s.io
kubectl get gatewayclass
kubectl get gateway -A
kubectl get httproute -A
kubectl get grpcroute -A
kubectl get referencegrant -A

# Basic Gateway route
kubectl apply -f cilium-up-and-running/chapters/chapter07/gateway/basic-gateway.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter07/gateway/echo-servers.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter07/gateway/basic-http-route.yaml
kubectl get gateway,httproute,svc,pod -o wide
kubectl describe gateway my-gateway
kubectl describe httproute

# Get the Gateway address and test Host/path routing
kubectl get gateway my-gateway -o jsonpath='{.status.addresses[0].value}{"\n"}'
curl -svm3 -H 'Host: example.cilium.rocks' http://GATEWAY_IP/
curl -svm3 -H 'Host: wrong.example' http://GATEWAY_IP/

# Header and redirect filters
kubectl apply -f cilium-up-and-running/chapters/chapter07/gateway/request-header-modifier.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter07/gateway/redirect-route.yaml
kubectl describe httproute

# TLS route/Gateway tests
kubectl apply -f cilium-up-and-running/chapters/chapter07/gateway/tls-gateway.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter07/gateway/https-route.yaml
kubectl get secret
kubectl describe gateway tls-gateway
curl -k -svm3 https://GATEWAY_IP/

# Hubble view
hubble observe --protocol http
hubble observe --to-namespace default
```

Memory targets:

- `kubectl describe gateway` tells you listener and attachment status.
- `kubectl describe httproute` tells you whether the route attached.
- Always test correct Host and wrong Host.
- `ReferenceGrant` is the cross-namespace permission object to remember.
