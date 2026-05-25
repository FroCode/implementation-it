# Cloud Infrastructure HA Labs

This repository contains four complete, production-quality lab implementations for university Cloud Infrastructure Engineering coursework on High Availability (HA) virtual machine architectures.

---

## Lab 1: Azure High-Availability VMs using Availability Sets

**Lab Objective:** Design and deploy two Linux VMs inside an Azure Availability Set with a Standard Load Balancer to achieve 99.95% SLA uptime.

### Files
| Path | Description |
|---|---|
| `terraform/azure/main.tf` | Full Azure IaC: Resource Group, VNet, NSG, Load Balancer, Availability Set, 2 × Ubuntu VMs |
| `terraform/azure/variables.tf` | Configurable variables: region, VM size, credentials |
| `terraform/aws/main.tf` | Alternative AWS IaC: VPC, Spread Placement Group, ALB, 2 × EC2 Ubuntu instances |
| `terraform/aws/variables.tf` | AWS variable declarations |
| `report/index.html` | **Interactive Simulator + Lab Report** — open in any browser |
| `report/style.css` | Premium dark-mode CSS with print-to-PDF rules |
| `report/app.js` | Simulation engine: fault domain failures, update domain reboots, traffic routing |

### Key Architecture Concepts
- **Fault Domains (FD):** Separate physical racks/power — VMs in FD0 and FD1 are protected against rack-level hardware failures
- **Update Domains (UD):** Azure reboots only one UD at a time — VMs in UD0 and UD1 are never rebooted simultaneously
- **Standard Load Balancer:** HTTP health probes detect failed VMs and route 100% traffic to healthy nodes

### Running the Azure Lab Report & Simulator
```bash
# Option A: Node.js simple static server
npx serve report/

# Option B: Python
python -m http.server 8080 --directory report/
```
Open [http://localhost:3000](http://localhost:3000) in your browser.

### Deploying to Azure (requires Terraform + Azure CLI)
```bash
az login
cd terraform/azure
terraform init
terraform validate
terraform plan
terraform apply
```
### Clean Up (IMPORTANT — avoids charges)
```bash
terraform destroy
# Or via portal: Resource Groups → myresource → Delete Resource Group
```

---

## Lab 2: Oracle VM High Availability (HA) — Release 2.1

**Lab Objective:** Understand and simulate the Oracle VM HA clustering and failover architecture as documented in Oracle VM Server User's Guide, Release 2.1 (Oracle Doc ID E10898).

### Files
| Path | Description |
|---|---|
| `oracle-vm-ha/index.html` | **Oracle VM HA Simulator + Lab Report** — open in any browser |
| `oracle-vm-ha/oracle_style.css` | Oracle-branded theme overrides |
| `oracle-vm-ha/oracle_app.js` | Full simulation engine for all 4 failover scenarios, heartbeat, shared storage events |
| `oracle-vm-ha/README.md` | Oracle VM HA project overview and architecture plan documentation |
| `oracle-vm-ha/architecture-plan.md` | Detailed project architecture plan for Chapter 9 HA design |
| `oracle-vm-ha/architecture-diagram.mmd` | Mermaid architecture diagram for Oracle VM HA |
| `oracle-vm-ha/setup-scripts/` | Example shared storage and cluster configuration scripts |

## Lab 3: VMware vSphere High Availability (HA)

**Lab Objective:** Present a professional VMware vSphere HA architecture project that documents cluster requirements, configuration steps, monitoring verification, and failover testing.

### Files
| Path | Description |
|---|---|
| `vmware-vsphere-ha/README.md` | VMware vSphere HA project overview and implementation plan |
| `vmware-vsphere-ha/architecture-plan.md` | Detailed HA architecture and configuration workflow |
| `vmware-vsphere-ha/architecture-diagram.mmd` | Mermaid architecture diagram for vSphere HA |
| `vmware-vsphere-ha/implementation-guide.md` | Step-by-step VMware HA implementation workflow |
| `vmware-vsphere-ha/setup-scripts/vsphere-ha-commands.sh` | Practical HA workflow checklist |
| `vmware-vsphere-ha/setup-scripts/vsphere-ha-powercli.ps1` | PowerCLI script to deploy vSphere HA cluster configuration |
| `vmware-vsphere-ha/setup-scripts/vsphere-ha-validate.ps1` | PowerCLI validation script for HA cluster health |
| `vmware-vsphere-ha/setup-scripts/vsphere-ha-requirements.md` | HA prerequisites and deployment checklist |
| `vmware-vsphere-ha/index.html` | Optional printable project summary |
| `vmware-vsphere-ha/style.css` | Optional style sheet for the summary report |

### Key Architecture Concepts Presented
| Concept | VMware vSphere HA Focus |
|---|---|
| vCenter management | HA must be configured through VMware vCenter Server |
| Fault Domain Manager | Host-to-host heartbeat and failover coordination |
| Shared datastore | Common storage required for VM restart across hosts |
| Admission control | Preserves capacity for automatic failover |
| VM monitoring | Detects unresponsive VMs and triggers restart |

### Using the VMware HA Project
```bash
# Open the VMware vSphere HA architecture folder in VS Code
code vmware-vsphere-ha/
```

---

## Lab 4: Kubernetes High Availability (HA)

**Lab Objective:** Implement a Kubernetes HA deployment using EKS, Amazon EFS shared storage, PodDisruptionBudget, topology spread constraints, and readiness/liveness probes.

### Files
| Path | Description |
|---|---|
| `k8s/README.md` | Kubernetes HA project overview and implementation guide |
| `k8s/architecture-plan.md` | HA architecture and design narrative |
| `k8s/architecture-diagram.mmd` | Visual architecture diagram for the Kubernetes HA solution |
| `k8s/manifests/00-namespace.yaml` | Namespace boundary for HA resources |
| `k8s/manifests/01-storageclass.yaml` | EFS-backed StorageClass for shared storage |
| `k8s/manifests/02-pvc.yaml` | PersistentVolumeClaim for shared application state |
| `k8s/manifests/03-deployment.yaml` | HA workload deployment across zones with probes |
| `k8s/manifests/04-service.yaml` | Service exposing the HA application |
| `k8s/manifests/05-poddisruptionbudget.yaml` | PodDisruptionBudget for minimum availability |
| `k8s/setup-scripts/deploy.sh` | Apply the HA manifests |
| `k8s/setup-scripts/validate.sh` | Validate HA resources after deployment |
| `k8s/setup-scripts/validate-k8s.sh` | Kubernetes cluster health validation script |

### Key Kubernetes HA Concepts
| Concept | Kubernetes Equivalent |
|---|---|
| Shared storage | EFS ReadWriteMany PVC |
| Server pool boundary | Namespace `ha-pool` |
| Guest HA | Deployment probes and rolling update strategy |
| Failover orchestration | PodDisruptionBudget + topology spread |
| Heartbeat | kubelet node lease and node readiness |

Open `vmware-vsphere-ha/architecture-plan.md` and `vmware-vsphere-ha/architecture-diagram.mmd` for the full project deliverable.

### Key Architecture Concepts Simulated
| Control | Oracle VM HA Concept |
|---|---|
| Start Heartbeat Monitor | §9.5 — Continuous server health monitoring via `/OVS/.server_pool_hb` |
| Fail OVM Server 1/2 | §9.1.3 Scenario 3 — Unexpected host failure, automatic guest restart |
| Restart Server 1/2 | §9.1.3 Scenario 2 — Command-line restart with OVM Agent guest recovery |
| Fail Server Pool Master | §9.1.4 — Master failure disrupts HA; cluster re-election required |
| Shared Storage Fail | §9.2 — Storage unavailability halts HA guest failover |

### Running the Oracle VM Lab Report & Simulator
```bash
npx serve oracle-vm-ha/
# Or
python -m http.server 8081 --directory oracle-vm-ha/
```
Open [http://localhost:3000](http://localhost:3000) in your browser.

---

## Project Structure

```
implementation-it/
├── terraform/
│   ├── azure/
│   │   ├── main.tf           # Azure Availability Set, Load Balancer, 2 Ubuntu VMs
│   │   └── variables.tf      # Azure variables
│   └── aws/
│       ├── main.tf           # AWS Spread Placement Group, ALB, 2 EC2 instances
│       └── variables.tf      # AWS variables
├── report/                   # Lab 1 — Azure HA Simulator & Report
│   ├── index.html
│   ├── style.css
│   └── app.js
├── oracle-vm-ha/             # Lab 2 — Oracle VM HA Simulator & Report
│   ├── index.html
│   ├── oracle_style.css
│   └── oracle_app.js
├── vmware-vsphere-ha/        # Lab 3 — VMware vSphere HA Architecture Project
│   ├── README.md
│   ├── architecture-plan.md
│   ├── architecture-diagram.mmd
│   └── setup-scripts/
└── README.md
```

---

## Saving a PDF Report

In both simulators, click **"Save/Print Report"** in the top-right header. The page includes `@media print` CSS rules that:
- Hide the interactive simulator and nav elements
- Render the academic report in clean black-on-white typography
- Apply proper page breaks and justify text for professional PDF output

Use **"Save as PDF"** in your browser's print dialog.

---

## References
1. Sirohi, V. (2025). *Lab 2: Deploying High-Availability VMs on Azure*. Medium. https://medium.com/@sirohi-v/lab-2-deploying-high-availability-vms-on-azure-full-lab-setup-explained-d7379dd0f1dc
2. Microsoft Azure Docs (2026). *Manage availability of Linux VMs*. https://learn.microsoft.com/en-us/azure/virtual-machines/linux/manage-availability
3. Oracle Corporation (n.d.). *High Availability (HA) — Oracle VM Server User's Guide, Release 2.1*. https://docs.oracle.com/cd/E11081_01/doc/doc.21/e10898/ha.htm
