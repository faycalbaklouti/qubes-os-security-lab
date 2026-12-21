### Qubes OS release

Qubes OS 4.3 (`xen-hypervisor` 4.19.6-9.fc41). Also affected: the Qubes OS 4.4 development release (Xen 4.22.0-1). On both, I confirmed the affected code and the `struct hvm_irq` layout by reading the source only.

### Brief summary

A stub domain whose QEMU is compromised can make Xen clear bits in hypervisor heap memory when the HVM qube it serves has a PCI device. This crosses the stub domain's isolation boundary into Xen. The stub domain picks out-of-range PCI device and INTx values when it binds a passthrough interrupt. After that, Xen clears one bit that the stub domain chose at each end-of-interrupt (EOI) from the guest, up to 159 bytes past `hvm_irq->pci_intx`. The only range check is an `ASSERT`, which release builds compile out, and Qubes ships release builds.

The attack first needs a QEMU compromise, which I have not shown. PCI passthrough is the default for `sys-net` and `sys-usb`. On a release build of upstream Xen staging, two EOIs cleared bit 63 of the `hvm_irq->dpci` pointer, and Xen died with a fatal `#GP`. I showed only the crash, not code execution in Xen. I did not run it on Qubes OS.

For the user, this means an HVM qube that takes over QEMU in its stub domain could crash the whole host.

### Steps to reproduce

The trace of the run is here: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt

The run boots Xen staging 12bd238473c9 (release build) in a QEMU q35 VM with an emulated Intel VT-d IOMMU. In the run, a PVH test domain stands in for the stub domain, with device-model rights over the HVM guest. Qubes stub domains are PV, but the bind path doesn't depend on the domain type. The test domain calls `XEN_DOMCTL_bind_pt_irq` with out-of-range values, then `XEN_DMOP_set_pci_link_route`. After that, the HVM guest sends EOIs to its emulated PIC or IO-APIC.

### Expected behavior

Xen refuses a bind outside PCI device 0-31 or INTx 0-3, the range its `ASSERT` states, and keeps running.

### Actual behavior

Xen accepts a bind for device 127, and the guest's EOIs then corrupt Xen memory. In the test, this crashed Xen with a fatal `#GP` in `hvm_dpci_eoi`.

### Additional information

Upstream hasn't fixed it, and no XSA covers it. `pt_irq_create_bind()` in `xen/drivers/passthrough/x86/hvm.c` stores the device and INTx values without checking them. `__hvm_pci_intx_deassert()` in `xen/arch/x86/hvm/irq.c` checks them only with an assertion. This code is the same in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.

I reported it to security@xenproject.org on 10 Dec and posted it on xen-devel on 11 Dec (msg00879). As of 21 Dec, nobody has replied to either. Xen's contributor guide (section 5.1 of `AGENTS.md` in xen.git staging) treats bugs that need the privileges a stub domain has over its target as ordinary bugs to fix in public.

Reference patch (with it, the bind fails with `-EINVAL` and Xen keeps running): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/patches/verified/xen-upstream-staging/staging-03-passthrough-pt-irq-bounds.diff

No workaround known.

Written with AI assistance: AI tools analysed the code, ran the test on upstream Xen and wrote the reference patch, and Claude Opus 5.5 wrote this text with a review by GPT 6.3 Astra.
