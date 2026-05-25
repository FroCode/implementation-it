# VMware vSphere High Availability (HA) Architecture Plan

## 1. Project Overview

This project documents the architecture, deployment requirements, and configuration process for VMware vSphere High Availability (HA). The goal is to demonstrate how a resilient ESXi cluster can automatically restart virtual machines when host failures occur.

## 2. Objectives

- Explain VMware HA fundamentals and architecture
- Identify prerequisites for HA deployment
- Define the cluster configuration workflow
- Document verification and testing procedures
- Present best practices for vSphere HA

## 3. VMware vSphere HA Architecture

### 3.1 Core Components

- **VMware vCenter Server**: Central management system required to create and manage HA clusters.
- **ESXi Hosts**: Physical servers running VMware ESXi that host virtual machines.
- **HA Cluster**: Logical group of ESXi hosts configured for automatic VM restart and failover.
- **Fault Domain Manager (FDM)**: HA agent on each host that handles heartbeat monitoring and failover coordination.
- **Shared Storage**: Common datastore accessible to all hosts, such as NAS, SAN, or vSAN.

### 3.2 How VMware HA Works

1. **Failure Detection**: The cluster monitors host health using network heartbeat messages.
2. **Cluster Response**: When a host becomes unreachable, the cluster identifies affected VMs.
3. **Resource Allocation**: HA evaluates remaining host capacity to determine restart targets.
4. **VM Restart**: Affected VMs are automatically restarted on healthy hosts.

VMware HA continues to protect workloads even if vCenter Server is temporarily unavailable, because FDM agents communicate directly between ESXi hosts.

## 4. Requirements for VMware HA Deployment

### 4.1 Management Infrastructure

- VMware vCenter Server is mandatory.
- HA cannot be configured directly on a standalone ESXi host.

### 4.2 Hypervisor Version

- ESXi version 6.0 or later is required.
- Hosts should run compatible versions and consistent configuration.

### 4.3 Cluster Size

- Minimum of two hosts supported, but three or more hosts are recommended.
- A 3-host configuration improves failover capacity and reduces resource exhaustion.

### 4.4 Shared Storage

- All VM files must reside on shared storage accessible by every host.
- Supported storage options include:
  - NAS
  - SAN
  - VMware vSAN

### 4.5 Network Requirements

- Dedicated management network for vCenter and host communication.
- Low latency (<10 ms) between cluster nodes.
- Redundant network interfaces where possible.
- A stable gateway reachable by all hosts.

## 5. Configuring the vSphere HA Cluster

### Step 1: Access vSphere Web Client

- Open a browser and log in to the vCenter Server Web Client.
- Navigate to the `Hosts and Clusters` view.

### Step 2: Create a New Cluster

- Right-click the target datacenter object.
- Select `New Cluster`.
- Provide a cluster name.

### Step 3: Enable vSphere HA

- Select `Turn On vSphere High Availability` in the cluster wizard.
- Optionally configure advanced HA settings after deployment.

### Step 4: Configure HA Monitoring Options

Configure the following options based on your availability needs:

- **Host Monitoring**: Detects failed ESXi hosts and triggers VM restart.
- **Admission Control**: Reserves capacity to support failover.
- **VM Monitoring**: Restarts unresponsive VMs by monitoring VMware Tools heartbeats.
- **Monitoring Sensitivity**: Adjusts detection aggressiveness.

### Step 5: Add Hosts to the Cluster

- Add ESXi hosts to the new cluster.
- Each host installs the HA agent automatically.
- The cluster elects a master host to coordinate HA.
- Remaining hosts function as slaves and share heartbeat status.

## 6. Post-Configuration Verification

### 6.1 Monitor Cluster Status

- Select the HA cluster in vSphere.
- Open the `Monitor` tab.
- Review the cluster health dashboard.

Verify:

- number of connected hosts
- identified master host
- VM protection status
- failover capacity
- memory availability

### 6.2 Review VM Protection Status

- Confirm all critical VMs are protected by HA.
- Ensure shared storage connectivity is healthy.
- Verify resource reservations for failover capacity.

### 6.3 Check Advanced Runtime Metrics

- cluster memory utilization
- CPU availability
- datastore connectivity
- failover resource capacity

## 7. Testing High Availability

Recommended test activities:

- Simulate host failures
- Validate automatic VM restart
- Confirm failover capacity is sufficient
- Verify monitoring alerts fire correctly

Perform these tests at least annually to ensure HA continues to work as expected.

## 8. Advantages of VMware vSphere HA

- Reduces downtime by automatically restarting VMs
- Simplifies infrastructure protection
- Improves business continuity
- Automates recovery without administrator intervention
- Scales easily by adding hosts to the cluster

## 9. Implementation Scripts

This project includes a PowerCLI implementation script to create and configure a vSphere HA cluster with the required settings.

- `setup-scripts/vsphere-ha-powercli.ps1` — Connects to vCenter, creates the HA cluster, adds hosts, and configures admission control and VM monitoring.
- `setup-scripts/vsphere-ha-commands.sh` — Deployment checklist for physical validation and lab execution.
- `setup-scripts/vsphere-ha-requirements.md` — All prerequisite checks for hosts, storage, and networking.

## 10. Deliverables

- `README.md` — project overview and usage instructions
- `architecture-plan.md` — detailed architecture and HA workflow
- `architecture-diagram.mmd` — visual HA cluster diagram
- `setup-scripts/` — practical deployment checklist and commands
- `setup-scripts/vsphere-ha-powercli.ps1` — actual cluster implementation script
