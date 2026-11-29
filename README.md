# Qubes OS 4.3.2 Security Lab & Defensive Audit Tracker

Automated remote AWS test environment running full Qubes OS 4.3.2 (Xen 4.19 + dom0 + AppVMs) under nested KVM/QEMU, plus a phased `mass-ulw` defensive code audit and remediation tracker across 18 Qubes OS repositories.

## Repository Structure
- `docs/aws-qubes-lab.md` — Architecture, nested KVM/QEMU setup, Kickstart OEMDRV automation, and operational guide for the AWS Qubes OS 4.3.2 test host
- `scripts/` — Reproducible host provisioning, ISO PGP verification, unattended Kickstart install, and dom0 verification scripts
- `audit/` — Coverage matrix, static-analysis triage, and non-embargo defensive code-review findings
- `patches/` — Minimal verified defensive patches and regression tests with before/after verification evidence

## Scope (18 Qubes OS Repositories)
- **Phase 1 — Core Trust Boundaries**: `qubes-core-qrexec`, `qubes-gui-daemon`, `qubes-gui-agent-linux`, `qubes-core-admin`, `qubes-core-admin-linux`, `qubes-core-agent-linux`, `qubes-core-qubesdb`, `qubes-linux-utils`
- **Phase 2 — Virtualization, Stubdom, Crypto & Apps**: `qubes-vmm-xen-stubdom-linux`, `qubes-core-libvirt`, `qubes-linux-kernel`, `qubes-app-linux-split-gpg2`, `qubes-app-linux-split-gpg`, `qubes-app-linux-gpg-sign`, `qubes-app-linux-usb-proxy`, `qubes-app-u2f`, `qubes-core-admin-client`, `qubes-mgmt-salt-dom0-update`
