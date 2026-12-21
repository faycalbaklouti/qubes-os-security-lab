### Qubes OS release

Qubes OS 4.3 (xen-hypervisor 4.19.6-9.fc41). Also affected: the Qubes OS 4.4 development release (xen 4.22.0-1). On both, I confirmed the affected code by reading it.

### Brief summary

A compromised QEMU in the stub domain of an HVM qube with a PCI device attached, such as `sys-net-dm` or `sys-usb-dm`, can make Xen clear bits in its own heap. That crosses the stub domain's isolation into Xen memory. The stub domain picks out-of-range PCI device and INTx values when it binds a passthrough interrupt. After that, each end-of-interrupt from the guest clears one bit it chose, up to 159 bytes past `hvm_irq->pci_intx`. The only range check is an `ASSERT`, which release builds compile out, and Qubes ships release builds.

The attack first needs a QEMU compromise, which I have not shown. PCI passthrough is the default for `sys-net` and `sys-usb`. I ran it on upstream Xen staging, in a release build, inside a nested lab. Two EOIs cleared bit 63 of the `hvm_irq->dpci` pointer, and Xen died with a fatal `#GP`. Only the crash was shown, not code execution in Xen. I did not run it on Qubes OS.

For the user: a guest that takes over QEMU in its stub domain could crash the whole host.

### Steps to reproduce

The trace of the run on upstream Xen is here: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt

The run uses `XEN_DOMCTL_bind_pt_irq` with out-of-range device and INTx values, then `XEN_DMOP_set_pci_link_route`. After that, the HVM guest sends an EOI to its emulated PIC or IO-APIC.

### Expected behavior

Xen rejects the out-of-range bind with `-EINVAL`.

### Actual behavior

Xen accepts the bind, and later EOIs corrupt Xen memory. In the test, this crashed Xen with a fatal `#GP` in `hvm_dpci_eoi`.

### Additional information

Upstream has no fix and no XSA. I checked staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179. In all of them, `pt_irq_create_bind()` in `xen/drivers/passthrough/x86/hvm.c` stores the device and INTx values without checking them. `__hvm_pci_intx_deassert()` in `xen/arch/x86/hvm/irq.c` bounds them only with the `ASSERT`.

I reported it to security@xenproject.org on 10 Dec and posted it on xen-devel on 11 Dec. No answer is recorded as of 21 Dec. Xen's contributor guide treats bugs that need a stub domain's privileges over its target as ordinary bugs to fix in public.

Reference patch (with it, the bind fails with `-EINVAL` and Xen keeps running): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/patches/verified/xen-upstream-staging/staging-03-passthrough-pt-irq-bounds.diff

No workaround known.

Written with AI assistance: AI tools did the code analysis, the test run on upstream Xen and the reference patch; Claude Opus 5.5 wrote this text and GPT 6.3 Astra reviewed it.
