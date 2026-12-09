# Istio Service Mesh on Amazon EKS

Create an EKS cluster, install Istio, deploy the Bookinfo sample app, turn on observability (Kiali, Prometheus, Grafana, Jaeger) and enforce mTLS.

Pinned versions: **Istio 1.32.1** on **EKS / Kubernetes 1.35** (Istio 1.32 supports Kubernetes 1.33–1.37).

## Prerequisites

- AWS account, with credentials set up (`aws configure` or `aws login`)
- [awscli](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
- [kubectl](https://kubernetes.io/docs/tasks/tools/)
- [eksctl](https://eksctl.io/installation/)
- [istioctl](https://istio.io/latest/docs/setup/getting-started/#download) (step 2 downloads it for you)
- (Optional) [helm](https://helm.sh/docs/intro/install/)

On macOS:

```bash
brew install awscli kubectl eksctl istioctl helm
aws sts get-caller-identity   # check your credentials work
```

In AWS CloudShell, eksctl is not installed by default:

```bash
curl -sLO "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_Linux_amd64.tar.gz"
tar -xzf eksctl_Linux_amd64.tar.gz
sudo mv eksctl /usr/local/bin/
```

Settings live in [`scripts/env.sh`](scripts/env.sh). Override any of them with environment variables, for example `REGION=us-east-1 ./scripts/01-create-cluster.sh`.

> **Cost:** the EKS control plane, 3 × t3.medium nodes and the load balancers cost money while they run. Run [cleanup](#cleanup) when you are done.

## Test locally first (free)

Steps 2–6 are plain Kubernetes and Istio, so you can try them on a local [kind](https://kind.sigs.k8s.io/) cluster before paying for EKS:

```bash
brew install kind   # and have Docker running
./scripts/local-test.sh
```

It creates a kind cluster on Kubernetes 1.35, runs steps 2–6, then checks that Bookinfo loads through the gateway, Kiali answers, and a plain-text call from outside the mesh is refused. It deletes the cluster at the end (`KEEP=1` keeps it).

What it can't test: step 1 (eksctl and the AWS side) and the AWS load balancers. kind uses port-forwards instead. LocalStack can emulate EKS, but only on its Ultimate, Enterprise or Student plans (not the free Hobby plan), and it runs a local k3d cluster underneath, so kind covers the same ground for free.

## Step 1: Create an EKS cluster

```bash
./scripts/01-create-cluster.sh
```

This runs `eksctl create cluster` (3 × t3.medium nodes in `ap-south-1`), which also updates your kubeconfig. It takes about 15–20 minutes. Check that the nodes are up:

```bash
kubectl get nodes
```

## Step 2: Download Istio

```bash
./scripts/02-download-istio.sh
export PATH=$PWD/istio-1.32.1/bin:$PATH
istioctl version
```

This downloads Istio 1.32.1 into `istio-1.32.1/` (git-ignored). The folder holds `istioctl` plus the `samples/` used in the next steps.

## Step 3: Install the Istio control plane

```bash
./scripts/03-install-istio.sh
```

This installs Istio with the `demo` profile (good for learning) and labels the `default` namespace with `istio-injection=enabled`, so new pods there get an Envoy sidecar. Check the components:

```bash
kubectl get pods -n istio-system
```

You should see `istiod`, `istio-ingressgateway` and `istio-egressgateway` running.

## Step 4: Deploy the Bookinfo sample app

```bash
./scripts/04-deploy-bookinfo.sh
```

This applies Istio's Bookinfo app and its Gateway/VirtualService from `istio-1.32.1/samples/bookinfo/`, then prints the URL. To find it yourself:

```bash
kubectl get svc istio-ingressgateway -n istio-system
```

Open `http://<EXTERNAL-IP>/productpage` in your browser. On EKS, `EXTERNAL-IP` is an AWS load balancer DNS name; it can take a few minutes to resolve. Refresh the page a few times to see the reviews switch between v1 (no stars), v2 (black stars) and v3 (red stars).

## Step 5: Turn on observability

| Tool | What it does |
| --- | --- |
| Kiali | Shows service-to-service traffic, mTLS status, and helps debug mesh config |
| Prometheus | Collects request count, latency and error metrics from the Envoy sidecars |
| Grafana | Prebuilt dashboards on top of the Prometheus metrics |
| Jaeger | Distributed tracing across services |

```bash
./scripts/05-observability.sh
```

This applies everything in `istio-1.32.1/samples/addons` and changes the Kiali service from `ClusterIP` to `LoadBalancer`. Get its address and browse to it:

```bash
kubectl get svc kiali -n istio-system
# http://<EXTERNAL-IP>:20001
```

Send some traffic so the graph has something to show:

```bash
for i in $(seq 1 100); do curl -s -o /dev/null "http://<bookinfo-host>/productpage"; done
```

If you'd rather not expose Kiali publicly, skip the load balancer and run `istioctl dashboard kiali` (also `grafana`, `jaeger`, `prometheus`) to open it through a local port-forward.

## Step 6: Secure traffic with mTLS

```bash
./scripts/06-enable-mtls.sh
```

This applies [`manifests/peer-authentication.yaml`](manifests/peer-authentication.yaml), a `PeerAuthentication` with `mode: STRICT`. Workloads in `default` now only accept mutually authenticated, encrypted traffic from other sidecars. The Bookinfo page still works because the ingress gateway also speaks mTLS. In Kiali, the graph shows a lock on each edge (turn on **Display → Security**).

To prove plain-text traffic is refused, call a service from a pod with no sidecar:

```bash
kubectl create ns no-mesh
kubectl run curl -n no-mesh --image=curlimages/curl --restart=Never --rm -it -- \
  curl -sS http://productpage.default:9080/productpage
# fails with "Connection reset by peer"
kubectl delete ns no-mesh
```

## Cleanup

```bash
./scripts/cleanup.sh
```

This deletes the Kiali and ingress gateway load balancers, then runs `eksctl delete cluster`. Check the EC2 → Load Balancers page in the AWS console afterwards to make sure nothing is left.

## Production tips

- Set CPU and memory requests/limits for sidecars.
- Use managed node groups. Consider Fargate only for selected stateless workloads (no DaemonSets there).
- Upgrade Istio with [revisions](https://istio.io/latest/docs/setup/upgrade/canary/) (canary upgrades), not in place.
- Use the `default` or `minimal` profile, not `demo`, which is tuned for learning.
- Apply security policies (`PeerAuthentication`, `AuthorizationPolicy`) per namespace.
- Monitor the control plane (`istiod`) health and the proxy config sync status (`istioctl proxy-status`).
- Run failure drills regularly.

## Next steps

- Install with Helm or Terraform instead of `istioctl`
- Add the mesh to a CI/CD pipeline
- Fine-grained `AuthorizationPolicy` rules
- Traffic shifting, canary releases, retries and fault injection
