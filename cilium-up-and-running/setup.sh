#!/usr/bin/env bash
set -euo pipefail

CILIUM_VERSION="1.18.4"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Prereq checks ---
for bin in docker kind kubectl helm cilium hubble wget; do
  command -v "$bin" >/dev/null 2>&1 || { echo "[MISSING] $bin not found. Install it first."; exit 1; }
done
echo "[OK] All prerequisites found."

# --- Cluster ---
if kind get clusters 2>/dev/null | grep -q '^kind$'; then
  echo "[SKIP] kind cluster 'kind' already exists."
else
  echo "[+] Creating kind cluster..."
  kind create cluster --config "$SCRIPT_DIR/base/kind.yaml"
fi

kubectl cluster-info --context kind-kind

# --- Gateway API CRDs ---
GATEWAY_API_VERSION="v1.2.0"
GATEWAY_API_MANIFEST="$SCRIPT_DIR/gateway-release.yaml"
GATEWAY_API_TLSROUTE_MANIFEST="$SCRIPT_DIR/gateway-tlsroute.yaml"

echo "[+] Applying Gateway API CRDs ${GATEWAY_API_VERSION}..."
# wget -O "$GATEWAY_API_MANIFEST" \
#   "https://github.com/kubernetes-sigs/gateway-api/releases/download/${GATEWAY_API_VERSION}/standard-install.yaml"
kubectl apply -f "$GATEWAY_API_MANIFEST"

echo "[+] Applying Gateway API experimental TLSRoute CRD ${GATEWAY_API_VERSION}..."
# wget -O "$GATEWAY_API_TLSROUTE_MANIFEST" \
#   "https://raw.githubusercontent.com/kubernetes-sigs/gateway-api/${GATEWAY_API_VERSION}/config/crd/experimental/gateway.networking.k8s.io_tlsroutes.yaml"
kubectl apply -f "$GATEWAY_API_TLSROUTE_MANIFEST"

# --- Helm repo ---
helm repo add cilium https://helm.cilium.io/ >/dev/null
helm repo update >/dev/null

# --- Install Cilium ---
if helm status cilium -n kube-system >/dev/null 2>&1; then
  echo "[+] Cilium already installed; upgrading with current values..."
  helm upgrade cilium cilium/cilium \
    -n kube-system \
    --version "$CILIUM_VERSION" \
    --values "$SCRIPT_DIR/base/helm-values.yaml"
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
