#!/usr/bin/env bash
# Step 6: require mutual TLS for all traffic to workloads in the default namespace.
set -euo pipefail
cd "$(dirname "$0")/.."

kubectl apply -n default -f manifests/peer-authentication.yaml
kubectl get peerauthentication -n default
