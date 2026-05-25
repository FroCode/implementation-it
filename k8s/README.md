# Kubernetes High Availability (HA) Project

This folder implements a Kubernetes-based HA solution that maps Oracle VM HA concepts into a real K8s architecture.

## What is included

- `architecture-plan.md` — HA design, cluster topology, and storage architecture.
- `architecture-diagram.mmd` — Visual architecture diagram.
- `manifests/00-namespace.yaml` — Namespace boundary for HA resources.
- `manifests/01-storageclass.yaml` — EFS-based StorageClass for shared storage.
- `manifests/02-pvc.yaml` — PersistentVolumeClaim on shared storage.
- `manifests/03-deployment.yaml` — HA application deployment with probes and topology spread.
- `manifests/04-service.yaml` — Internal service for the HA workload.
- `manifests/05-poddisruptionbudget.yaml` — PDB for server-pool-level availability.
- `setup-scripts/deploy.sh` — Apply all HA manifests.
- `setup-scripts/validate.sh` — Validate HA resources after deploy.
- `setup-scripts/validate-k8s.sh` — Validate the EKS HA cluster and node state.

## How to use this project

1. Provision the EKS cluster and EFS storage in `terraform/eks/`.
2. Replace placeholders in `manifests/01-storageclass.yaml` with the actual EFS filesystem ID.
3. Run `bash k8s/setup-scripts/deploy.sh` to apply the manifest suite.
4. Run `bash k8s/setup-scripts/validate.sh` to ensure the YAML resources are healthy.
5. Use `k8s/setup-scripts/validate-k8s.sh` for a cluster-level HA validation.

> This project is implemented as a real Kubernetes HA deployment, not a web simulator.
