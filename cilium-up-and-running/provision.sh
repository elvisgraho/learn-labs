#!/usr/bin/env bash
set -euo pipefail

CILIUM_CLI_VERSION="v0.18.7"
HUBBLE_VERSION="v1.16.4"
KIND_VERSION="v0.27.0"
HELM_VERSION="v3.17.3"
KUBECTL_VERSION="v1.33.0"
YQ_VERSION="v4.44.3"

export DEBIAN_FRONTEND=noninteractive

echo "==> System update"
apt-get update -qq
apt-get install -y -qq curl ca-certificates apt-transport-https gnupg lsb-release git jq mkcert net-tools

# --- Docker ---
echo "==> Docker"
if ! command -v docker &>/dev/null; then
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  chmod a+r /etc/apt/keyrings/docker.gpg
  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
    > /etc/apt/sources.list.d/docker.list
  apt-get update -qq
  apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin
fi
usermod -aG docker vagrant
systemctl enable --now docker

# --- yq ---
echo "==> yq ${YQ_VERSION}"
curl -fsSLo /usr/local/bin/yq \
  "https://github.com/mikefarah/yq/releases/download/${YQ_VERSION}/yq_linux_amd64"
chmod +x /usr/local/bin/yq

# --- kubectl ---
echo "==> kubectl ${KUBECTL_VERSION}"
curl -fsSLo /usr/local/bin/kubectl \
  "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl"
chmod +x /usr/local/bin/kubectl

# --- kind ---
echo "==> kind ${KIND_VERSION}"
curl -fsSLo /usr/local/bin/kind \
  "https://kind.sigs.k8s.io/dl/${KIND_VERSION}/kind-linux-amd64"
chmod +x /usr/local/bin/kind

# --- helm ---
echo "==> helm ${HELM_VERSION}"
curl -fsSL https://get.helm.sh/helm-${HELM_VERSION}-linux-amd64.tar.gz \
  | tar -xz --strip-components=1 -C /usr/local/bin linux-amd64/helm

# --- cilium-cli ---
echo "==> cilium-cli ${CILIUM_CLI_VERSION}"
curl -fsSL "https://github.com/cilium/cilium-cli/releases/download/${CILIUM_CLI_VERSION}/cilium-linux-amd64.tar.gz" \
  | tar -xz -C /usr/local/bin

# --- hubble-cli ---
echo "==> hubble ${HUBBLE_VERSION}"
curl -fsSL "https://github.com/cilium/hubble/releases/download/${HUBBLE_VERSION}/hubble-linux-amd64.tar.gz" \
  | tar -xz -C /usr/local/bin

# --- Shell ergonomics for vagrant user ---
cat >> /home/vagrant/.bashrc <<'EOF'

export KUBECONFIG=/home/vagrant/.kube/config
alias k=kubectl
alias kgp="kubectl get pods -A"
alias kgn="kubectl get nodes"
complete -o default -F __start_kubectl k
EOF

echo "==> Provision complete."
echo "    Versions:"
docker  --version
kubectl version --client --short 2>/dev/null || kubectl version --client
kind    --version
helm    version --short
cilium  version --client
hubble  version
yq      --version
