#!/usr/bin/env bash
# Delete the load balancers, then the whole EKS cluster, so nothing keeps costing money.
set -euo pipefail
source "$(dirname "$0")/env.sh"

# Remove LoadBalancer services first so their AWS load balancers are deleted cleanly.
kubectl delete svc kiali istio-ingressgateway -n istio-system --ignore-not-found

eksctl delete cluster --name "$CLUSTER_NAME" --region "$REGION" --wait
