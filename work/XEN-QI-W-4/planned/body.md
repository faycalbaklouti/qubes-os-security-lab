### Qubes OS release

Qubes OS 4.3 (`xen-hypervisor` 4.19.6-9.fc41). Also affected: 4.4 development (Xen 4.22.0-1). For both, I checked only the source for the affected code and `struct hvm_irq` layout.

### Brief summary

A stub domain whose QEMU is compromised can make Xen clear bits in hypervisor heap memory when the HVM qube it serves has a PCI device. This crosses the stub domain's isolation boundary into Xen. The stub domain picks out-of-range PCI device and INTx values when it binds a passthrough interrupt. After that, Xen clears one bit that the stub domain chose at each end-of-interrupt (EOI) from the guest, up to 159 bytes past `hvm_irq->pci_intx`. Qubes release builds omit the only range check, an `ASSERT`.

I haven't demonstrated the required QEMU compromise. PCI passthrough is the default for `sys-net` and `sys-usb`. On a release build of upstream Xen staging, two EOIs cleared bit 63 of the `hvm_irq->dpci` pointer, and Xen hit a fatal `#GP`. I showed no code execution in Xen and didn't test on Qubes OS.

An HVM qube that compromises its stub domain's QEMU could crash the host.

### Steps to reproduce

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/732556ffc7f355aad0d6fb6a3033e76d8fb50285/proofs/xenproject__xen__pt-irq-device-intx-bounds/README.md

The run boots Xen staging 12bd238473c9 (release build) in a QEMU q35 VM with an emulated Intel VT-d IOMMU. A PVH test domain stands in for the stub domain, with device-model rights over the HVM guest. Qubes stub domains are PV, but the bind path doesn't depend on the domain type. The test domain calls `XEN_DOMCTL_bind_pt_irq` with out-of-range values, then `XEN_DMOP_set_pci_link_route`. After that, the HVM guest sends EOIs to its emulated PIC or IO-APIC.

### Expected behavior

Xen refuses a bind outside PCI device 0-31 or INTx 0-3, the range its `ASSERT` states, and keeps running.

### Actual behavior

Xen accepts a bind for device 127, and the guest's EOIs then corrupt Xen memory. The test crashed Xen with a fatal `#GP` in `hvm_dpci_eoi`.

### Additional information

Upstream hasn't fixed it, and no XSA covers it. `pt_irq_create_bind()` in `xen/drivers/passthrough/x86/hvm.c` stores the device and INTx values without checking them. `__hvm_pci_intx_deassert()` in `xen/arch/x86/hvm/irq.c` checks them only with an assertion. Both behave this way in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.

I reported it to security@xenproject.org on 10 Dec and xen-devel on 11 Dec (msg00879). Neither had a reply by 21 Dec. Xen's contributor guide (section 5.1 of `AGENTS.md` in xen.git staging) treats bugs requiring a stub domain's privileges over its target as ordinary bugs to fix in public.

Reference patch (the bind returns `-EINVAL` and Xen keeps running): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/patches/verified/xen-upstream-staging/staging-03-passthrough-pt-irq-bounds.diff

No workaround known.

<details><summary>Observed trace (decisive lines; full log on the proof page)</summary>

Unpatched Xen staging 12bd238473c9, release build:

```
[dom0] d_dm finished: done=1 bind_pt_irq(dev=127,intx=3)=0 dm_op(link=2->isa_irq=11)=0
(XEN) RIP:    e008:[<ffff82d0402805b3>] hvm_dpci_eoi+0x263/0x3d6
(XEN) rax: 7fff830077d0c470   rbx: 0000000000000004   rcx: 0000000000000000
(XEN) FATAL TRAP: vec 13, #GP[0000]
```

With the reference patch:

```
[dom0] d_dm finished: done=1 bind_pt_irq(dev=127,intx=3)=-22 dm_op(link=2->isa_irq=11)=0
[dom0] d_hvm survived: stage=3 (3 = completed both EOIs cleanly)
```

</details>

Written with AI assistance: AI tools analysed the code, ran the test on upstream Xen and wrote the reference patch, and Claude Opus 5.5 wrote this text with a review by GPT 6.3 Astra.
