# Xen: a compromised stub domain can corrupt hypervisor memory through an unchecked interrupt bind

Xen doesn't check the PCI device and INTx numbers a stub domain gives when it binds the interrupt of a passed-through device for its guest. So a stub domain whose QEMU is compromised can make Xen clear bits of its own heap memory, one bit each time the guest signals the end of an interrupt (EOI). The test crashed the whole host on upstream Xen. With the reference patch, Xen refused the bind and kept running.

On Qubes OS, the attacker would be the stub domain of an HVM qube with a PCI device, such as `sys-net-dm` or `sys-usb-dm` on default installs. The attacker must compromise QEMU first. The test showed neither the initial compromise nor code execution in Xen. Upstream Xen and Qubes OS R4.3 and R4.4 haven't fixed it yet, and no workaround is known.

The full log is [Trace 48](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt) and the reference patch is [`staging-03-passthrough-pt-irq-bounds.diff`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/patches/verified/xen-upstream-staging/staging-03-passthrough-pt-irq-bounds.diff), both at commit `583df300`. [Advisory 37](../../advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md) has the longer write-up. It keeps the bug below the bar for a Qubes security bulletin until a live run on bare-metal Qubes OS with an IOMMU shows it.

## Results

In each run, a test domain acting as the stub domain bound one of the guest's interrupts with PCI device 127 and INTx 3.

| Build | Bind returns | The guest's two EOIs |
|---|---|---|
| Unpatched | `0`, accepted | clear bit 63 of the `dpci` pointer, then Xen crashes with a fatal `#GP` |
| Patched | `-22`, refused | complete, and Xen keeps running |

With device 127 and INTx 3, Xen clears bit 511, counted from the start of a 128-bit bitmap. That bit is the top bit of the `dpci` pointer stored after the bitmap. In the crash dump, RAX holds that pointer with its top bit cleared (`7fff8300...` instead of `ffff8300...`), which is not a valid address.

<details>
<summary>Trace 48: unpatched and patched excerpts</summary>

`d_dm` is the test domain. Xen calls the guest (`d_hvm`) `d1`.

Without the patch, lines 201 to 206: the bind returns `0`, then Xen faults in `hvm_dpci_eoi` while it handles the guest's EOI, with the damaged pointer in RAX.

```text
[dom0] d_dm finished: done=1 bind_pt_irq(dev=127,intx=3)=0 dm_op(link=2->isa_irq=11)=0
(XEN) ----[ Xen-4.23-unstable  x86_64  debug=n  Not tainted ]----
(XEN) CPU:    0
(XEN) RIP:    e008:[<ffff82d0402805b3>] hvm_dpci_eoi+0x263/0x3d6
(XEN) RFLAGS: 0000000000010202   CONTEXT: hypervisor (d1v0)
(XEN) rax: 7fff830077d0c470   rbx: 0000000000000004   rcx: 0000000000000000
```

Fatal trap, lines 259 and 260:

```text
(XEN) Panic on CPU 0:
(XEN) FATAL TRAP: vec 13, #GP[0000]
```

Patched, lines 460 to 465:

```text
(XEN) pt_irq_create_bind failed (-22) for d1
[dom0] unpausing d_dm=2 -> rc=0
[dom0] d_dm finished: done=1 bind_pt_irq(dev=127,intx=3)=-22 dm_op(link=2->isa_irq=11)=0
[dom0] unpausing d_hvm=1 (runs outb 0xa0, 0x63 twice) -> rc=0
[dom0] d_hvm survived: stage=3 (3 = completed both EOIs cleanly)
=== [VTD-POC] completed without hypervisor crash ===
```

</details>

## Test setup

Upstream Xen ran in a QEMU virtual machine on a Linux KVM host, not on Qubes OS. A small PVH dom0 created an HVM guest with an IOMMU and a PVH test domain, which stood in for the stub domain. The test domain had stub-domain rights: device-model rights over the guest and access to one interrupt line, GSI 11. Qubes stub domains are PV, but the bind path doesn't depend on the domain's type.

| Part | Version or setting |
|---|---|
| Date | 10 December 2026 |
| Xen | upstream `xen.git` staging `12bd238473c9` (4.23-unstable), release build (`debug=n`), GCC 13.3.0 |
| Patched build | the same tree with `staging-03` |
| Build IDs | `240f8cbdf1dc` unpatched, `83685757f1f4` patched |
| Virtual machine | QEMU `q35` with KVM and an emulated Intel VT-d IOMMU with interrupt remapping, 1 CPU, 2 GB of RAM |
| dom0 | PVH with 512 MB, Linux 7.0.14 (Ubuntu `7.0.0-1018`) |
| KSM on the KVM host | not recorded (it can't change whether Xen crashes) |

For Qubes OS R4.3 and R4.4, the audit only read the code and checked the layout of `struct hvm_irq`.

## Why it happens

`pt_irq_create_bind()` in `xen/drivers/passthrough/x86/hvm.c` stores the PCI device and INTx numbers as the stub domain gives them, up to 255 each. At each EOI from the guest, Xen clears bit `device * 4 + intx` of a 128-bit bitmap in `struct hvm_irq`. The only range check is an `ASSERT` in `__hvm_pci_intx_deassert()`, and release builds compile it out. Qubes OS ships release builds.

With numbers up to 255, the bit can lie up to byte 159 from the start of the 16-byte bitmap. That range reaches past the bitmap into the rest of the structure, including the `dpci` pointer, and into the next heap block.

## The fix

With the patch, the bind and the unbind return `-EINVAL` when the PCI device is above 31 or the INTx above 3, the range the `ASSERT` states. Only binds for the hardware domain skip this check. The patch also adds defensive checks on the machine interrupt number.

The same change for Qubes OS R4.3 is [`0012`](../../patches/verified/saturation/s1-xen-boot/0012-x86-passthrough-validate-PCI-device-intx-bounds-and-.patch) in the Xen 4.19 patch set. The second review in the table below checked its bound in a harness against all 65,536 device and INTx pairs, and exactly the 128 valid pairs pass. No recorded run bound a real device's interrupt on a patched build.

## Status on 21 December 2026

| Where | State |
|---|---|
| Upstream Xen | No fix and no XSA. The same code is in staging `4d908c5ec8` and in stable-4.19 `f671f965a5`, stable-4.20 `fd2ecf4e2b` and stable-4.22 `59e7e39179`. |
| Qubes OS R4.3 | Not fixed in `xen-hypervisor` 4.19.6-9, a release build |
| Qubes OS R4.4 development | Not fixed in Xen 4.22.0-1 |
| Reports | Sent to the Xen security team on 10 December (marked public) and as an [RFC on xen-devel][rfc] on 11 December. Neither has a reply. |

## Not tested

The test used neither Qubes OS, a real PV stub domain running QEMU, nor a hardware IOMMU. The test also didn't try to turn the bit clears into more than the crash.

## Steps and models

<details>
<summary>Models by step</summary>

| Step | What was done | Model |
|---|---|---|
| Finding | 4 Dec: a line-by-line source review of the Xen 4.19.6-7 in Qubes OS R4.3 found the unchecked numbers | not recorded |
| Patch | 4 Dec: `0012` for R4.3. 10 Dec: the same change for upstream, `staging-03` | not recorded |
| Review | 4 Dec: [review][rev-4dec] of the finding and `0012` as a skeptical Xen maintainer: the bug is real in the source, and the code passes | Claude Opus 5.5 |
| Review | 6 Dec: [second review][rev-6dec] of `0012`, with the harness check of the bound: passes | Claude Fable 5.2 |
| Test | 10 Dec: the booted runs without and with `staging-03` ([Trace 48][trace48]) | not recorded |
| Verification | 21 Dec: a source review found the bug in R4.4 Xen. A second review matched it to this finding | Gemini 4 Neon, then Claude Opus 5.5 |
| Verification | 21 Dec: a recheck of the code upstream and in Qubes OS R4.3 and R4.4, of the replies to the reports, and of the facts for the Qubes OS issue | Claude Opus 5.5 |
| This page | 21 Dec: written from the records above | Claude Opus 5.5, reviewed by GPT 6.3 Astra |

[rev-4dec]: ../../verification/verified-patches/saturation/reviews/16-opus-review-s1b-xen-15patches.md
[rev-6dec]: ../../verification/verified-patches/post-saturation/reviews/fable-5-2-p1-xen-419-review.md

</details>

[rfc]: https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00879.html
[trace48]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt

Written with AI assistance: AI models did every step in the table above, Claude Opus 5.5 wrote this page and GPT 6.3 Astra reviewed it, and no person checked it by hand.
