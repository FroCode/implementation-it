# Cloud Infrastructure HA Labs

This repository contains two complete, production-quality lab implementations for university Cloud Infrastructure Engineering coursework on High Availability (HA) virtual machine architectures.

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
