# VMware vSphere HA Prerequisites and Requirements

## 1. Management Infrastructure

- VMware vCenter Server is required.
- HA must be configured through vCenter, not directly on ESXi hosts.

## 2. Host Compatibility

- ESXi 6.0 or later.
- Consistent hypervisor versions across hosts.
- Compatible CPU architectures where possible.

## 3. Cluster Sizing

- Minimum of two hosts supported.
- Recommended minimum of three hosts for production-quality failover.

## 4. Shared Storage

- VM data must reside on shared storage that is reachable from all hosts.
- Supported storage options:
  - NAS
  - SAN
  - VMware vSAN

## 5. Network Requirements

- Dedicated management network for host and vCenter communication.
- Redundant NICs for reliability.
- Low latency (<10 ms) between ESXi hosts.
- Consistent gateway and DNS resolution.

## 6. HA Configuration Settings

- Host Monitoring: Enabled
- Admission Control: Enabled to reserve failover resources
- VM Monitoring: Recommended for application-level detection
- Monitoring Sensitivity: Choose a value appropriate for environment stability
