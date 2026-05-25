# Kubernetes HA Architecture Plan

## 1. Overview

This project applies Kubernetes HA patterns to a server-pool-style architecture. It uses an EKS cluster with Amazon EFS as shared storage to implement the same high availability concepts found in Oracle VM HA.

## 2. Architecture Mapping

- **Namespace** = Oracle VM Server Pool
- **PodDisruptionBudget** = Server pool HA policy
- **Deployment replicas + topologySpreadConstraints** = Distributed guest placement across failure domains
- **Readiness/Liveness probes** = Guest-level health monitoring
- **EFS shared filesystem** = Shared cluster root (`/OVS` equivalent)
- **Kubernetes node leases** = Heartbeat and failure detection

## 3. Requirements

- EKS cluster with at least 3 worker nodes across 3 AZs
- Amazon EFS filesystem with mount targets in each AZ
- AWS EFS CSI driver installed on the cluster
- Shared storage accessible to every node
- Low-latency, redundant networking between nodes

## 4. Storage Design

This implementation uses EFS as the shared storage backend, matching Oracle VM HA's NFS-based cluster root:

- EFS = shared repository accessible by all pods
- ReadWriteMany access mode = concurrent mount by all cluster nodes
- Access Point isolates application data under `/data`

## 5. HA Workload Design

The HA application workload is deployed as a Kubernetes Deployment with:

- 3 replicas for minimum availability
- PodDisruptionBudget requiring at least 2 pods available
- topologySpreadConstraints across topology.kubernetes.io/zone
- readiness and liveness probes for automatic pod restart
- shared PVC on EFS for stateful data access

## 6. Deployment Flow

1. Create namespace `ha-pool`.
2. Create EFS StorageClass and PVC.
3. Deploy the HA application.
4. Create the service and PodDisruptionBudget.
5. Validate pod readiness, PVC binding, and storage access.

## 7. Validation

After deployment:

- Confirm the HA deployment has all replicas available.
- Confirm pods are scheduled across separate AZs.
- Confirm the PDB is active and prevents unsafe disruption.
- Confirm the PVC is Bound to the EFS-backed PV.

## 8. Best Practices

- Use `ReadWriteMany` storage for shared application state.
- Keep at least 3 replicas and 3 AZs for fault domain separation.
- Test node failure scenarios regularly.
- Use PodDisruptionBudget and rollout strategies to maintain uptime.
