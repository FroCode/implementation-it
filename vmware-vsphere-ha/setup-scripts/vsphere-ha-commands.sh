#!/bin/bash
# VMware vSphere HA configuration and validation checklist

# 1. Verify vCenter connectivity
# Ensure the vSphere Web Client is reachable from your browser.
# Example: https://<vcenter-host>/ui

# 2. Ensure ESXi hosts meet version requirements
# All hosts should run ESXi 6.0 or later.
# Use the vSphere host summary page to confirm.

# 3. Confirm shared storage access
# All hosts must see the same datastore.
# Check via vSphere Storage view or host Datastores tab.

# 4. Create cluster in vCenter
# - Right-click Datacenter -> New Cluster
# - Enable vSphere HA

# 5. Configure HA options
# - Host Monitoring: Enabled
# - Admission Control: Enabled
# - VM Monitoring: Optional but recommended
# - Monitoring Sensitivity: Set based on environment

# 6. Add hosts to cluster
# - Add ESXi hosts to the new cluster
# - Allow installation of the HA agent on each host

# 7. Validate cluster status
# In vSphere, check:
# - Connected hosts count
# - Master host election
# - HA agent status on each host
# - VM protection status

# 8. Run post-configuration checks
# Example steps:
# - Simulate a host failure in a lab environment
# - Confirm VMs restart on remaining hosts
# - Review the cluster monitor for failover capacity

# 9. Review network and storage health
# Ensure management network latency is low and redundant.
# Verify shared datastore connectivity.

# 10. Document the design
# Record the HA cluster configuration, host versions, datastore paths, and failover policy.
