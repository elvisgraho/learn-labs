# Chapter 8 Review: Performance Networking and Traffic Optimization

This chapter is about making traffic more efficient and predictable. The features here are powerful because they change packet paths: service traffic distribution, Local Redirect Policy, Direct Server Return, XDP, Maglev, and Netkit.

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

Performance features are not cosmetic. They alter locality, backend selection, return paths, and where packets are processed.

For every optimization, ask:

- What path got shorter?
- What state moved closer to the packet?
- What failure mode changed?
- What observability point did I lose or gain?
- Does security enforcement still happen where I think it does?

## Files To Revisit

- `std/`: service traffic distribution.
- `std/std-deployment.yaml`, `std/std-service.yaml`, `std/std-poller-distribution.yaml`: locality and distribution tests.
- `lrp/lrp-deployment.yaml`: target workload.
- `lrp/svc-lrp.yaml`, `lrp/dns-lrp.yaml`, `lrp/node-local-dns.yaml`: Local Redirect Policy examples.
- `dsr/cilium-dsr-values.yaml`, `dsr/dsr-service.yaml`, `dsr/dsr-deployment.yaml`, `dsr/dsr-xdp.sh`: DSR and XDP behavior.
- `maglev/`: consistent hashing, BGP, FRR, and scripts.
- `maglev/simple-maglev-test.sh`, `maglev/debug-test.sh`, `maglev/setup-maglev.sh`: useful test runners.

## Deep-Dive Notes

### Service Traffic Distribution

Traffic distribution can prefer endpoints closer to the client, such as same-zone or same-node backends. This can reduce latency and cross-node traffic.

Tradeoff:

- Locality can improve performance.
- Locality can reduce balancing flexibility.
- Failure of local endpoints must be handled cleanly.

### Local Redirect Policy

LRP lets Cilium redirect traffic intended for a service or address to a local backend. A classic example is node-local DNS: keep DNS traffic on the same node when possible.

Mental model:

```text
client thinks it is calling service X
Cilium redirects to local endpoint Y
```

That is great for performance, but it means your mental packet path must include the redirect.

### Direct Server Return

With DSR, the request may pass through a load-balancing node, but the backend replies directly to the client.

This creates asymmetric paths:

```text
request: client -> LB node -> backend
reply:   backend -> client
```

Asymmetry can improve performance but complicates packet capture, firewalling, and troubleshooting.

### XDP

XDP runs very early in the receive path. Processing packets earlier can improve performance, especially for high-volume traffic.

The cost is that the earlier you act, the more careful you must be about what context is available and where observability occurs.

### Maglev Consistent Hashing

Maglev makes backend selection stable. When backends change, fewer existing flows move than with naive hashing.

Useful for:

- Connection stability.
- Rollouts.
- Large backend pools.
- Avoiding massive reshuffling during scale events.

## Specific Experiments

### 1. Locality Distribution

Use the `std/` manifests and run the poller.

Try:

- One backend per node.
- Many backends on one node.
- Removing the local backend.
- Scaling up and down.

Observe:

- Which backend receives traffic.
- Whether local preference is visible.
- How fast traffic shifts after endpoint changes.

### 2. DNS Local Redirect

Use the LRP DNS example.

Test:

- DNS with local node DNS healthy.
- DNS after deleting local DNS pod.
- DNS when only remote DNS remains.

Expected learning:

- Local redirect improves the normal case.
- You still need to understand fallback behavior.

### 3. DSR Path Tracing

Deploy the DSR service and trace:

- Request path.
- Reply path.
- Source IP seen by backend.
- Source IP seen by client.

Use packet captures on:

- Client node.
- Load-balancing node.
- Backend node.

Expected learning:

- DSR makes return traffic bypass part of the path.
- Capturing in one place may show only half the conversation.

### 4. Maglev Stability Test

Run Maglev tests while changing backend count.

Try:

- Add one backend.
- Remove one backend.
- Restart a backend.
- Change service configuration.

Measure:

- How many clients move to a new backend.
- Whether movement is smaller than with non-consistent hashing.

### 5. XDP Toggle

Use the DSR/XDP script and compare behavior with and without XDP.

Look for:

- Performance difference.
- Cilium status.
- Interface support.
- Any changed troubleshooting output.

## Defensive Labs

### Observability Blind Spot Check

For LRP and DSR, identify where you would capture packets to prove:

- Request arrived.
- Policy allowed it.
- Backend received it.
- Reply returned.

Security point:

- Performance path changes can create monitoring blind spots.

### DNS Locality And Tampering

With node-local DNS redirection, think through:

- What happens if local DNS is compromised?
- Can a workload bypass node-local DNS?
- Does DNS policy from Chapter 13 still apply?

### Asymmetric Path Firewalling

With DSR, imagine a firewall that expects symmetric flows.

Ask:

- Would it see the request and reply?
- Would stateful inspection break?
- Where should enforcement happen instead?

### Backend Churn Detection

Use Maglev tests to understand normal backend movement. Then create abnormal churn.

Detection idea:

- Sudden endpoint instability can be a reliability issue or an attack symptom.

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- Why locality improves performance but changes failure behavior.
- How LRP changes the destination without changing the client intent.
- Why DSR creates asymmetric paths.
- Why XDP is fast.
- What problem Maglev solves during backend changes.

## Red-Team Lens: Performance Features As Monitoring Blind Spots

Performance features often change traffic paths. Adversarial testing should ask whether the new path still passes through the monitoring and firewall points you expect. This is about validating your observation points; it is not a claim that Cilium skips endpoint policy.

### Attacker Stories

Scenario 1: asymmetric-path evasion.

With DSR, request and response traffic may take different paths. A network control that expects to see both directions may lose context.

Scenario 2: local redirect trust issue.

Local Redirect Policy sends traffic to a local backend. If that local backend is compromised, clients may keep using it because it is "close."

Scenario 3: DNS redirection abuse.

Node-local DNS redirection improves latency, but a compromised local DNS path could influence many workloads on the node.

Scenario 4: backend churn cover.

Rapid backend churn makes traffic distribution noisy and can hide malicious behavior inside rollout-like patterns.

### Lab-Only Simulations

- With DSR enabled, capture request and response traffic from multiple points and document which device sees both.
- Break or replace the local backend used by LRP and observe client behavior.
- Compare DNS responses through node-local DNS and normal service DNS.
- Create abnormal backend churn and see whether metrics or Hubble make it obvious.
- Test whether policy verdicts are still visible when traffic takes the optimized path.

### What This Should Prove

- Faster paths are not automatically more observable paths.
- DSR can challenge stateful middleboxes.
- Locality can concentrate risk on the local node.
- Consistent hashing gives you a baseline for normal movement; large unexpected movement is a signal.

### Defensive Controls To Validate

- Document observability points for each optimized datapath.
- Test DSR with any stateful firewall or appliance in the path.
- Monitor local DNS health and answer divergence.
- Alert on abnormal endpoint churn.
- Keep policy enforcement at the Cilium endpoint layer, not only external appliances.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

Performance features are easiest to memorize by watching backend choice while you scale, move, and break endpoints.

```bash
# Service traffic distribution
kubectl apply -f cilium-up-and-running/chapters/chapter08/std/std-deployment.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter08/std/std-service.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter08/std/std-poller-distribution.yaml
kubectl get pods -o wide
kubectl logs -f deploy/std-poller
kubectl scale deploy/std-deployment --replicas=6
kubectl get endpointslices -l kubernetes.io/service-name=std-service -o wide

# Local Redirect Policy
kubectl apply -f cilium-up-and-running/chapters/chapter08/lrp/lrp-deployment.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter08/lrp/svc-lrp.yaml
kubectl get ciliumlocalredirectpolicies
kubectl describe ciliumlocalredirectpolicy
kubectl exec -it deploy/netshoot-client -- bash
curl -svm2 SERVICE_NAME

# DSR / XDP checks
kubectl apply -f cilium-up-and-running/chapters/chapter08/dsr/dsr-deployment.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter08/dsr/dsr-service.yaml
kubectl get svc,pod -o wide
cilium service list
cilium config view | grep -E "dsr|xdp|acceleration|routing"

# Maglev
kubectl apply -f cilium-up-and-running/chapters/chapter08/maglev/maglev-deployment.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter08/maglev/maglev-service.yaml
kubectl scale deploy/maglev-deployment --replicas=5
cilium service list
hubble observe --to-service default/maglev-service
```

Memory targets:

- `kubectl get endpointslices -o wide` shows backend churn.
- `cilium service list` shows service load-balancer state.
- `kubectl logs -f` on a poller is the quickest distribution view.
- DSR means request and response paths may differ; capture from more than one place.
