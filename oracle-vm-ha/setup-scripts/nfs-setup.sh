#!/bin/bash
# Example NFS shared storage setup for Oracle VM HA

# Install NFS client utilities
# On Oracle VM Server, package naming may vary depending on distribution
# yum install -y nfs-utils

# Create mount point for cluster root
mkdir -p /OVS

# Mount the NFS export
mount -t nfs fileserver.example.com:/OVS /OVS

# Persist mount in /etc/fstab
cat <<'EOF' >> /etc/fstab
fileserver.example.com:/OVS /OVS nfs defaults,_netdev 0 0
EOF

# Verify mount
mount | grep /OVS

# Ensure permissions allow Oracle VM Agent access
ls -ld /OVS
