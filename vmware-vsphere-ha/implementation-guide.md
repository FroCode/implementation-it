# VMware vSphere HA Implementation Guide

This guide describes the implementation steps required to configure VMware vSphere High Availability in a production-style cluster.

## 1. Prerequisite Validation

- Ensure VMware vCenter Server is available and reachable.
- Confirm ESXi hosts are running VMware ESXi 6.0 or later.
- Verify all hosts are connected to the same shared datastore.
- Confirm management networking is redundant and low latency.
- Check that DNS and gateway connectivity is stable for all hosts.

## 2. Create the HA Cluster in vCenter

1. Open the vSphere Web Client.
2. Navigate to the `Hosts and Clusters` view.
3. Right-click the target datacenter and choose `New Cluster`.
4. Provide a descriptive cluster name.
5. Enable `Turn On vSphere High Availability`.

## 3. Add ESXi Hosts to the Cluster

1. Right-click the new cluster.
2. Select `Add Hosts`.
3. Add each ESXi host by DNS name or IP address.
4. Provide credentials and confirm the HA agent installation.

## 4. Configure HA Settings

- Enable Host Monitoring.
- Enable Admission Control.
- Set Admission Control policy to `Percentage` or `Host failures cluster tolerates`.
- Configure VM Monitoring if workload-level restart detection is desired.
- Adjust monitoring sensitivity to balance detection speed with false-positive risk.

## 5. Validate Shared Storage

- Confirm the shared datastore is visible from every cluster host.
- Ensure datastores are mounted and accessible.
- Verify that the same VM files are visible to all hosts.

## 6. Verify Cluster Health

- In the cluster view, open the `Monitor` tab.
- Confirm:
  - Connected host count
  - Master host election
  - HA status of every host
  - VM protection status
  - Failover capacity and resource availability

## 7. Test Failover Behavior

- Simulate a host failure in a lab environment.
- Confirm that affected VMs restart automatically on healthy hosts.
- Validate that failover capacity remains sufficient.
- Review HA alert messages and event logs.

## 8. Scripted Implementation

Use the PowerCLI script in `setup-scripts/vsphere-ha-powercli.ps1` to automate the cluster creation and HA configuration steps.

Example usage:

```powershell
$securePassword = Read-Host -AsSecureString "Enter vCenter password"
.\setup-scripts\vsphere-ha-powercli.ps1 \
  -vCenter "vcenter.example.com" \
  -Username "administrator@vsphere.local" \
  -Password $securePassword \
  -DatacenterName "ProductionDC" \
  -ClusterName "HA-Cluster" \
  -HostNames @("esxi1.example.com", "esxi2.example.com", "esxi3.example.com") \
  -DatastoreName "SharedDatastore"
```

After deployment, run the validation script:

```powershell
$securePassword = Read-Host -AsSecureString "Enter vCenter password"
.\setup-scripts\vsphere-ha-validate.ps1 \
  -vCenter "vcenter.example.com" \
  -Username "administrator@vsphere.local" \
  -Password $securePassword \
  -ClusterName "HA-Cluster" \
  -DatastoreName "SharedDatastore"
```

## 9. Deliverables

- `architecture-plan.md` — full architecture and design narrative
- `setup-scripts/vsphere-ha-powercli.ps1` — implementation script
- `implementation-guide.md` — step-by-step implementation workflow
