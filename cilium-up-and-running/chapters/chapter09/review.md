# Chapter 9 Review: Multicluster Networking

This chapter is about Cluster Mesh: connecting Kubernetes clusters so services, identities, and policy can work across cluster boundaries.

## Quick Revisit

Use this file in three passes:

- First pass: read the mental model and explain it out loud without commands.
- Second pass: run two or three focused labs and collect evidence.
- Third pass: take the red-team lens and prove whether the defensive controls actually hold.

End each revisit by writing one short note: what failed, what surprised you, and which command or concept you want to remember next time.

## What This Chapter Is Really Teaching

Multicluster is not "one bigger cluster." It is multiple clusters with shared networking and trust.

Cluster Mesh needs to solve several problems at once:

- How does cluster A learn about services in cluster B?
- How are identities represented across clusters?
- How does traffic route between clusters?
- Which policies apply?
- What certificates and trust roots make this safe?

Global services are the most visible feature, but the security model underneath is the more important lesson.

## Files To Revisit

- `01-deploy-clusters.sh`: creates multiple clusters.
- `02-generate-cilium-config.sh`: builds per-cluster config.
- `03-deploy-cilium.sh`: installs Cilium into each cluster.
- `04-write-ca-bundle.sh` and `05-patch-sever-cert.sh`: trust/certificate setup.
- `06-connectivity-test.sh`: proves basic mesh function.
- `07-deploy-global-service.sh`: global service behavior.
- `08-global-policy.sh`: policy across clusters.
- `09-teardown.sh`: cleanup.
- `cilium.template.yaml`: Cilium config template.
- `global-service.yaml`: shared service.
- `frontend-policy.yaml` and `nginx-policy.yaml`: policy examples.

## Deep-Dive Notes

### Cluster Mesh Architecture

Each Kubernetes cluster remains independent. Cluster Mesh lets Cilium share selected service and identity information between them.

Useful mental model:

```text
Kubernetes control plane stays local
Cilium cluster mesh shares networking/security metadata
traffic can cross cluster boundaries
```

### Global Services

A global service lets clients in one cluster reach backends in another cluster. This can support:

- Failover.
- Active-active services.
- Migration between clusters.
- Regional distribution.

But it also changes blast radius. A service that was local yesterday may be reachable from another cluster today.

### Identity Across Clusters

Identity is still label-based, but now labels and namespaces may exist in multiple clusters.

Questions:

- Are labels consistent across clusters?
- Can two tenants accidentally share identity-like labels?
- Does policy distinguish cluster origin?
- Are reserved identities interpreted the same way?

### Certificates And Trust

Cluster Mesh requires trust. The certificate setup in the scripts is not boring setup work; it defines who can participate in the mesh.

If a cluster is trusted, it can become part of the network and security fabric. That means revocation and rotation matter.

## Specific Experiments

### 1. Global Service Failover

Deploy the global service and identify backends in each cluster.

Try:

- Delete backend pods in cluster A.
- Delete backend pods in cluster B.
- Disconnect or stop one cluster.
- Restore it.

Observe:

- Does traffic fail over?
- How long does it take?
- Are failures visible in Hubble?

### 2. Same Name, Different Cluster

Create similarly named namespaces and services in both clusters.

Test:

- Local service resolution.
- Global service resolution.
- Hubble source/destination cluster fields.

Expected learning:

- Names alone are not enough context in multicluster systems.

### 3. Cross-Cluster Policy

Apply `frontend-policy.yaml` or `nginx-policy.yaml`.

Try:

- Correct labels in remote cluster.
- Missing labels in remote cluster.
- Same labels in wrong namespace.
- Same labels in wrong cluster.

Expected learning:

- Policy selectors must be designed with multicluster collisions in mind.

### 4. Trust Breakage Drill

In a disposable lab, break certificate trust or mesh configuration.

Observe:

- Cilium status.
- Service discovery.
- Cross-cluster traffic.
- Logs that indicate trust failure.

## Defensive Labs

### Lateral Movement Across Clusters

Pretend a frontend pod in cluster A is compromised.

Test what it can reach in:

- Its namespace.
- Other namespaces in cluster A.
- Global services.
- Services in cluster B.

Then apply policy until only the expected path remains.

### Label Collision Attack

Create a pod in cluster B with labels that match an allowed identity from cluster A.

Ask:

- Does policy allow it?
- Should cluster identity be part of the selector?
- Do namespace controls prevent the collision?

### Emergency Isolation Runbook

Practice isolating one cluster from the mesh.

Document:

- What command or config change disables mesh participation?
- How do you prove traffic stopped?
- How do you restore safely?

### Trust Material Review

Identify where CA bundles, certs, and mesh secrets live.

Security point:

- Anyone who can alter mesh trust can alter cluster connectivity.

## Teach-Back Prompts

You have the chapter in your hands when you can explain:

- Why Cluster Mesh is not the same as one giant Kubernetes cluster.
- How global services change failure and security boundaries.
- Why labels need extra care across clusters.
- What role certificates play in mesh trust.
- How you would isolate a compromised cluster.

## Red-Team Lens: Cluster Mesh Control Plane Exposure

Cluster Mesh is one of the most security-sensitive chapters because it deliberately connects trust domains. The remote control plane connection commonly involves etcd-compatible endpoints on port `2379/TCP`. Cilium's own troubleshooting guidance validates DNS resolution, network connectivity, TLS authentication, etcd authorization, required clustermesh TLS secrets, and state synchronization. Current etcd security guidance also warns that an etcd cluster without security features can expose its data to any client.

The lesson: if a Cluster Mesh or external etcd endpoint is reachable from the internet and does not require strong client authentication, treat it as a serious incident.

### Attacker Stories

Scenario 1: exposed Cluster Mesh etcd endpoint.

An internet-exposed `2379/TCP` endpoint is indexed by an external attack-surface system. The source-backed risk is that etcd without security features can expose data to clients, and Cilium Cluster Mesh troubleshooting explicitly validates TLS authentication and etcd authorization. Do not test this against third-party systems; use your asset inventory or approved attack-surface tooling for your own organization only.

Scenario 2: stolen clustermesh secret.

An attacker with access to the `cilium-clustermesh` or related clustermesh secrets obtains endpoint configuration plus client certificate material. They may be able to authenticate to remote mesh control-plane endpoints.

Scenario 3: cluster identity collision.

An attacker creates workloads in another cluster with labels that match allowed identities, hoping global policy does not distinguish cluster origin.

Scenario 4: malicious or compromised peer cluster.

One cluster in the mesh is compromised. The attacker uses global services, shared identities, or broad policies to move laterally into another cluster.

### Lab-Only Simulations

- Inventory which IP and port expose the clustermesh control plane in your lab.
- Verify that unauthenticated clients cannot connect successfully to the etcd endpoint.
- Verify that a client without the right certificate fails TLS authentication.
- Rotate or remove the remote client certificate and confirm mesh connectivity fails closed.
- Create same-label workloads in two clusters and verify policies include cluster-aware selectors where needed.
- Remove one cluster from the mesh and prove global services and remote identities disappear.

Keep these tests inside owned clusters. Do not query public search engines for random exposed etcd targets, and do not attempt unauthenticated access to systems you do not own.

### What This Should Prove

- Port `2379/TCP` exposure must be intentionally scoped and authenticated.
- TLS without client authentication is not enough for a sensitive etcd-style control plane.
- The clustermesh secrets are high-value credentials.
- Cross-cluster policy must consider cluster origin, not only namespace and labels.
- Emergency isolation must be practiced before a real compromise.

### Defensive Controls To Validate

- Restrict clustermesh control-plane endpoints to known cluster/node CIDRs or private connectivity.
- Require mTLS client authentication and verify etcd authorization behavior.
- Protect and rotate `clustermesh-apiserver-*` and `cilium-clustermesh` secrets.
- Monitor for unexpected reachability to `2379/TCP` from outside approved networks.
- Use external attack-surface management only for your own assets to confirm no public exposure.
- Include `io.cilium.k8s.policy.cluster` or equivalent cluster-aware selection where cross-cluster identity ambiguity matters.
- Maintain an isolation runbook that disables mesh connectivity and verifies state withdrawal.

### Evidence To Collect During A Review

- Screenshot or output showing clustermesh status healthy.
- Proof that unauthenticated connection attempts fail.
- Proof that wrong-client-cert connection attempts fail.
- List of source networks allowed to reach the endpoint.
- List of Kubernetes secrets containing clustermesh certificate material.
- Hubble or Cilium evidence showing remote identities and services are expected.
- Documented owner for certificate rotation and incident isolation.

## Version-Specific Advisory Check

Use this section as a version-specific checklist. Even without a single advisory name attached to this exact scenario, an exposed or weakly authenticated Cluster Mesh control-plane endpoint should be treated as serious risk.

Documentation-backed points to anchor your review:

- Cilium Cluster Mesh troubleshooting explicitly checks remote endpoint connectivity, TLS authentication, etcd authorization, clustermesh TLS secrets, and state synchronization.
- Cluster Mesh remote endpoint examples use `2379/TCP`.
- etcd's official security guide warns that an etcd cluster without security features may expose data to any client.
- Cilium's threat model includes a key-value-store attacker category, which is directly relevant when Cilium state is stored or exposed through etcd-style components.

Practical lab check:

- Confirm the clustermesh control-plane endpoint is private or tightly allowlisted.
- Confirm unauthenticated clients fail.
- Confirm clients with the wrong certificate fail.
- Confirm etcd authorization is enabled where applicable.
- Confirm clustermesh certificate secrets are treated as high-value credentials.

## Review Scorecard

Mark the chapter as revisited only when you can do these without following the book line by line:

- Explain the chapter's core mental model in your own words.
- Run at least one happy-path test and one failure-path test.
- Capture evidence with `kubectl`, `cilium`, `hubble`, logs, metrics, or packet captures.
- Describe one realistic misuse or attack path and the control that should stop it.
- Name the most likely troubleshooting mistake for this topic.

## Command Drills

Cluster Mesh commands are about separating local cluster state from mesh state. Always keep the active kube context visible.

```bash
# Context awareness
kubectl config get-contexts
kubectl config current-context
cilium clustermesh status
cilium status

# Use the chapter scripts when building the lab
bash cilium-up-and-running/chapters/chapter09/01-deploy-clusters.sh
bash cilium-up-and-running/chapters/chapter09/02-generate-cilium-config.sh
bash cilium-up-and-running/chapters/chapter09/03-deploy-cilium.sh
bash cilium-up-and-running/chapters/chapter09/06-connectivity-test.sh

# Check mesh secrets and services
kubectl -n kube-system get secrets | grep -E "clustermesh|cilium"
kubectl -n kube-system get svc,pod -o wide | grep -E "clustermesh|cilium"
kubectl -n kube-system describe svc clustermesh-apiserver

# Global service and policy
kubectl apply -f cilium-up-and-running/chapters/chapter09/global-service.yaml
kubectl apply -f cilium-up-and-running/chapters/chapter09/frontend-policy.yaml
kubectl get svc -A -o wide
kubectl get cnp -A
hubble observe --from-cluster CLUSTER_NAME
hubble observe --to-cluster CLUSTER_NAME

# Compare Kubernetes nodes and Cilium mesh nodes
kubectl get nodes -o wide
kubectl get ciliumnodes
kubectl get ciliumnodes -o yaml | grep -E "cluster|name:|addresses"
```

Memory targets:

- `kubectl config current-context` before every multicluster command.
- `cilium clustermesh status` is the first mesh health command.
- `kubectl -n kube-system get secrets | grep clustermesh` reminds you where trust lives.
- `hubble observe --from-cluster` and `--to-cluster` are the cluster-boundary lens.
