# Chapter 13 Review: Layer 7 and FQDN Policy

This chapter is about moving beyond IPs and ports. Cilium can make decisions using HTTP request data, DNS queries, fully qualified domain names, and in advanced cases TLS interception.

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

L3/L4 policy answers:

```text
Can this identity talk to that identity or IP on this port?
```

L7 policy can answer:

```text
Can this identity make this HTTP method/path request?
Can this identity resolve this DNS name?
Can this identity reach this FQDN-derived destination?
```

That is much closer to application intent, but it comes with proxying, caching, certificate, and performance considerations.

## Files To Revisit

- `webserver.yaml`: base workload.
- `webserver-8080-from-endpoints.yaml`: L3/L4 baseline.
- `webserver-http-rule.yaml`: HTTP-aware policy.
- `http-egress-policy.yaml`: outbound HTTP controls.
- `dns-policy.yaml`: DNS query policy.
- `fqdn-policy.yaml`: FQDN-based egress.
- `cilium-io-only.yaml`: restricted external destination example.
- `tls/kind.yaml`: TLS lab cluster.
- `tls/cilium.yaml`: Cilium config for TLS example.
- `tls/policy.yaml`: TLS-aware policy.
- `tls/cilium-io-cert.yaml`, `internal-ca.yaml`, `internal-ca-bundle.yaml`, `public-ca-bundle.yaml`: certificate and trust examples.
- `tls/test-pod.yaml`: client for TLS tests.

## Deep-Dive Notes

### HTTP Policy

HTTP policy allows or denies based on fields such as method and path.

Example intent:

```text
frontend may GET /public
frontend may not POST /admin
```

This is more expressive than "frontend may connect to port 8080." But it only works when traffic is visible to the L7 proxy and matches the protocol Cilium expects.

### Envoy Datapath

When L7 policy is involved, Envoy becomes part of the request path.

Implications:

- More application context.
- More policy precision.
- More moving parts.
- Different performance profile.
- Proxy logs and Cilium flow logs both become useful.

### DNS Policy

DNS policy controls which DNS queries a workload can make.

This is not the same as controlling every future connection. It controls name lookup. If a workload can use a hard-coded IP, DNS policy alone may not stop it.

### FQDN Policy

FQDN policy lets you express egress intent by name. Cilium observes DNS responses and associates returned IPs with allowed names.

Important caveats:

- DNS answers change.
- TTLs matter.
- CDNs return shared and changing IPs.
- Direct IP access may behave differently depending on policy and cached identities.

### CDN Reality

CDNs make FQDN policy harder because many names can share infrastructure.

Questions:

- Does the returned IP host only the service you intend?
- Does the IP change frequently?
- Are you allowing a domain pattern that is too broad?
- Could another hostname on the same CDN become reachable?

### TLS Interception

TLS interception lets policy inspect HTTPS traffic, but it changes trust.

It requires:

- Certificates.
- CA bundles.
- Secret management.
- Workload trust changes.
- Clear operational ownership.

Use it carefully. It is powerful, but it can become a sensitive inspection point.

## Specific Experiments

### 1. HTTP Method And Path

Use `webserver-http-rule.yaml`.

Try:

- `GET /`
- `POST /`
- `GET /admin`
- `GET /admin/`
- URL-encoded paths if your backend responds

Observe:

- HTTP response code.
- Hubble L7 verdict.
- Difference between network failure and HTTP denial.

Expected learning:

- L7 policy is exact enough that path and method details matter.

### 2. Egress HTTP Policy

Use `http-egress-policy.yaml`.

Test:

- Allowed host/path.
- Same IP with different Host header.
- Different method.
- Direct IP request.

Security point:

- HTTP policy depends on the request Cilium/Envoy sees, including headers and protocol interpretation.

### 3. DNS Policy

Use `dns-policy.yaml`.

Try resolving:

- Allowed name.
- Disallowed name.
- Subdomain of allowed name.
- Similar typo domain.

Expected learning:

- Exact names and wildcard patterns matter.
- DNS policy is a control point, not a complete egress strategy by itself.

### 4. FQDN Cache Behavior

Use `fqdn-policy.yaml` or `cilium-io-only.yaml`.

Test:

- Resolve allowed name.
- Connect to returned IP.
- Wait for TTL or flush/restart client.
- Resolve a disallowed name.

Observe:

- Which IPs Cilium learned.
- Whether direct IP access works after DNS observation.
- How long access persists.

### 5. TLS Trust Breakage

In the `tls/` lab, intentionally mismatch trust:

- Wrong CA bundle.
- Missing certificate.
- Wrong hostname.
- Expired-looking or invalid cert material in a lab.

Observe:

- Client TLS error.
- Cilium/Envoy behavior.
- Policy verdict.

Expected learning:

- TLS policy failures can come from policy, proxying, or certificate trust.

## Defensive Labs

### Egress Bypass Attempts

From a test pod, attempt:

- Direct IP instead of DNS.
- Alternate hostname pointing to same IP.
- Different HTTP method.
- Encoded path.
- Different port.
- External DNS server.

Then decide which control blocks each attempt:

- DNS policy.
- FQDN policy.
- HTTP policy.
- L3/L4 egress policy.

### Unsafe GET Check

Allow only `GET` to a path, then ask:

- Does the application perform state-changing actions via GET?
- Are query parameters sensitive?
- Does path matching include all dangerous variants?

Policy cannot save a broken application contract.

### Lookalike Domain Drill

In a private lab DNS zone, create names like:

- `api.example.test`
- `api-example.test`
- `example.test.evil.test`

Test your FQDN policy patterns.

Expected learning:

- Domain pattern mistakes are easy and security-relevant.

### TLS Interception Ownership Review

List who can:

- Read TLS secrets.
- Modify Cilium TLS policy.
- Inject CA bundles into pods.
- Change DNS/FQDN policy.

Security point:

- TLS interception is a privileged capability and should be governed like one.

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- Why DNS policy and FQDN policy solve different parts of egress control.
- How Cilium uses DNS answers for FQDN enforcement.
- Why CDNs complicate name-based security.
- What changes when HTTP policy sends traffic through Envoy.
- Why TLS interception requires careful trust and secret management.

## Red-Team Lens: L7 Evasion, DNS Tricks, And TLS Trust Abuse

Layer 7 and FQDN policy give you sharper controls, but they also create sharper edge cases. Red-team testing here should focus on protocol interpretation, name resolution, cached identities, and trust injection.

### Attacker Stories

Scenario 1: direct-IP egress.

The defender allows or blocks DNS names, but the lab client connects directly to an IP address. The expected result depends on the exact Cilium policy, observed DNS responses, and cache state; this is a validation test for name-based egress assumptions.

Scenario 2: alternate name to same infrastructure.

The attacker uses a different hostname that resolves to shared CDN infrastructure or the same backend IP range.

Scenario 3: HTTP path confusion.

The policy allows one path, but the attacker tries encoded paths, case variants, trailing slashes, query strings, or unsafe methods.

Scenario 4: DNS resolver bypass.

The attacker tries to use an external DNS server instead of cluster DNS.

Scenario 5: CA trust abuse.

TLS interception requires injecting or trusting a CA. If that CA or secret is abused, it becomes a powerful interception capability.

### Lab-Only Simulations

- Resolve an allowed FQDN, record returned IPs, then test direct IP connections.
- Test alternate hostnames that point to the same lab endpoint.
- Try HTTP method/path variants against `webserver-http-rule.yaml`.
- Attempt DNS queries to cluster DNS and to an external resolver.
- Rotate or remove the TLS interception CA and observe failure modes.

### What This Should Prove

- DNS policy does not equal complete egress policy.
- FQDN policy depends on DNS observation and cache behavior.
- CDN-backed destinations can make name-based authorization imprecise.
- HTTP policy must match how the app actually interprets paths.
- TLS interception creates a sensitive trust root that must be governed.

### Defensive Controls To Validate

- Combine DNS/FQDN policy with L3/L4 egress restrictions.
- Block or control external DNS resolvers.
- Avoid broad wildcards unless you have a clear business reason.
- Test path canonicalization against the real backend.
- Restrict access to TLS interception secrets and CA-bundle injection mechanisms.

## Version-Specific Advisory Check

Use this section as a version-specific checklist for DNS, FQDN, HTTP, and TLS behavior. Verify each advisory against your Cilium version before treating it as current risk.

- `GHSA-9m5p-c77c-f9j7`: in affected versions, a crafted DNS response sent to workloads from outside the cluster could crash Cilium agents when Cilium is configured to proxy DNS traffic. This matters for DNS-policy-heavy designs because agent disruption can affect new DNS-dependent connections and delay configuration changes.
- `GHSA-xg58-75qf-9r67`: L7 enforcement may not occur in affected versions when wildcarded port ranges and specific L7 policy overlap. This maps directly to HTTP policy labs: broad L4 allows can undermine L7 intent in affected versions.
- `GHSA-38pp-6gcp-rqvm`: misconfigured `toGroups` AWS security group references could lead to broader egress than intended in affected versions. This is cloud-specific, but it belongs near FQDN/egress thinking because the lesson is the same: derived egress destinations must be validated.
- `CVE-2024-37307` / related `cilium-bugtool --envoy-dump` issue: debug archives could include sensitive Envoy/TLS inspection material in affected versions. If you use TLS inspection, Ingress TLS termination, Gateway TLS termination, or Kafka API-key filtering, debug bundles are sensitive artifacts.

Practical lab check:

- Test DNS policy behavior under normal and failed DNS-proxy conditions.
- Avoid broad L4 ranges around ports with L7 policy.
- Validate cloud-derived egress targets exist and resolve to the intended CIDRs.
- Treat Cilium sysdumps and bugtool output as secrets when Envoy/TLS features are enabled.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

L7 and FQDN drills are about separating DNS lookup, IP connection, HTTP method/path, and TLS trust.

```bash
# HTTP L7 policy
kubectl apply -f cilium-up-and-running/chapters/chapter13/webserver.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter13/webserver-8080-from-endpoints.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter13/webserver-http-rule.yaml
kubectl run test -it --rm --image nicolaka/netshoot -- bash
curl -svm2 http://webserver/
curl -svm2 -X POST http://webserver/
curl -svm2 http://webserver/admin
hubble observe --protocol http
hubble observe --verdict DROPPED

# DNS policy
kubectl apply -f cilium-up-and-running/chapters/chapter13/dns-policy.yaml
kubectl exec -it POD_NAME -- sh
dig cilium.io
dig example.com
nslookup cilium.io
hubble observe --protocol dns

# FQDN policy
kubectl apply -f cilium-up-and-running/chapters/chapter13/fqdn-policy.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter13/cilium-io-only.yaml
kubectl exec -it POD_NAME -- sh
curl -svm3 https://cilium.io
curl -svm3 https://example.com
dig cilium.io +short
curl -svm3 https://RESOLVED_IP

# TLS lab
kubectl apply -f cilium-up-and-running/chapters/chapter13/tls/test-pod.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter13/tls/policy.yaml
kubectl get secrets,configmaps
kubectl exec -it test-pod -- sh
openssl s_client -connect cilium.io:443 -servername cilium.io
```

Memory targets:

- `hubble observe --protocol dns` proves DNS visibility.
- `hubble observe --protocol http` proves L7 visibility.
- `dig NAME +short` gives you the IPs behind FQDN policy.
- Test DNS name and direct IP separately.
