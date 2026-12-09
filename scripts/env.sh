# Shared settings. Override any of them with environment variables.
# shellcheck disable=SC2034
CLUSTER_NAME="${CLUSTER_NAME:-istio-eks-demo}"
REGION="${REGION:-ap-south-1}"
K8S_VERSION="${K8S_VERSION:-1.35}"
ISTIO_VERSION="${ISTIO_VERSION:-1.32.1}"
ISTIO_DIR="istio-${ISTIO_VERSION}"
