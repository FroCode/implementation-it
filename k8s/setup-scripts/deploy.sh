#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
MANIFEST_DIR="$BASE_DIR/manifests"

echo "Applying Kubernetes HA manifests in namespace ha-pool..."
kubectl apply -f "$MANIFEST_DIR/00-namespace.yaml"
kubectl apply -f "$MANIFEST_DIR/01-storageclass.yaml"
kubectl apply -f "$MANIFEST_DIR/02-pvc.yaml"
kubectl apply -f "$MANIFEST_DIR/05-poddisruptionbudget.yaml"
kubectl apply -f "$MANIFEST_DIR/03-deployment.yaml"
kubectl apply -f "$MANIFEST_DIR/04-service.yaml"

echo "Waiting for deployment rollout..."
kubectl rollout status deployment/ha-demo -n ha-pool

echo "Kubernetes HA deployment complete."
