# Chapter 6 Review: Service Networking

This chapter explains how Kubernetes Services work when Cilium is responsible for service translation. It is where ClusterIP, NodePort, LoadBalancer, kube-proxy replacement, traffic policy, session affinity, and LB IPAM all connect.

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

A Kubernetes Service is a stable frontend for dynamic backends. kube-proxy traditionally implements that abstraction with iptables or IPVS rules. Cilium can replace kube-proxy and perform service load balancing in eBPF.

The important distinction:

```text
Service object      -> desired stable frontend
EndpointSlice       -> current backend pods
Datapath            -> actual packet translation and forwarding
```

When Cilium replaces kube-proxy, service behavior is no longer mostly an iptables story. It becomes a Cilium eBPF datapath story.

## Files To Revisit

- `kind.yaml`: normal lab cluster.
- `kind-cluster-config-no-cilium.yaml`: useful for comparing behavior before Cilium.
- `cilium-kpr-values.yaml`: kube-proxy replacement configuration.
- `httpd-deployment.yaml` and `httpd-service.yaml`: basic service target.
- `netshoot-client.yaml`: client pod.
- `affinity-deployment.yaml`: session affinity testing.
- `lb-ipam/kind.yaml`: LoadBalancer IPAM lab.
- `lb-ipam/lb-pool.yaml`, `lb-pool-start-stop.yaml`, `lb-pool-no-allow-first-last.yaml`, `lb-pool-production.yaml`: IP pool behavior.
- `lb-ipam/httpd-lb-service.yaml`: LoadBalancer service target.

## Deep-Dive Notes

### kube-proxy Replacement

kube-proxy exists to make Services work. It watches Services and Endpoints, then programs node-level forwarding rules.

Cilium kube-proxy replacement means Cilium's datapath handles that service translation. Benefits can include:

- Fewer iptables scaling problems.
- Better integration with Cilium observability.
- More direct connection between service translation and policy-aware datapath behavior.

But it also means Cilium is more deeply on the critical path. If service translation breaks, a large part of the cluster feels broken.

### Service Types

Useful mental model:

- `ClusterIP`: reachable inside the cluster.
- `NodePort`: reachable through node IPs on a high port.
- `LoadBalancer`: requests an external IP from an implementation.

The Service type controls exposure, but the selected pods are still protected separately by network policy.

### Traffic Policies And Source IP

`externalTrafficPolicy` changes how external traffic is handled:

- `Cluster`: traffic can be forwarded to any backend, but source IP may be SNATed.
- `Local`: traffic goes only to local node backends and can preserve source IP.

This is both an operations and security choice. Preserved source IP is valuable for logs and policy decisions, but local-only backends can create uneven load or blackholes if no local backend exists.

### Session Affinity

Session affinity pins a client to a backend. It can make stateful-ish behavior easier, but it can hide problems:

- One backend may get overloaded.
- A broken backend may affect a subset of clients repeatedly.
- Load tests may mislead you if all traffic comes from one client identity.

### LoadBalancer IPAM

In cloud Kubernetes, LoadBalancer IPs usually come from the cloud provider. In bare metal or kind-style labs, Cilium LB IPAM can allocate addresses from configured pools.

Separate these concepts:

```text
allocate an external IP != announce or route that IP
```

Chapter 10 covers announcing those addresses through L2 or BGP.

## Specific Experiments

### 1. Service Translation Inspection

Deploy `httpd-deployment.yaml` and `httpd-service.yaml`.

Inspect:

- Service ClusterIP.
- EndpointSlices.
- Cilium service list.
- Hubble flows from client to service.

Then scale the deployment and repeat.

Expected learning:

- The Service remains stable.
- Backends change dynamically.
- Cilium's runtime view should track endpoint changes.

### 2. Session Affinity Behavior

Use `affinity-deployment.yaml` and send repeated requests from:

- One client pod.
- Multiple client pods.
- A restarted client pod.

Observe:

- Whether requests keep landing on the same backend.
- What changes when client identity or source IP changes.
- How backend scale-up affects existing affinity.

### 3. Traffic Policy Test

Change `externalTrafficPolicy` between `Cluster` and `Local`.

Observe:

- Which nodes accept traffic.
- Whether source IP is preserved.
- What happens on nodes with no local backend.
- What Hubble shows as the source.

Expected learning:

- Traffic policy is not just a load-balancing knob.
- It changes visibility and failure behavior.

### 4. LoadBalancer IP Pool Exhaustion

Use a small LB IPAM pool and create multiple LoadBalancer services.

Try:

- A pool with start and stop addresses.
- A pool that does not allow first or last IP.
- A service requesting a specific IP.
- More services than available IPs.

Observe:

- Service status.
- Events.
- Whether allocation failure is obvious.

## Defensive Labs

### Accidental Exposure Drill

Take an internal `ClusterIP` service and change it to `LoadBalancer`.

Ask:

- Did it get an external IP?
- Is it announced or reachable from outside?
- Does network policy still restrict backend access?
- Would your monitoring catch this?

### NodePort Surface Mapping

Create a NodePort service and map which nodes expose it.

Defensive questions:

- Are all nodes supposed to accept this traffic?
- Are node firewalls involved?
- Does source IP preservation matter for detection?

### Source IP Logging

Compare app logs or flow logs under `externalTrafficPolicy: Cluster` and `Local`.

Expected learning:

- Preserving source IP can materially improve investigation quality.
- You need to know when NAT hides the real client.

### Service Bypass

Try connecting directly to backend pod IPs. Then enforce policy.

Expected learning:

- Service exposure and endpoint security are separate.
- Direct pod reachability must be controlled by policy, not wishful thinking.

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- How Cilium replaces kube-proxy for Services.
- Why EndpointSlices matter.
- How traffic policies affect routing and source IP.
- What LB IPAM does and does not do.
- Why exposing a Service is not the same as authorizing access to the workload.

## Red-Team Lens: Accidental Exposure And Source-IP Ambiguity

Service networking creates one of the easiest accidental exposure paths in Kubernetes: a Service type or traffic policy changes, and suddenly an internal workload has a new external path.

### Attacker Stories

Scenario 1: accidental `LoadBalancer`.

A developer changes `ClusterIP` to `LoadBalancer` while debugging. If LB IPAM and announcements are active, the service may become externally reachable.

Scenario 2: NodePort sweep.

An attacker on a network that can reach node IPs checks whether high NodePort ranges expose unexpected services. In your lab, model this only against your own nodes.

Scenario 3: source IP confusion.

NAT hides the original client. Detection, rate limits, or app logs attribute traffic to a node instead of the real source.

Scenario 4: sticky bad backend.

Session affinity keeps a client pinned to a compromised or broken backend, making behavior inconsistent across users.

### Lab-Only Simulations

- Convert an internal service to `NodePort`, then to `LoadBalancer`, and document exactly when it becomes reachable.
- Compare source IP seen by the backend with `externalTrafficPolicy: Cluster` and `Local`.
- Try direct backend pod IP access after exposing the Service.
- Enable session affinity and observe whether a client stays pinned during backend changes.

### What This Should Prove

- Service exposure is not authorization.
- Source IP preservation affects forensics and policy decisions.
- NodePort can expose every node, not just nodes running the backend.
- LoadBalancer IP allocation is only one part of external reachability; Chapter 10 covers advertisement.

### Defensive Controls To Validate

- Restrict who can create `NodePort` and `LoadBalancer` Services.
- Use admission policies to require approved labels or annotations for external Services.
- Alert on new external IP allocation.
- Pair every externally exposed Service with backend Cilium policy.
- Prefer `externalTrafficPolicy: Local` when source IP fidelity matters, after testing locality failure behavior.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

Service networking is about mapping Service frontend to EndpointSlice backend to Cilium service translation.

```bash
# Apply the app and inspect service objects
kubectl apply -f cilium-up-and-running/chapters/chapter06/httpd-deployment.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter06/httpd-service.yaml
kubectl get deploy,svc,pod -o wide
kubectl describe svc httpd
kubectl get endpointslices -l kubernetes.io/service-name=httpd -o wide

# Cilium service translation
cilium service list
cilium bpf lb list
cilium endpoint list

# Client tests
kubectl apply -f cilium-up-and-running/chapters/chapter06/netshoot-client.yaml
kubectl exec -it netshoot -- bash
curl -svm2 httpd
curl -svm2 httpd.default.svc.cluster.local

# Session affinity and traffic policy checks
kubectl apply -f cilium-up-and-running/chapters/chapter06/affinity-deployment.yaml
kubectl get svc -o yaml | grep -E "sessionAffinity|externalTrafficPolicy|internalTrafficPolicy"
kubectl patch svc httpd -p '{"spec":{"externalTrafficPolicy":"Local"}}'
kubectl patch svc httpd -p '{"spec":{"externalTrafficPolicy":"Cluster"}}'

# LoadBalancer IPAM chapter subfolder
kubectl apply -f cilium-up-and-running/chapters/chapter06/lb-ipam/lb-pool.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter06/lb-ipam/httpd-lb-service.yaml
kubectl get ippools
kubectl get svc httpd-lb -o wide
```

Memory targets:

- `kubectl describe svc` explains the Service frontend.
- `kubectl get endpointslices` explains the backends.
- `cilium service list` explains Cilium's datapath view.
- `externalTrafficPolicy: Local` is the source-IP preservation knob to remember.
