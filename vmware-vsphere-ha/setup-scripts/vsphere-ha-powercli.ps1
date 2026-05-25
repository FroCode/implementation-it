<#
.SYNOPSIS
PowerCLI script to create and configure a VMware vSphere HA cluster.

.DESCRIPTION
This script connects to vCenter, creates a cluster, adds ESXi hosts, and configures HA settings.
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$vCenter,

    [Parameter(Mandatory=$true)]
    [string]$Username,

    [Parameter(Mandatory=$true)]
    [securestring]$Password,

    [Parameter(Mandatory=$true)]
    [string]$DatacenterName,

    [Parameter(Mandatory=$true)]
    [string]$ClusterName,

    [Parameter(Mandatory=$true)]
    [string[]]$HostNames,

    [Parameter(Mandatory=$true)]
    [string]$DatastoreName
)

Write-Host "Connecting to vCenter Server $vCenter..." -ForegroundColor Cyan
Connect-VIServer -Server $vCenter -User $Username -Password $Password | Out-Null

Write-Host "Finding datacenter $DatacenterName..." -ForegroundColor Cyan
$datacenter = Get-Datacenter -Name $DatacenterName
if (-not $datacenter) {
    throw "Datacenter '$DatacenterName' not found."
}

Write-Host "Creating HA cluster '$ClusterName'..." -ForegroundColor Cyan
$cluster = New-Cluster -Name $ClusterName -Location $datacenter -HAEnabled $true -DrsEnabled $false -HAAdmissionControlEnabled $true

Write-Host "Adding hosts to cluster..." -ForegroundColor Cyan
foreach ($hostName in $HostNames) {
    Write-Host "Adding host $hostName to cluster..." -ForegroundColor Yellow
    $vmhost = Add-VMHost -Name $hostName -Location $cluster -User $Username -Password $Password -Force
    if ($vmhost) {
        Write-Host "Host $hostName added successfully." -ForegroundColor Green
    }
}

Write-Host "Configuring HA admission control..." -ForegroundColor Cyan
Set-Cluster -Cluster $cluster -HAAdmissionControlEnabled $true -HAAdmissionControlPolicy "Percentage" -HAAdmissionControlPolicyPercentage 25

Write-Host "Verifying shared datastore availability..." -ForegroundColor Cyan
$datastore = Get-Datastore -Name $DatastoreName
if (-not $datastore) {
    throw "Datastore '$DatastoreName' not found. Ensure shared storage is accessible from all hosts."
}

Write-Host "Verifying cluster HA status..." -ForegroundColor Cyan
Get-Cluster -Name $ClusterName | Select-Object Name, HAEnabled, HAAdmissionControlEnabled, HAAdmissionControlPolicy, HAAdmissionControlPolicyPercentage

Write-Host "VMware vSphere HA cluster deployment complete." -ForegroundColor Green

Write-Host "Disconnecting from vCenter Server..." -ForegroundColor Cyan
Disconnect-VIServer -Server $vCenter -Confirm:$false | Out-Null
