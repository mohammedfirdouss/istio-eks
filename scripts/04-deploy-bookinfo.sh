#!/usr/bin/env bash
# Step 4: deploy the Bookinfo sample app and expose it through the Istio ingress gateway.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/env.sh

kubectl apply -f "$ISTIO_DIR/samples/bookinfo/platform/kube/bookinfo.yaml"
kubectl apply -f "$ISTIO_DIR/samples/bookinfo/networking/bookinfo-gateway.yaml"
kubectl wait --for=condition=available deployment --all -n default --timeout=600s

# Each pod should show 2/2 containers: the app and its Envoy sidecar.
kubectl get pods -n default

# On EKS the load balancer gets a DNS name, not an IP. DNS can take a few minutes.
HOST=$(kubectl get svc istio-ingressgateway -n istio-system \
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
if [ -n "$HOST" ]; then
  echo "Open: http://$HOST/productpage"
else
  echo "The gateway has no external address yet. Check again with:"
  echo "  kubectl get svc istio-ingressgateway -n istio-system"
fi
