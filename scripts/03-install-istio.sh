#!/usr/bin/env bash
# Step 3: install the Istio control plane (demo profile) and turn on sidecar injection.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/env.sh

"$ISTIO_DIR/bin/istioctl" install --set profile=demo -y
kubectl label namespace default istio-injection=enabled --overwrite

kubectl get pods -n istio-system
