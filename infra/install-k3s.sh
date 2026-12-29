#!/usr/bin/env bash
# Installs k3s in the VM and copies its access file to this laptop.
# Run after create-vm.sh. Uses sudo inside the VM only.
set -euo pipefail

K3S_VERSION=v1.37.4+k3s1
IP=192.168.122.50
KEY="$HOME/.ssh/cinevision_vm"
KUBECONFIG_FILE="$HOME/.kube/cinevision.yaml"

vm() { ssh -i "$KEY" -o IdentitiesOnly=yes "devops@$IP" "$@"; }

echo "1. Install k3s $K3S_VERSION in the VM"
vm "curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION='$K3S_VERSION' sh -"

echo "2. Copy the access file, using the VM's address instead of 127.0.0.1"
# This file gives full control of the cluster. Never commit it.
mkdir -p "$HOME/.kube"
umask 077
CONFIG="$(vm sudo cat /etc/rancher/k3s/k3s.yaml)"
echo "$CONFIG" | sed "s/127\.0\.0\.1/$IP/" > "$KUBECONFIG_FILE"
chmod 600 "$KUBECONFIG_FILE"

echo "3. Wait until the node is ready"
export KUBECONFIG="$KUBECONFIG_FILE"
until kubectl get nodes 2>/dev/null | grep -q cinevision-k3s; do sleep 2; done
kubectl wait --for=condition=Ready node/cinevision-k3s --timeout=90s

echo "Done. Use it with: export KUBECONFIG=$KUBECONFIG_FILE"
