# Cilium Up and Running — Lab Environment

Book: *Cilium Up and Running* (O'Reilly)

## Host Prerequisites

Only two things needed on your Windows machine:

| Tool | Download |
|------|----------|
| VMware Workstation | (already installed) |
| Vagrant VMware plugin | `vagrant plugin install vagrant-vmware-desktop` |
| Vagrant | https://developer.hashicorp.com/vagrant/downloads |

Everything else (Docker, kind, kubectl, helm, cilium-cli, hubble-cli) is installed
**inside the VM** by `provision.sh`.

## Quick Start

```bash
cd learn-labs/cilium-up-and-running

vagrant up          # ~10 min first time (downloads box + installs tools)
vagrant ssh

# Inside the VM:
cd ~/cilium-lab
bash setup.sh       # kind cluster + Cilium + Hubble relay + Hubble UI
```

## Layout

```
cilium-up-and-running/
├── Vagrantfile         # Ubuntu 22.04, 4 CPU / 8 GB RAM
├── provision.sh        # installs all tooling into the VM
├── setup.sh            # spins up base cluster (run inside VM)
├── teardown.sh         # deletes kind cluster (run inside VM)
└── base/               # shared base — all chapters start from here
    ├── kind.yaml       # 1 control-plane + 2 workers, no default CNI
    └── helm-values.yaml  # Cilium + Hubble relay + Hubble UI (VXLAN, k8s IPAM)
```

Each chapter folder you add later should contain only the incremental changes
(extra helm values, manifests, policies) on top of the `base/` cluster.

## VM Specs

| Setting | Value |
|---------|-------|
| Box | bento/ubuntu-22.04 |
| CPUs | 4 |
| RAM | 8192 MB |
| Synced folder | `.` → `/home/vagrant/cilium-lab` |
| Forwarded port | 12000 (Hubble UI → http://localhost:12000) |

## Daily Workflow

```bash
vagrant up          # start VM
vagrant ssh         # shell into VM
vagrant halt        # suspend VM (preserves cluster state)
vagrant destroy -f  # nuke everything
```

## Key Commands (inside VM)

```bash
# Cluster + Cilium health
cilium status
kubectl get nodes

# Hubble CLI
cilium hubble port-forward &    # binds :4245 (relay) + :12000 (UI)
hubble status
hubble observe --follow
hubble observe --from-pod <name>
hubble observe -t policy-verdict

# Hubble UI  (forwarded to host at localhost:12000)
cilium hubble ui &

# Connectivity smoke test
cilium connectivity test

# Tear down kind cluster only
bash ~/cilium-lab/teardown.sh
```

## Notes

- Nodes show `NotReady` until Cilium installs — expected, no CNI yet
- Pod CIDRs: worker → `10.244.1.0/24`, worker2 → `10.244.2.0/24`
- Cilium + Hubble pinned to `1.18.4` (matches book)
- `k` aliased to `kubectl` inside the VM
