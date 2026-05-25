# Oracle VM High Availability (HA) Architecture Plan

## 1. Project Overview

Oracle VM HA is a clustered failover mechanism that keeps virtual machines running when a physical Oracle VM Server host fails, restarts, or becomes unreachable. This project documents the architecture, storage configuration, cluster creation, HA enablement, failover behavior, and recovery scenarios for Release 2.1.

## 2. Objectives

- Document Oracle VM HA architecture and requirements
- Define shared storage design for HA
- Provide cluster creation and validation procedures
- Describe HA enablement for both server pool and guest VMs
- Explain failover scenarios and recovery flows
- Present a clear architecture diagram for review

## 3. Oracle VM HA Architecture

### 3.1 Core Components

- **Oracle VM Manager**: Central management plane that orchestrates HA, configures cluster state, and issues failover decisions.
- **Server Pool Master**: Authoritative node that manages server pool health and guest placement.
- **Oracle VM Servers**: Physical hosts running Oracle VM Server software and Oracle VM Agent.
- **Shared Storage**: Common VM repository mounted on all hosts at `/OVS`.
- **Heartbeat Mechanism**: Health monitoring to detect failed nodes and avoid split-brain.

### 3.2 HA Requirements

1. A clustered server pool
2. Shared storage accessible by all Oracle VM Servers
3. Cluster root mounted at `/OVS`
4. Oracle VM Server Release 2.1.2 or higher on each host
5. HA enabled at the server pool level and on each guest VM

> Note: HA will not function unless both the server pool and the individual guest are HA-enabled.

## 4. Shared Storage Design

### 4.1 Supported Options

- **OCFS2 over iSCSI** — block storage over IP, shared cluster filesystem
- **OCFS2 over SAN** — block storage via Fibre Channel or iSCSI SAN
- **NFS** — file-level shared storage for the cluster root

### 4.2 Storage Requirements

- All VM disk images must reside on shared storage
- Local storage is not supported for HA
- Shared cluster root must be consistently mounted on each server at `/OVS`

### 4.3 OCFS2 on iSCSI Example Workflow

1. Install initiator package:
   ```bash
   rpm -Uvh iscsi-initiator-utils-<version>.el5.i386.rpm
   ```
2. Start iSCSI service:
   ```bash
   service iscsi start
   ```
3. Discover targets:
   ```bash
   iscsiadm -m discovery -t sendtargets -p <target-ip>
   ```
4. Remove unwanted targets:
   ```bash
   iscsiadm -m node -p <ip> -T <iqn> -o delete
   ```
5. Verify block devices:
   ```bash
   cat /proc/partitions
   ```
6. Partition the disk and format:
   ```bash
   mkfs.ocfs2 -L mylabel -b 4K -C 4K -J size=64M -N 16 /dev/sdb1
   ```

### 4.4 NFS Example Cluster Root

The cluster root may use an NFS export such as:

```text
fileserver.example.com:/OVS
```

Advantages:

- Simpler configuration
- Easier management
- Lower operational complexity

## 5. Cluster Creation Procedures

### 5.1 NFS Cluster Creation

On the Server Pool Master:

1. Configure cluster:
   ```bash
   /usr/lib/ovs/ovs-cluster-configure
   ```
2. Create the shared repository:
   ```bash
   /usr/lib/ovs/ovs-makerepo example.com:/OVS C "cluster root"
   ```
3. Validate and update fstab:
   ```bash
   /usr/lib/ovs/ovs-cluster-check --master --alter-fstab
   ```

This process:

- ensures the cluster root is configured
- updates `/etc/fstab`
- creates a backup in `/tmp`
- verifies the cluster setup

### 5.2 OCFS2 Cluster Creation

1. Format shared partition:
   ```bash
   mkfs.ocfs2 -L mylabel -b 4K -C 4K -J size=64M -N 16 /dev/sda1
   ```
2. Configure cluster:
   ```bash
   /usr/lib/ovs/ovs-cluster-configure
   ```
3. Create shared repository:
   ```bash
   /usr/lib/ovs/ovs-makerepo /dev/sda1 C "cluster root"
   ```
4. Validate configuration:
   ```bash
   /usr/lib/ovs/ovs-cluster-check --master --alter-fstab
   ```

## 6. Enabling HA

### 6.1 Server Pool Level

- Login to Oracle VM Manager
- Enable HA for the target server pool
- Oracle VM Agent configures cluster settings, heartbeat resources, and propagates HA configuration to all hosts

### 6.2 Guest Level

- Enable HA when creating a VM, or
- Modify an existing VM and set the HA flag

Only after both levels are enabled can HA be fully active.

## 7. Heartbeat and Cluster Root

### 7.1 NFS Heartbeat

- Uses a heartbeat file such as `/OVS/.server_pool_hb`
- Detects failed nodes and prevents split-brain when a node becomes unreachable

### 7.2 OCFS2 Heartbeat

- Built into the OCFS2 filesystem
- Provides distributed cluster health monitoring without separate heartbeat file management

## 8. Failover Scenarios

### Scenario 1 — Host Restart via Oracle VM Manager

- Administrator is prompted to migrate guests before restart
- Any guests not migrated are automatically restarted on available hosts

### Scenario 2 — Host Restart via Command Line

- Oracle VM Agent detects node restart
- Affected guests are restarted on another healthy server automatically

### Scenario 3 — Unexpected Host Failure

- Heartbeat timeout indicates failure
- Running guests are restarted on remaining available servers

### Scenario 4 — No Available Servers

- Guests remain powered off until a server rejoins the pool
- Automatic restart occurs once availability returns

## 9. Master Failure Limitation

If the Server Pool Master fails:

- HA is disrupted until cluster recovery or master re-election completes
- This demonstrates the need for redundant management infrastructure

## 10. Design Considerations

| Component | Recommendation |
|---|---|
| Storage | Shared SAN or high-availability NFS |
| Networking | Redundant paths with separate management and storage networks |
| Cluster Size | Minimum 3 nodes |
| Quorum | Odd number of voting nodes |
| Backup | Separate disaster recovery plan |

## 11. Best Practices

- Use redundant network interfaces for storage, management, and heartbeat traffic
- Deploy enterprise SAN or redundant NAS
- Keep management and storage networks separate
- Maintain consistent `/OVS` mount configuration across all servers
- Test failover scenarios regularly
- Monitor cluster health and shared storage proactively

## 12. Limitations

- Requires shared storage
- Master failure affects HA operation
- Local storage is unsupported
- Older Oracle VM releases are incompatible
- Not a disaster recovery solution for site-wide failures

## 13. Deliverables

This project contains:

- `README.md` — project overview and usage
- `architecture-plan.md` — full Oracle VM HA design plan
- `architecture-diagram.mmd` — visual architecture definition
- `setup-scripts/` — example install and cluster setup commands
- `cluster-commands.sh` — integration-ready command flow for cluster deployment
