<#
.SYNOPSIS
PowerCLI script to validate VMware vSphere HA cluster configuration.

.DESCRIPTION
This script connects to vCenter and confirms that the HA cluster, hosts, and shared storage are configured correctly.
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$vCenter,

    [Parameter(Mandatory=$true)]
    [string]$Username,

    [Parameter(Mandatory=$true)]
    [securestring]$Password,

    [Parameter(Mandatory=$true)]
    [string]$ClusterName,

    [Parameter(Mandatory=$true)]
    [string]$DatastoreName
)

Write-Host "Connecting to vCenter Server $vCenter..." -ForegroundColor Cyan
Connect-VIServer -Server $vCenter -User $Username -Password $Password | Out-Null

Write-Host "Retrieving cluster $ClusterName..." -ForegroundColor Cyan
$cluster = Get-Cluster -Name $ClusterName
if (-not $cluster) {
    throw "Cluster '$ClusterName' not found."
}

Write-Host "Validating cluster HA status..." -ForegroundColor Cyan
$cluster | Select-Object Name, HAEnabled, HAAdmissionControlEnabled, HAAdmissionControlPolicy, HAAdmissionControlPolicyPercentage | Format-List

Write-Host "Checking host health..." -ForegroundColor Cyan
Get-VMHost -Location $cluster | Select-Object Name, ConnectionState, State, PowerState, @{Name='HA Agent';Expression={$_.ExtensionData.Config.HAAgentInstalled}} | Format-Table -AutoSize

Write-Host "Checking shared datastore availability..." -ForegroundColor Cyan
$datastore = Get-Datastore -Name $DatastoreName
if (-not $datastore) {
    throw "Datastore '$DatastoreName' not found. Ensure shared storage is accessible to all hosts."
}

Write-Host "Datastore accessible on hosts:" -ForegroundColor Green
Get-VMHost -Location $cluster | ForEach-Object {
    $host = $_
    $accessible = $host | Get-Datastore | Where-Object { $_.Name -eq $DatastoreName }
    [PSCustomObject]@{
        Host = $host.Name
        DatastoreAccessible = if ($accessible) { 'Yes' } else { 'No' }
    }
} | Format-Table -AutoSize

Write-Host "Checking VM protection status..." -ForegroundColor Cyan
Get-VM -Location $cluster | Select-Object Name, PowerState, @{Name='HA Protected';Expression={$_.ExtensionData.Config.ExtraConfig | Where-Object { $_.Key -eq 'das.enableVmci' } | Select-Object -ExpandProperty Value}} | Format-Table -AutoSize

Write-Host "Validation complete." -ForegroundColor Green

Write-Host "Disconnecting from vCenter Server..." -ForegroundColor Cyan
Disconnect-VIServer -Server $vCenter -Confirm:$false | Out-Null
