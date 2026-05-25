#!/bin/bash
# Example OCFS2 over iSCSI setup for Oracle VM HA

# Install iSCSI initiator utilities
rpm -Uvh iscsi-initiator-utils-*.el5.i386.rpm

# Enable and start iSCSI service
service iscsi start
chkconfig iscsi on

# Discover targets on the storage IP
iscsiadm -m discovery -t sendtargets -p <target-ip>

# Login to the desired target
iscsiadm -m node -T <iqn> -p <target-ip> --login

# Verify new block device mapping
cat /proc/partitions
lsblk

# Partition the disk (example for /dev/sdb)
# parted /dev/sdb mklabel gpt mkpart primary 0% 100%

# Format the shared partition with OCFS2
mkfs.ocfs2 -L ovs_shared -b 4K -C 4K -J size=64M -N 16 /dev/sdb1

# Mount the filesystem on /OVS
mkdir -p /OVS
mount -t ocfs2 /dev/sdb1 /OVS

# Verify mount
mount | grep /OVS
