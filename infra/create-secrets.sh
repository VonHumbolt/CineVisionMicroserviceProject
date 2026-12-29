#!/usr/bin/env bash
# Creates the app's passwords directly in the cluster, with random values.
# Run once, before the first deployment. Nothing is written to a file.
set -euo pipefail

export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/cinevision.yaml}"
NAMESPACE="${1:-cinevision}"

kubectl get namespace "$NAMESPACE" >/dev/null 2>&1 || kubectl create namespace "$NAMESPACE"

# Existing secrets are kept: PostgreSQL stores its password on first start,
# so a new value would lock the app out.
if ! kubectl -n "$NAMESPACE" get secret eureka-login >/dev/null 2>&1; then
  kubectl -n "$NAMESPACE" create secret generic eureka-login \
    --from-literal=EUREKA_USER=eureka \
    --from-literal=EUREKA_PASSWORD="$(openssl rand -hex 16)"
fi
if ! kubectl -n "$NAMESPACE" get secret database-login >/dev/null 2>&1; then
  kubectl -n "$NAMESPACE" create secret generic database-login \
    --from-literal=DB_PASSWORD="$(openssl rand -hex 16)"
fi
kubectl -n "$NAMESPACE" get secrets
