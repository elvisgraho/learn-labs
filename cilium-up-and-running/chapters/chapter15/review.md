# Chapter 15 Review: Observability with Hubble

This chapter is about seeing what the network is actually doing. Hubble lets you inspect flows, identities, verdicts, DNS, HTTP metadata, exported logs, metrics, and UI views.

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

Hubble connects policy intent to runtime behavior.

Instead of asking only:

```text
Did my YAML apply?
```

ask:

```text
What traffic happened?
Who initiated it?
Which identity did Cilium assign?
Was it allowed or denied?
Which policy or protocol context explains it?
```

Good Cilium troubleshooting is often "change one thing, observe one thing."

## Files To Revisit

- `kind.yaml`: lab cluster.
- `gcp-microservices-demo.yaml`: realistic multi-service traffic.
- `deny-all-ingress.yaml`: generates denied flows.
- `dns-visibility.yaml`: DNS-aware visibility.
- `http-visibility.yaml`: HTTP-aware visibility.

## Deep-Dive Notes

### Hubble Architecture

Hubble observes flows from Cilium agents. Hubble Relay aggregates flow data across nodes so you can query the cluster view.

Useful layers:

- Cilium agent: node-local source of flow events.
- Hubble Relay: aggregation.
- Hubble CLI: investigation.
- Hubble UI: visual exploration.
- Metrics/exporter: long-term dashboards and alerting.

### Flow Fields That Matter

For investigations, train yourself to look for:

- Source namespace and pod.
- Destination namespace and pod.
- Source and destination identities.
- Verdict.
- Drop reason.
- L4 ports.
- DNS query.
- HTTP method/path/status if L7 visibility is enabled.

### JSON Output

Table output is good for humans. JSON output is better for filtering and incident notes.

Practice filtering by:

- `verdict`
- `source.namespace`
- `destination.namespace`
- `l4`
- `dns`
- `http`

### L7 Visibility

Hubble can show DNS and HTTP context when Cilium is configured to observe or proxy that traffic.

This is incredibly useful, but it can expose sensitive data:

- URLs.
- Query strings.
- Hostnames.
- Headers depending on config.

### Redaction

Redaction trades forensic detail for privacy and safety. You need to decide which fields are too sensitive to export.

Redaction should be tested before an incident, not invented during one.

### Metrics

Metrics turn individual flow observations into trends:

- Drop spikes.
- DNS error patterns.
- HTTP status changes.
- Policy denial increases.
- Flow volume changes.

## Specific Experiments

### 1. Denied Flow Investigation

Apply `deny-all-ingress.yaml`.

Generate a blocked request and use Hubble to identify:

- Source.
- Destination.
- Verdict.
- Drop reason.
- Destination port.

Expected learning:

- A denied flow is useful evidence, not just an error.

### 2. DNS Visibility

Apply `dns-visibility.yaml`.

Generate DNS queries:

- Normal service lookup.
- External domain.
- Nonexistent domain.
- Repeated random-looking names.

Observe:

- Query names.
- Response codes.
- Source workload.

Security point:

- DNS visibility is excellent for detecting suspicious egress behavior.

### 3. HTTP Visibility

Apply `http-visibility.yaml`.

Generate:

- Successful request.
- 404 path.
- POST if app supports it.
- Repeated failing request.

Observe:

- Method.
- Path.
- Status.
- Source and destination.

### 4. JSON Incident Note

Export a few flows as JSON and write a short incident note:

```text
At time X, pod A in namespace B attempted to connect to service C on port D.
Cilium denied the flow because ...
```

Expected learning:

- Structured flow data can become operational evidence.

### 5. Redaction Before And After

Enable redaction and compare flow outputs.

Ask:

- Which fields disappeared?
- Would incident response still have enough context?
- Did sensitive values stop leaving the cluster?

## Defensive Labs

### Exfiltration Detection Drill

From a pod, generate traffic to unexpected external destinations.

Use Hubble to identify:

- DNS lookup.
- Destination IP.
- Source identity.
- Verdict.
- Volume if metrics are available.

Then add policy and prove the traffic is blocked.

### Baseline-To-Policy Workflow

Observe normal traffic for the demo app. Build a draft allowlist from observed flows.

Then ask:

- What traffic is startup-only?
- What traffic is user-path dependent?
- What traffic is suspicious or unnecessary?
- What would break if you enforced the allowlist?

### Sensitive Data Review

Look at HTTP and DNS visibility outputs.

Ask:

- Are query strings visible?
- Are internal hostnames sensitive?
- Should these logs leave the cluster?
- What should be redacted?

### Drop Spike Alert Idea

Create a scenario that produces many denied flows.

Think through an alert:

- Drop rate threshold.
- Namespace filter.
- Destination filter.
- Exclusions for known tests.

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- How Hubble helps prove policy behavior.
- What fields matter in a flow event.
- Why JSON output is useful for real investigations.
- Why L7 visibility is powerful but sensitive.
- How metrics complement flow-by-flow inspection.

## Red-Team Lens: Detection Engineering With Hubble

Hubble is where red-team exercises become measurable. For every attack simulation, ask whether Hubble gives you enough evidence to detect, triage, and explain it.

### Attacker Stories

Scenario 1: service discovery.

The attacker performs DNS lookups and connection attempts to find services.

Scenario 2: denied-flow noise.

The attacker probes many destinations, creating drops that defenders may ignore as background noise.

Scenario 3: allowed exfiltration.

The attacker uses an allowed path, so there are no drops. Detection must rely on unusual destination, volume, DNS name, or HTTP behavior.

Scenario 4: observability data leakage.

Hubble exports sensitive DNS names, URLs, or internal identities to a logging system with broad access.

### Lab-Only Simulations

- Generate repeated denied flows and build a Hubble query that isolates them.
- Generate allowed but suspicious egress and compare it with normal app traffic.
- Produce random-looking DNS names and watch DNS visibility.
- Enable HTTP visibility and inspect whether query strings or sensitive paths appear.
- Turn on redaction and verify incident usefulness remains acceptable.

### What This Should Prove

- Denied traffic is easy to detect; suspicious allowed traffic is harder.
- DNS behavior is often a strong early signal.
- Flow volume and destination novelty matter.
- Observability itself can leak sensitive information.

### Defensive Controls To Validate

- Build alerts for denied-flow spikes by namespace.
- Build alerts for new external destinations from sensitive namespaces.
- Track DNS NXDOMAIN bursts and random-looking names.
- Redact fields that should not leave the cluster.
- Keep example incident notes tied to real Hubble JSON fields.

## Version-Specific Advisory Check

Use this section as a version-specific checklist for Hubble and observability-data handling.

- `GHSA-h78m-j95m-5356`: Hubble UI had an insecure default CORS header in affected versions. A user with access to an affected Hubble UI instance could leak cluster metadata if they visited a malicious page. Treat Hubble UI as sensitive, not a harmless dashboard.
- `GHSA-gj49-89wh-h4gj`: Cilium sysdump or bugtool output could include WireGuard private keys in affected versions. This belongs in observability practice because debug bundles often get attached to tickets or shared externally.
- `CVE-2024-37307`: `cilium-bugtool --envoy-dump` could expose sensitive Envoy/TLS-related material in affected versions, including cert/key material or policy-related secrets.
- `GHSA-9m5p-c77c-f9j7`: DNS proxy DoS can affect DNS-policy-dependent workloads and can delay application of changes on impacted agents. Hubble and metrics should help you detect the agent/DNS disruption pattern.

Practical lab check:

- Restrict Hubble UI access and verify CORS behavior on your deployed version.
- Redact or protect flow logs that contain internal names, URLs, or identities.
- Treat sysdumps and bugtool archives as sensitive by default.
- Alert on Cilium agent restarts, DNS proxy failures, and sudden Hubble flow gaps.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

Hubble commands should become your first instinct after every policy, service, or routing change.

```bash
# Hubble health and port-forwarding
cilium hubble enable
cilium hubble port-forward
hubble status
kubectl -n kube-system get pods -l k8s-app=hubble-relay -o wide
kubectl -n kube-system get svc hubble-relay hubble-ui

# Basic flow views
hubble observe
hubble observe --follow
hubble observe --last 20
hubble observe --verdict DROPPED
hubble observe --verdict FORWARDED
hubble observe --namespace default

# JSON output for investigation
hubble observe --last 10 -o json
hubble observe --verdict DROPPED -o json
hubble observe --from-pod default/POD_NAME -o json
hubble observe --to-pod default/POD_NAME -o json

# DNS and HTTP visibility
kubectl apply -f cilium-up-and-running/chapters/chapter15/dns-visibility.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter15/http-visibility.yaml
hubble observe --protocol dns
hubble observe --protocol http
hubble observe --http-status 404

# Demo app and deny policy
kubectl apply -f cilium-up-and-running/chapters/chapter15/gcp-microservices-demo.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter15/deny-all-ingress.yaml
kubectl get pods,svc -o wide
hubble observe --verdict DROPPED --follow

# Hubble UI
kubectl -n kube-system port-forward svc/hubble-ui 12000:80 --address 0.0.0.0
```

Memory targets:

- `hubble observe --follow` is live packet diary mode.
- `-o json` is for incident notes and filtering.
- `--from-pod`, `--to-pod`, `--namespace`, and `--verdict` are the filters to memorize.
- DNS and HTTP visibility must be enabled; Hubble cannot show what Cilium does not observe.
