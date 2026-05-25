# Oracle VM High Availability (HA) Project

This folder contains a real architecture project deliverable for Oracle VM High Availability (HA) based on Oracle VM Server User's Guide, Release 2.1.

It is designed to show the HA architecture, shared storage design, cluster creation procedures, and enablement process without relying on the existing browser simulator.

## What is included

- `architecture-plan.md` — Detailed architecture plan and implementation guidance for Oracle VM HA.
- `architecture-diagram.mmd` — Mermaid diagram showing the server pool, shared storage, Manager, and heartbeat flow.
- `setup-scripts/` — Example setup scripts for OCFS2/iSCSI, OCFS2/SAN, and NFS cluster root configuration.
- `cluster-commands.sh` — Practical cluster creation and validation command sequence.

## How to use this project

1. Open this folder in VS Code.
2. Review `architecture-plan.md` for the full HA design and implementation workflow.
3. Use `architecture-diagram.mmd` to render the architecture diagram in a Mermaid preview extension.
4. Review the sample commands in `setup-scripts/` and `cluster-commands.sh` for realistic cluster deployment steps.

## Goal

Provide a professional, shareable architecture deliverable for Oracle VM HA that maps the documentation from Chapter 9 into a clear design plan for presentation or lab review.
