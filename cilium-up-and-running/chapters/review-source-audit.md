# Review Source Audit

This file is a source map for the chapter `review.md` notes. The adversarial sections are intentionally written as lab scenarios, not claims that Cilium has those vulnerabilities by default.

The rule I used while auditing: if a scenario is not directly documented as a Cilium feature or behavior, it should be treated as a defensive hypothesis to test in your own lab.

## High-Confidence Source Anchors

### Chapter 4: IPAM

Source-backed:

- Cilium supports multiple IPAM modes, including Kubernetes host scope, cluster scope, multi-pool, CRD-backed, and cloud-native modes.
- Cilium warns not to change IPAM mode on an existing cluster because it may cause persistent workload connectivity disruption.
- Multi-pool IPAM allocates PodCIDRs from multiple pools using pod/namespace annotations and pod/namespace selectors.
- Multi-pool mode supports separate IPv4 and IPv6 pool annotations.
- Cilium documents that overlapping multi-pool CIDRs are not supported.

Sources:

- https://docs.cilium.io/en/stable/network/concepts/ipam/
- https://docs.cilium.io/en/latest/network/concepts/ipam/multi-pool/
- https://docs.cilium.io/en/stable/network/kubernetes/ipam-multi-pool.html

Inference, not a documented Cilium vulnerability:

- A tenant exhausting a small shared pool is a resource-abuse scenario derived from address allocation behavior. Validate with quotas, pool separation, and monitoring in your own lab.
- IPv6 bypass is a policy-review scenario for dual-stack clusters, not a claim that Cilium ignores IPv6.

### Chapter 5: Datapath

Source-backed:

- Cilium encapsulation uses VXLAN or Geneve tunnels between nodes.
- VXLAN uses `8472/UDP`; Geneve uses `6081/UDP`.
- Encapsulation reduces underlay requirements because the network does not need to understand PodCIDRs.
- Native routing requires the network connecting hosts to forward pod/workload addresses.

Sources:

- https://docs.cilium.io/en/stable/network/concepts/routing/
- https://docs.cilium.io/en/stable/network/ebpf/

Inference, not a documented Cilium vulnerability:

- Sniffing and metadata visibility scenarios depend on capture location, application TLS, and whether transparent encryption is enabled.
- MTU pressure is a realistic networking failure mode, but the exact symptom depends on environment.

### Chapter 6: Service Networking

Source-backed:

- Cilium supports kube-proxy replacement using eBPF.
- Cilium documents `externalTrafficPolicy=Local` and `externalTrafficPolicy=Cluster` behavior and source-IP preservation tradeoffs.
- Cilium supports `internalTrafficPolicy`.
- LB IPAM only allocates IPs; BGP or L2 announcement features advertise them.

Sources:

- https://docs.cilium.io/en/stable/network/kubernetes/kubeproxy-free/
- https://docs.cilium.io/en/latest/network/lb-ipam/

Inference, not a documented Cilium vulnerability:

- Accidental `NodePort` or `LoadBalancer` exposure is a Kubernetes/platform governance risk. Whether it is exploitable depends on admission controls, LB IPAM pools, route announcements, firewalling, and network policy.

### Chapter 7: Ingress and Gateway API

Source-backed:

- Gateway API HTTPRoute hostnames match the HTTP `Host` header.
- If no HTTPRoute matches are specified, the default is a prefix path match on `/`, which matches every HTTP request for that route.
- Gateway API supports request and response header modification filters.
- Cross-namespace route attachment is governed by Gateway API route attachment rules and is bidirectional.
- Cilium documents Gateway API header modifier examples.

Sources:

- https://gateway-api.sigs.k8s.io/api-types/httproute/
- https://gateway-api.sigs.k8s.io/guides/http-header-modifier/
- https://gateway-api.sigs.k8s.io/guides/multiple-ns/
- https://gateway-api.sigs.k8s.io/concepts/hostnames/
- https://docs.cilium.io/en/latest/network/servicemesh/gateway-api/header.html

Inference, not a documented Cilium vulnerability:

- Header spoofing is an application trust-boundary issue. The defensive lab is to verify which headers the Gateway overwrites, adds, removes, or passes through.

### Chapter 8: Performance Networking

Source-backed:

- Cilium kube-proxy replacement supports DSR and hybrid modes for source-IP preservation in certain external traffic cases.
- Cilium documents XDP, service load-balancing behavior, and performance datapath concepts.

Sources:

- https://docs.cilium.io/en/stable/network/kubernetes/kubeproxy-free/
- https://docs.cilium.io/en/stable/network/ebpf/

Inference, not a documented Cilium vulnerability:

- "Blind spot" language means your existing monitoring point may not see both directions after a path optimization. It is not a claim that Cilium skips policy.

### Chapter 9: Cluster Mesh

Source-backed:

- Cilium Cluster Mesh troubleshooting validates DNS resolution, network connectivity, TLS authentication, etcd authorization, and state synchronization.
- Cilium documents required Cluster Mesh TLS secrets such as `clustermesh-apiserver-server-cert`, `clustermesh-apiserver-admin-cert`, `clustermesh-apiserver-remote-cert`, and `clustermesh-apiserver-local-cert` depending on mode.
- Cilium Cluster Mesh uses remote etcd-style endpoints such as `https://cluster1.mesh.cilium.io:2379` and requires `2379/TCP` connectivity where applicable.
- Cilium documents cluster-aware identity labels such as `io.cilium.k8s.policy.cluster`.
- etcd official docs warn that an etcd cluster without security features can expose its data to any clients, and document client certificate authentication.

Sources:

- https://docs.cilium.io/en/stable/operations/troubleshooting_clustermesh/
- https://docs.cilium.io/en/latest/network/clustermesh/policy/
- https://etcd.io/docs/v3.6/op-guide/security/

Inference, not a documented Cilium vulnerability:

- Internet indexing via Censys/Shodan-style tooling is an external attack-surface-management concern. The source-backed part is that exposed unauthenticated etcd is dangerous; discovering your own exposed assets is an operational practice, not a Cilium behavior.

### Chapter 10: Cluster Access

Source-backed:

- LB IPAM allocates IPs but does not provide load balancing by itself; BGP and L2 announcement features advertise or expose those IPs.
- L2 Announcements answer ARP/NDP for ExternalIPs and LoadBalancer IPs and use one node at a time for a service IP.
- BGP Control Plane advertises Pod networks and/or Services to connected routers and does not program the datapath.

Sources:

- https://docs.cilium.io/en/latest/network/lb-ipam/
- https://docs.cilium.io/en/stable/network/l2-announcements/
- https://docs.cilium.io/en/stable/network/bgp-control-plane/bgp-control-plane/

Inference, not a documented Cilium vulnerability:

- Route leaks are a network governance risk caused by incorrect selectors, peering, or route filters. They are not a claim that Cilium advertises unintended services by default.

### Chapter 11: Cluster Egress

Source-backed:

- Cilium masquerades traffic leaving the cluster to a node IP by default in common IPv4 cases.
- Egress Gateway routes matching pod-to-external-CIDR traffic through selected gateway nodes and masquerades with predictable IPs.
- Bandwidth Manager enforces bandwidth using EDT/eBPF mechanisms and supports direct routing and tunneling modes.

Sources:

- https://docs.cilium.io/en/latest/network/concepts/masquerading/
- https://docs.cilium.io/en/latest/network/egress-gateway/egress-gateway.html
- https://docs.cilium.io/en/stable/network/kubernetes/bandwidth-manager/

Inference, not a documented Cilium vulnerability:

- Exfiltration scenarios are defensive abuse cases that combine documented egress features with common attacker goals.

### Chapter 12: Network Policy

Source-backed:

- Cilium deny policies take precedence over allow policies.
- Pods enter default-deny mode when selected by policy.
- Deny policies do not support L7 URL-specific denies or `toFQDNs` denies.
- Cilium documents default-deny examples that keep DNS explicitly allowed.

Sources:

- https://docs.cilium.io/en/stable/security/policy/deny.html
- https://docs.cilium.io/en/stable/network/servicemesh/ingress-and-network-policy/
- https://docs.cilium.io/en/stable/security/policy/language/

Inference, not a documented Cilium vulnerability:

- Label spoofing is a Kubernetes authorization and admission-control risk. Cilium correctly enforces against the labels and identities Kubernetes presents.

### Chapter 13: Layer 7 and FQDN Policy

Source-backed:

- Cilium `toFQDNs` uses DNS responses observed by the DNS proxy to generate L3 allow rules.
- DNS responses are cached respecting TTL.
- DNS policy can allow query names or patterns.
- TLS inspection requires terminating and originating TLS, policy configuration, secrets, and client trust of an internal CA.
- Cilium warns that TLS interception private keys and relevant secrets are sensitive.

Sources:

- https://docs.cilium.io/en/stable/security/policy/language/
- https://docs.cilium.io/en/stable/security/dns.html
- https://docs.cilium.io/en/latest/security/tls-visibility.html

Inference, not a documented Cilium vulnerability:

- Direct-IP and alternate-hostname bypass tests are defensive validation scenarios around name-based policy. The result depends on the exact policy, DNS observation, cache state, and destination.

### Chapter 14: Transparent Encryption

Source-backed:

- Cilium WireGuard transparent encryption encrypts traffic between Cilium-managed endpoints.
- Same-node traffic is not encrypted because raw traffic can already be observed on the node.
- WireGuard uses node key pairs distributed through `CiliumNode` annotations and listens on UDP `51871`.
- Cilium documents which traffic is encrypted depending on mode.
- IPsec validation can use packet captures showing ESP traffic.

Sources:

- https://docs.cilium.io/en/latest/security/network/encryption-wireguard.html
- https://docs.cilium.io/en/stable/security/network/encryption-ipsec.html

Inference, not a documented Cilium vulnerability:

- "Encryption does not stop a compromised pod" is general security reasoning: encryption protects traffic on the wire, not data already available to the process.

### Chapter 15: Hubble Observability

Source-backed:

- Hubble provides node-level, cluster-level, and Cluster Mesh visibility through Hubble Relay and Hubble UI.
- Hubble CLI can inspect flows.
- Hubble metrics are exported under the `hubble_` Prometheus namespace.
- Hubble L7 redaction exists for sensitive HTTP data such as query parameters, user info, and selected headers.
- DNS visibility is available on egress only.

Sources:

- https://docs.cilium.io/en/stable/observability/hubble/
- https://docs.cilium.io/en/latest/observability/hubble/hubble-cli.html
- https://docs.cilium.io/en/stable/observability/metrics.html
- https://docs.cilium.io/en/stable/observability/visibility/

Inference, not a documented Cilium vulnerability:

- Detection rules such as "random-looking DNS names" and "new external destination" are detection-engineering ideas, not Cilium product claims.

### Chapter 16: Operations

Source-backed:

- Cilium upgrade docs advise reading version-specific notes before upgrading.
- Tested rollback and upgrade paths are between consecutive minor releases.
- Cilium recommends upgrading to the latest patch release before a minor upgrade.
- Cilium warns that L7/proxy traffic can be disrupted during upgrade.
- Cilium docs warn against Helm `--reuse-values` for minor-version upgrades because new values can be missed.

Sources:

- https://docs.cilium.io/en/stable/operations/upgrade.html
- https://docs.cilium.io/en/latest/operations/upgrade/

Inference, not a documented Cilium vulnerability:

- Operational attack paths such as GitOps tampering, policy tampering, and route-publication abuse are privilege-abuse scenarios. They depend on your RBAC, GitOps, and review process.

## Audit Outcome

I did not find a need to remove the adversarial sections, but several items should be read as "test this because the documented feature makes it possible to misconfigure or misuse" rather than "Cilium is vulnerable."

The highest-risk, strongly source-backed areas are:

- Cluster Mesh control-plane exposure without mTLS or proper authorization.
- External service exposure through LB IPAM plus L2/BGP announcements.
- Broad or ambiguous policy selectors.
- FQDN/DNS policy assumptions that are not paired with lower-level egress controls.
- TLS interception secret and CA handling.
- Upgrade and operations changes that affect proxy/L7 traffic or route publication.

## Real Advisory Tie-In Sources

These advisories were reviewed for the selected chapter tie-ins. They are intentionally added only where they match the chapter topic.

- Chapter 7, 12, 16: `GHSA-hxv8-4j4r-cqgv` / `CVE-2026-33726`, Cilium L7 proxy may bypass Kubernetes NetworkPolicy for same-node traffic under specific Per-Endpoint Routing and BPF Host Routing conditions: https://github.com/cilium/cilium/security/advisories/GHSA-hxv8-4j4r-cqgv
- Chapter 7, 16: `GHSA-24qp-4xx8-3jvj`, Gateway API load balancer east-west traffic not subject to egress policy enforcement in affected configurations: https://github.com/cilium/cilium/security/advisories/GHSA-24qp-4xx8-3jvj
- Chapter 15, 16: `GHSA-h78m-j95m-5356`, Hubble UI insecure default CORS header information leak: https://github.com/cilium/cilium/security/advisories/GHSA-h78m-j95m-5356
- Chapter 13, 15, 16: `GHSA-9m5p-c77c-f9j7`, Cilium DNS proxy denial of service from crafted DNS responses: https://github.com/cilium/cilium/security/advisories/GHSA-9m5p-c77c-f9j7
- Chapter 12, 13: `GHSA-xg58-75qf-9r67`, L7 policy enforcement may not occur with wildcarded port ranges in affected versions: https://github.com/cilium/cilium/security/advisories/GHSA-xg58-75qf-9r67
- Chapter 14, 16: `GHSA-5r23-prx4-mqg3`, host firewall enforcement issue when Native Routing, WireGuard, and Node Encryption are enabled together in affected versions: https://github.com/cilium/cilium/security/advisories/GHSA-5r23-prx4-mqg3
- Chapter 14, 15, 16: `GHSA-gj49-89wh-h4gj` / `CVE-2026-41520`, sensitive information included in `cilium-bugtool` or sysdump archives for WireGuard-enabled nodes in affected versions: https://github.com/cilium/cilium/security/advisories/GHSA-gj49-89wh-h4gj
- Chapter 13, 16: `CVE-2024-37307`, sensitive information in `cilium-bugtool --envoy-dump` for Envoy/TLS-related configurations in affected versions: https://www.wiz.io/vulnerability-database/cve/cve-2024-37307
- Chapter 13: `GHSA-38pp-6gcp-rqvm`, misconfigured `toGroups` AWS security group references can lead to broader egress in affected versions: https://github.com/cilium/cilium/security/advisories/GHSA-38pp-6gcp-rqvm
- Chapter 14: `CVE-2024-28249`, possible unencrypted traffic between nodes when using IPsec and L7 policies in affected versions: https://www.wiz.io/vulnerability-database/cve/cve-2024-28249
- Chapter 14: `CVE-2024-28860`, IPsec cryptographic issue related to ESP sequence-number collision in affected versions: https://www.incibe.es/index.php/node/576203

General Cilium threat model source used to sanity-check attacker categories:

- https://docs.cilium.io/en/latest/security/threat-model/
