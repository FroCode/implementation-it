#!/bin/bash
# Oracle VM HA cluster creation and validation commands

# 1. Configure cluster on the Server Pool Master
/usr/lib/ovs/ovs-cluster-configure

# 2. Create cluster repository
# For NFS:
# /usr/lib/ovs/ovs-makerepo example.com:/OVS C "cluster root"

# For OCFS2 block device:
# /usr/lib/ovs/ovs-makerepo /dev/sda1 C "cluster root"

# 3. Validate configuration and update /etc/fstab
/usr/lib/ovs/ovs-cluster-check --master --alter-fstab

# 4. Verify cluster root is mounted
mount | grep /OVS

# 5. Check HA configuration status
# This command may vary by Oracle VM version and environment
# Example:
# ovs-agent-status --all

# 6. Enable HA on guest VMs via Oracle VM Manager GUI or CLI
# When using the GUI, set the HA flag on each VM.

# 7. Test failover scenarios by simulating failures on the pool nodes.
# Use monitoring logs and /OVS mount state to confirm automatic recovery.
