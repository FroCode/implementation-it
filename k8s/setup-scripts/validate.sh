#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"

kubectl get namespace ha-pool
kubectl get storageclass efs-sc
kubectl get pvc -n ha-pool
kubectl get deploy -n ha-pool
kubectl get pods -n ha-pool
kubectl get pdb -n ha-pool

echo "Validation complete. Check if all pods are Ready and PVC is Bound."
