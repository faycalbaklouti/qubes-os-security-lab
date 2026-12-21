Compromised stub domain can crash Xen when its qube has an MSI-only PCI device [bug:low]

### Qubes OS release

R4.3: tested on `xen-hypervisor-4.19.6-7.fc41`. The current `4.19.6-9.fc41` has the same code. R4.4 development (xen 4.22.0-1) is affected according to the source.

### Brief summary

A compromised QEMU in the stub domain of an HVM qube can crash the whole host. QEMU controls the MSI interrupt bind for the qube's PCI devices, and Xen accepts that call from a device model. QEMU can pass an MSI-X table address for a device that has MSI but no MSI-X. Two things must be true first: QEMU is already compromised, and the qube has an MSI-only device plus at least one device with MSI-X. I did not check how often real hardware puts both kinds of device in one qube. In a nested lab, I assigned an emulated MSI-only AHCI controller to `sys-net` next to its network card. A bind from its stub domain then crashed the shipped Qubes OS 4.3.2 hypervisor with `FATAL PAGE FAULT` in `msixtbl_pt_register` at address 0. No security impact demonstrated.

For the user: one interrupt bind from that stub domain crashes Xen, and every qube goes down with it.

### Steps to reproduce

Proof page, bug 05: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__pt-irq-msi-type-checks/README.md

The proof runs `shipped-hypervisor/scripts/dm-install.sh`, `dm-run.sh` (`05`), `dmcmd.sh` and `restore-stubdom.sh`, with the probe `dmprobe`. The bind crashes an affected host, so run it on a test system only.

### Expected behavior

Xen rejects the bind with `-EINVAL`, and the host stays up.

### Actual behavior

Xen dereferences the device's missing MSI-X state, and the host crashes.

### Additional information

Cause: `msixtbl_pt_register()` in `xen/arch/x86/hvm/vmsi.c` passes the device to `add_msixtbl_entry()`. That function reads `pdev->msix->nr_entries` without checking that the device has MSI-X. A rebuild with such a check returned `-EINVAL` and stayed up. An unmodified rebuild crashed the same way as the shipped build.

Upstream: there is no fix and no XSA. The same code is in xen.git staging 4d908c5ec8, stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.

I have not reported this to the Xen security team. Xen's contributor guide (`AGENTS.md` section 5.1) treats defects that need a device model's or stub domain's privileges over its target as ordinary bugs to fix in public.

No workaround known.

Written with AI assistance: AI agents read the Xen source, ran the nested-lab tests and checked upstream and existing issues; Claude Opus 5.5 wrote this text and GPT 6.3 Astra reviewed it.
