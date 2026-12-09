#!/usr/bin/env bash
# Step 1: create an EKS cluster with 3 t3.medium nodes (takes ~15-20 min).
set -euo pipefail
source "$(dirname "$0")/env.sh"

eksctl create cluster \
  --name "$CLUSTER_NAME" \
  --region "$REGION" \
  --version "$K8S_VERSION" \
  --nodes 3 \
  --node-type t3.medium

kubectl get nodes
