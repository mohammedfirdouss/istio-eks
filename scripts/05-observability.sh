#!/usr/bin/env bash
# Step 5: install Kiali, Prometheus, Grafana and Jaeger, and expose Kiali with a load balancer.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/env.sh

kubectl apply -f "$ISTIO_DIR/samples/addons"
kubectl rollout status deployment/kiali -n istio-system --timeout=300s

# Same as `kubectl edit svc/kiali -n istio-system` and changing ClusterIP to LoadBalancer.
kubectl patch svc kiali -n istio-system -p '{"spec":{"type":"LoadBalancer"}}'

kubectl get svc -n istio-system
echo "Kiali will be at http://<kiali EXTERNAL-IP>:20001 once the load balancer is ready."
