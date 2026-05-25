# VMware vSphere High Availability (HA) Project

This folder contains a real architecture project deliverable for VMware vSphere High Availability clustering. It is designed to present a professional HA design and implementation plan rather than a browser-only lab simulator.

## What is included

- `architecture-plan.md` — Detailed VMware vSphere HA architecture and configuration workflow.
- `architecture-diagram.mmd` — Mermaid diagram illustrating the HA cluster architecture.
- `implementation-guide.md` — Step-by-step HA implementation workflow.
- `setup-scripts/vsphere-ha-commands.sh` — Practical workflow checklist for vSphere HA deployment.
- `setup-scripts/vsphere-ha-powercli.ps1` — PowerCLI script for creating and configuring a vSphere HA cluster.
- `setup-scripts/vsphere-ha-validate.ps1` — PowerCLI validation script to confirm HA cluster health.
- `setup-scripts/vsphere-ha-requirements.md` — Checklist of prerequisites and validation points.
- `index.html` — Optional printable project summary.
- `style.css` — Optional styling for the summary report.

## How to use this project

1. Open this folder in VS Code.
2. Review `architecture-plan.md` for the complete HA design and deployment narrative.
3. Use `setup-scripts/vsphere-ha-requirements.md` to validate prerequisites before deployment.
4. Execute `setup-scripts/vsphere-ha-powercli.ps1` from a Windows PowerShell session with VMware PowerCLI installed to implement the HA cluster configuration.
5. Run `setup-scripts/vsphere-ha-validate.ps1` after deployment to verify cluster and datastore health.
6. Use `setup-scripts/vsphere-ha-commands.sh` as a practical checklist for manual verification and lab testing.

> Note: `index.html` and `style.css` are optional printable summary files and are not required to implement the solution.

## Goal

Provide a polished architecture deliverable that maps the VMware vSphere HA lab content into a real project plan suitable for academic presentation or technical review.
