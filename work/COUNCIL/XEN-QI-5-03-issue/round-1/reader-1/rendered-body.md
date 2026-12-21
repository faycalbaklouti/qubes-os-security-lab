### Qubes OS release

R4.3 (`xen-hypervisor` 4.19.6-9.fc41, tested on the shipped 4.19.6-7.fc41). R4.4 development (xen 4.22.0-1) has the same code, not tested.

### Brief summary

A compromised QEMU can crash Xen from the stub domain of an HVM qube with one malformed multi-MSI request. This affects stub domains such as `sys-net-dm` when the qube has an attached MSI-capable PCI device. Upstream Xen allows this request from a device model (`XSM_DM_PRIV`). Stock QEMU never sends it. The qube would first have to compromise QEMU, which wasn't demonstrated. A test program replacing QEMU in the default `sys-net` stub domain crashed the shipped Qubes OS 4.3.2 hypervisor. No security impact demonstrated: the only effect is a crash. The crash takes down every qube.

### Steps to reproduce

Use a test system only, because the request crashes an affected host.

Follow the proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__multi-msi-explicit-pirq-crash/README.md

### Expected behavior

Xen returns an error and the host keeps running.

### Actual behavior

Xen crashes with `GENERAL PROTECTION FAULT` in `pci_enable_msi`, and the whole host goes down.

### Additional information

The multi-MSI vector count check is in `allocate_pirq()` in `xen/arch/x86/irq.c` (staging lines 2924-2969). It runs only in the `pirq < 0` branch, so a request with an explicit pirq number skips it. A rebuild with a count check refused the request with `-EDOM`, and the host stayed up.

No upstream fix or XSA exists. The same restriction remains in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179. No Qubes patch touches these files.

I haven't reported this to the Xen Project. The Xen contributor guide treats defects that need "the privileges of a device-model or stub domain over its target domain" as ordinary bugs to fix in public (`AGENTS.md` section 5.1 in xen.git staging).

I tested this in Qubes OS 4.3.2 under KVM with emulated Intel VT-d and an emulated MSI-only AHCI controller attached to `sys-net`, not on real hardware.

No workaround known.

Written with AI assistance: AI tools found the bug, ran the crash tests and checked the upstream source, and Claude Opus 5.5 wrote this report, which GPT 6.3 Astra reviewed.
