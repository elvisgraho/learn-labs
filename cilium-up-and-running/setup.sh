#!/usr/bin/env bash
set -euo pipefail

CILIUM_VERSION="1.18.4"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Prereq checks ---
for bin in docker kind kubectl helm cilium hubble; do
  command -v "$bin" >/dev/null 2>&1 || { echo "[MISSING] $bin not found. Install it first."; exit 1; }
done
echo "[OK] All prerequisites found."

# apply gateway api
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.5.1/standard-install.yaml

# --- Cluster ---
if kind get clusters 2>/dev/null | grep -q '^kind$'; then
  echo "[SKIP] kind cluster 'kind' already exists."
else
  echo "[+] Creating kind cluster..."
  kind create cluster --config "$SCRIPT_DIR/base/kind.yaml"
fi

kubectl cluster-info --context kind-kind

# --- Helm repo ---
helm repo add cilium https://helm.cilium.io/ >/dev/null
helm repo update >/dev/null

# --- Install Cilium ---
if helm status cilium -n kube-system >/dev/null 2>&1; then
  echo "[SKIP] Cilium already installed."
else
  echo "[+] Installing Cilium v${CILIUM_VERSION}..."
  helm install cilium cilium/cilium \
    -n kube-system \
    --version "$CILIUM_VERSION" \
    --values "$SCRIPT_DIR/base/helm-values.yaml"
fi

echo "[+] Waiting for Cilium to become ready..."
cilium status --wait

echo ""
echo "=== Cluster ready ==="
kubectl get nodes
echo ""
echo "Run: cilium status"
echo "Run: kubectl port-forward -n kube-system svc/hubble-ui 12000:80 --address 0.0.0.0 &"
echo "     cilium hubble port-forward &"
echo "     → Hubble UI with live flows at http://localhost:12000 from host browser"
echo "Run: hubble observe --follow        → CLI flow stream (requires hubble port-forward)"
