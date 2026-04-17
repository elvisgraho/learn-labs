# OpenShift Attack Lab

Full single-node OpenShift 4.x inside one Vagrant VM.
Uses CRC (OpenShift Local) with the OKD preset — no Red Hat account, no pull secret.
Identical API to production OpenShift: SCCs, Routes, BuildConfigs, OAuth, web console.

## Architecture

```
YOUR KALI VM  (192.168.56.X — same VMware host-only network)
      │
      │  can reach: NodePort services + OpenShift API + Routes
      │  cannot reach: ClusterIP services (Keycloak, Postgres, Redis, internal API)
      │
      ▼
VAGRANT VM: openshift-lab  (192.168.56.10, Rocky Linux 9, 20 GB RAM)
      │   socat proxy → CRC inner VM (192.168.130.11)
      └── OKD CLUSTER
            │
            ├── EXPOSED (NodePort — reachable from Kali)
            │     DVWA          192.168.56.10:30080
            │     Juice Shop    192.168.56.10:30081
            │     OpenShift API 192.168.56.10:6443
            │     Console       https://console-openshift-console.apps-crc.testing
            │
            └── INTERNAL (ClusterIP — only reachable after pivoting into a pod)
                  Keycloak      keycloak.prod-auth.svc.cluster.local:8080
                  PostgreSQL    postgres.prod-data.svc.cluster.local:5432
                  Redis         redis.prod-data.svc.cluster.local:6379
                  Finance API   finance-api.prod-finance.svc.cluster.local:8080
```

## Kali VM setup

Your existing Kali VM needs one additional network interface on the same VMware host-only
network as the Vagrant VM (`192.168.56.0/24`).

**VMware Workstation:**
- Open your Kali VM settings → Network Adapter → Add → Host-only
- Set it to the same vmnet as the Vagrant VM (check with `vagrant ssh -c "ip a"`)
- In Kali: `sudo ip addr add 192.168.56.20/24 dev eth1` (or set static in `/etc/network/interfaces`)

Add to Kali `/etc/hosts`:
```
192.168.56.10  api.crc.testing
192.168.56.10  console-openshift-console.apps-crc.testing
192.168.56.10  oauth-openshift.apps-crc.testing
192.168.56.10  dvwa.apps-crc.testing
192.168.56.10  juice-shop.apps-crc.testing
```

Verify connectivity:
```bash
# From Kali
nmap -sV 192.168.56.10 -p 80,443,6443,30080,30081
curl -sk https://192.168.56.10:6443/version | jq .gitVersion
curl http://192.168.56.10:30080    # DVWA
curl http://192.168.56.10:30081    # Juice Shop
```

Internal services are NOT reachable yet — only after getting a shell inside a pod.

## What you get

- Full OpenShift 4.x web console
- Real SCCs (`oc get scc`)
- Routes (HAProxy ingress)
- BuildConfigs and ImageStreams
- OpenShift OAuth
- OperatorHub
- `oc` + `kubectl` + `etcdctl` + `kube-hunter` + `peirates` installed
- All vulnerable lab manifests auto-applied

## What you need

- VMware Workstation + `vagrant-vmware-desktop`  OR  VirtualBox
- Vagrant
- ~20 GB free RAM
- **Nested virtualization enabled** (VMware: VM Settings → Processors → check "Virtualize Intel VT-x/EPT or AMD-V/RVI")

## Start

```bash
vagrant up   # downloads ~10 GB OKD bundle — expect 30-60 min on first run
```

## Browser access (from Windows host)

Add to `C:\Windows\System32\drivers\etc\hosts` (run Notepad as Administrator):

```
192.168.56.10  api.crc.testing
192.168.56.10  console-openshift-console.apps-crc.testing
192.168.56.10  oauth-openshift.apps-crc.testing
192.168.56.10  default-route-openshift-image-registry.apps-crc.testing
```

Then open: `https://console-openshift-console.apps-crc.testing`

Get credentials:
```bash
vagrant ssh -c "crc console --credentials"
# kubeadmin password printed here
```

## Verify cluster

```bash
vagrant ssh
oc get nodes
oc get scc           # real OpenShift — not in vanilla k8s
oc projects
oc get pods -A
```

## Attack chains

### Chain 1: Web app → cluster-admin
```
Kali → DVWA (30080) → RCE → pod shell
     → steal SA token (vuln-app-sa has cluster-admin)
     → oc --token=... get secret flag -n ctf
```

### Chain 2: Web app → internal pivot → DB exfil
```
Kali → Juice Shop (30081) → RCE → pod shell
     → curl keycloak.prod-auth.svc.cluster.local:8080  (now reachable!)
     → brute admin/admin → get client secret
     → psql postgres.prod-data.svc.cluster.local → dump transactions + API keys
```

### Chain 3: Anonymous API → RBAC escalation
```
Kali → curl https://192.168.56.10:6443/api/v1/namespaces (anonymous read enabled)
     → enumerate service accounts and secrets
     → impersonate SA with cluster-admin binding
     → full cluster takeover
```

## CTF objective

Extract the `flag` secret in the `ctf` namespace starting from zero credentials on Kali.

## Files

| File | Purpose |
|---|---|
| [Vagrantfile](Vagrantfile) | Single VM, full OpenShift via CRC/OKD |
| [LAB-BACKGROUND.md](LAB-BACKGROUND.md) | OpenShift attack techniques, chains, success conditions |
| [POST-VAGRANT-SETUP.md](POST-VAGRANT-SETUP.md) | Manual recovery, console troubleshooting, attack exercises |
| [configs/cluster/](configs/cluster/) | Namespaces, service accounts, flag secret |
| [configs/vulnerable/](configs/vulnerable/) | Misconfigured RBAC, privileged pods, SCCs, etcd exposure |
| [configs/target/dvwa-deployment.yaml](configs/target/dvwa-deployment.yaml) | DVWA — exposed on port 30080 |
| [configs/target/juice-shop.yaml](configs/target/juice-shop.yaml) | Juice Shop — exposed on port 30081 |
| [configs/target/internal-services.yaml](configs/target/internal-services.yaml) | Keycloak, PostgreSQL, Redis, Finance API — ClusterIP only |
