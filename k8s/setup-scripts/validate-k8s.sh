#!/usr/bin/env bash
set -euo pipefail

echo "Validating Kubernetes cluster health for HA deployment..."

echo "Nodes:"
kubectl get nodes -o wide

echo "Node conditions summary:"
kubectl get nodes -o custom-columns=NODE:.metadata.name,STATUS:.status.conditions[-1:].type,CONDITION:.status.conditions[-1:].status

echo "EKS worker labels relevant to topology:"
kubectl get nodes --show-labels | grep topology.kubernetes.io/zone || true

echo "HA namespace resources:"
kubectl get all -n ha-pool

if kubectl get storageclass efs-sc >/dev/null 2>&1; then
  echo "StorageClass efs-sc exists."
else
  echo "Warning: StorageClass efs-sc not found."
fi

echo "Cluster validation complete. Ensure nodes are Ready, pods are distributed across zones, and the EFS storage class is available."
