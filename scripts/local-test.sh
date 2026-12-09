#!/usr/bin/env bash
# Run steps 2-6 on a local kind cluster (free, no AWS) and check that they work.
# Needs Docker and kind. Set KEEP=1 to keep the cluster afterwards.
set -euo pipefail
cd "$(dirname "$0")/.."

kind create cluster --name istio-local --image kindest/node:v1.35.8
trap '[ "${KEEP:-}" = 1 ] || kind delete cluster --name istio-local' EXIT

./scripts/02-download-istio.sh
./scripts/03-install-istio.sh
./scripts/04-deploy-bookinfo.sh
./scripts/05-observability.sh
./scripts/06-enable-mtls.sh

# kind has no cloud load balancer, so reach the gateway and Kiali through port-forwards.
kubectl port-forward -n istio-system svc/istio-ingressgateway 8080:80 >/dev/null &
kubectl port-forward -n istio-system svc/kiali 20001:20001 >/dev/null &
trap 'kill $(jobs -p) 2>/dev/null; [ "${KEEP:-}" = 1 ] || kind delete cluster --name istio-local' EXIT
sleep 5

echo "--- Bookinfo through the gateway (mTLS on)"
curl -sf http://localhost:8080/productpage | grep -o "<title>.*</title>"

echo "--- Kiali"
curl -sf -o /dev/null -w "HTTP %{http_code}\n" http://localhost:20001/kiali/

echo "--- Plain-text call from outside the mesh (should be refused)"
kubectl create namespace no-mesh --dry-run=client -o yaml | kubectl apply -f -
kubectl run curl -n no-mesh --image=curlimages/curl --restart=Never --command -- sleep 3600
kubectl wait -n no-mesh pod/curl --for=condition=Ready --timeout=300s
if out=$(kubectl exec -n no-mesh curl -- curl -sS --max-time 10 \
  http://productpage.default:9080/productpage 2>&1 >/dev/null); then
  echo "FAIL: plain-text request got through"; exit 1
fi
echo "$out" | grep -q "reset by peer" || { echo "FAIL: unexpected error: $out"; exit 1; }
echo "OK: refused ($out)"

echo "All checks passed."
