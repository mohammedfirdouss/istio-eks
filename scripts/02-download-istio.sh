#!/usr/bin/env bash
# Step 2: download Istio (istioctl, samples and addons) into ./istio-<version>.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/env.sh

if [ ! -d "$ISTIO_DIR" ]; then
  curl -sL https://istio.io/downloadIstio | ISTIO_VERSION="$ISTIO_VERSION" sh -
fi

"$ISTIO_DIR/bin/istioctl" version --remote=false
