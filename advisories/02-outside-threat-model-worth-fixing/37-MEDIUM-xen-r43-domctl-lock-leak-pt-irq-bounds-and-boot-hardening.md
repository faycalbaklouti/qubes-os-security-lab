# <a name="xen-4196-7-r43-domctl_lock-leak-patch-1011-bind_pt_irq-hvm_irq-heap-oob-bit-write-x86_emulatevt-damd-vilibxenguest-fixes-and-pvgrub2trenchboot-grub2-hardening-non-qsb"></a>Xen on R4.3: running out of domain IDs freezes qube shutdown, a stubdomain can write past an interrupt table, and hypervisor and boot fixes

When Xen runs out of domain IDs on Qubes R4.3, the next qube start fails and leaves a lock held. No qube can then be stopped, paused or unpaused until a hard power-off. With the default policy, any qube can use up the IDs by starting disposables. The fix is the open pull request [qubes-vmm-xen#226][pr226]. Until it ships, make untrusted qubes ask before they start disposables ([Workaround](#workaround)). A Xen interrupt hypercall also lacks bounds checks, and 16 smaller bugs affect the hypervisor and boot loaders.

None of these was shown to be a security vulnerability under the Qubes threat model. The lock leak only denies service, and Qubes' [XSA tracker](https://www.qubes-os.org/security/xsa/) does not count availability-only bugs as security issues. The other bugs are hardening.

The interrupt bug is in the class of earlier Xen advisories, so this audit reported it to the Xen security team. The attacker would be a compromised device-model stubdomain of a qube with PCI passthrough, such as `sys-net-dm` or `sys-usb-dm`, and the boundary is the one between that stubdomain and Xen. It needs a prior compromise of that stubdomain and a release build of Xen. An unprivileged domain crashed Xen only in tests on upstream `staging` under QEMU with Intel VT-d. On Qubes the bug is confirmed in the source only, and no security impact was demonstrated there.

All of them are still worth fixing: the lock leak turns a refused qube start into a machine that has to be powered off, and the interrupt bug corrupts the hypervisor's memory.

| Status | 21 December 2026 |
|---|---|
| Severity | MEDIUM: a Xen toolstack deadlock, and hypervisor and boot hardening. The interrupt bug is a candidate for a Xen security advisory. |
| Threat model | The interrupt bug is at the boundary between a stubdomain and Xen, but no security impact was shown on Qubes. The rest is outside the QSB bar. |
| Shown by | The lock leak live on a throwaway nested Xen 4.19, the interrupt crash booted on upstream Xen `staging`, and the rest with builds, a CPU-differential harness and sanitizer suites |
| Upstream | Lock leak: issue and pull request open. Interrupt bug: reported privately and on xen-devel, no reply, and [qubes-issues#11437][i11437] since 21 December. |
| Fix | Patches in this repository |
| Workaround | `ask` rules for disposables that untrusted qubes start |

## <a name="summary-of-verified-fixes"></a>What goes wrong

### A failed qube start leaves Xen's domain-control lock held

Qubes R4.3's patch `1011` never reuses domain IDs. After `32,751` IDs Xen refuses new domains with `-ENOMEM`, which is intentional. On all three errors (`-ENOMEM`, `-EINVAL`, `-EEXIST`), `XEN_DOMCTL_createdomain` leaves `domctl_lock` held.

After that, `XEN_DOMCTL_destroydomain`, `pausedomain` and `unpausedomain` wait forever in hypercall continuations. Running qubes can't shut down cleanly, forcing a hard power-off. The fix calls `domctl_lock_release()` on all three errors.

On the next-release branch, `QubesOS/xen` `dev-qubes` commit `0bc9cd4722` ("Always allocate domid sequentially, and do not reuse them") brings the same leak back on three error paths. It also never sets the domain-ID bitmap, so `domid_free()` hits an `ASSERT` on every qube destroy in debug hypervisors (harness of the real `domid.c`). Only dom0 can trigger either, and the branch does not ship. The harness confirmed that patch 1011 on `qubes-vmm-xen` `main` is correct for Xen 4.22 `domid.c`.

### A stubdomain can bind an interrupt with out-of-range values

`do_domctl()` dispatches `XEN_DOMCTL_bind_pt_irq` and `unbind_pt_irq` directly to `arch_do_domctl()`, bypassing `xsm_domctl(XSM_PRIV)`. An unprivileged PCI-passthrough stubdomain (`XSM_DM_PRIV`, such as `sys-usb-dm` or `sys-net-dm`) passes both `xsm_pt_irq_binding(XSM_DM_PRIV)` and `irq_access_permitted()`. This is the same boundary as [Advisory 00a][a00a] and [qubes-issues#11325][i11325]. Release builds (`CONFIG_DEBUG=n`) compile out `ASSERT((device <= 31) && (intx <= 3))`, the only check that `u.pci.device` is in `0..31` and `u.pci.intx` in `0..3`.

When the guest then signals the end of an interrupt to its PIC or IOAPIC (`hvm_dpci_eoi` -> `hvm_pci_intx_deassert`, which needs no physical interrupt), Xen clears bit `device * 4 + intx` (`0..1275`, bytes `0..159`) of `hvm_irq->pci_intx.i`. Those bits reach past the field into `hvm_irq->dpci` (`+0x38`, bits `448..511`) and the adjacent `xmalloc` header and payload.

On `xen.git` `staging` `12bd238473c9` (`CONFIG_DEBUG=n`, QEMU `q35` with Intel VT-d), the unprivileged `d2` bound `(device=127, intx=3)`, which is bit `511`, bit 63 of `hvm_irq->dpci`. `d1` then ran `outb 0x63, 0xa0` twice. That changed `dpci` from `0xffff8300...` to `0x7fff8300...` and crashed Xen in Ring -1 (`FATAL TRAP: vec 13, #GP[0000]` at `hvm_dpci_eoi+0x263`), as [Trace 48](../../traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt) shows. With [`staging-03-passthrough-pt-irq-bounds.diff`](../../patches/verified/xen-upstream-staging/staging-03-passthrough-pt-irq-bounds.diff), the bind fails with `-22` (`-EINVAL`) and Xen survives.

The bug is in the same class as XSA-428 ([QSB-088](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-088-2023.txt)) and XSA-506 / QSB-116. The closest Qubes bulletins are [QSB-115](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-115-2026.txt) (XSA-491) and QSB-088, about hypervisor bugs reachable from a malicious device-model stubdomain, published while "privilege escalation and information leaks cannot be ruled out". [QSB-075](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-075-2022.txt) (XSA-395) concerns interrupts of devices passed through to `sys-net` and `sys-usb`. On Qubes, only source review and structure layout confirm the bug: the test VMs lack an IOMMU. So it goes to the Xen security process first, and it stays below the QSB bar until a live proof on bare metal with an IOMMU.

The fix, `0012`, rejects `u.pci.device > 0x1f` or `u.pci.intx > 3` for non-hardware domains in `pt_irq_create_bind()` and `pt_irq_destroy_bind()`, matching `XEN_DMOP_set_pci_intx_level`. It also checks `machine_gsi < d->nr_pirqs` and `irq <= 0`, which closes the zero-IRQ clear path in `vioapic_update_EOI()` too. The hypercall still lacks a duplicate check or entry cap. A compromised stubdomain can make Xen allocate unlimited `digl` and `girq` heap entries.

### Hypervisor emulation, VMX, SVM and IOMMU bugs

| Patch | What it fixes |
|---|---|
| `0001` | AMD-Vi: a NULL dereference for an IVRS-aliased MSI or HPET |
| `0002` | VMX: with `vpid=0` or VPID hidden, Xen skips `INVEPT` after every EPT or P2M map change throughout host uptime |
| `0003`–`0005`, `0013` | VT-d: bounds of the primary fault register, RMRR, OOM and quirk handling |
| `0006` | AMD 3DNow!: `FEMMS` can crash the host without `get_fpu()` under lazy FPU switching |
| `0007` | 32-bit `VPCMPESTRM` and `VPCMPESTRI`: `VEX.W` doesn't match hardware |
| `0008` | SVM OSVW: a shift by 64, which is undefined behaviour |

The `INVEPT` bug dates to `8eb2235599` (2015) and remains in `staging`. It leaves stale guest-physical TLB entries across grant unmaps and memory reassignment. Default Qubes bare-metal CPUs enable VPID.

 AMD hosts default to lazy FPU switching (`should_use_eager_fpu() == false`), so on AMD family 10h/12h hosts with 3DNow!, `femms` with `CR0.TS=1` triggers a fatal `#NM` host crash inside Xen. Modern Intel and AMD Zen CPUs lack 3DNow! and return `#UD`.

### Boot loaders and image loading

In `pvgrub2`, `kern/xen/cmdline.c` writes to NULL when it runs out of memory, leaks memory, and calls `grub_fatal()` at a 32/64-byte word boundary (`S1-02`). TrenchBoot's `acmod.c` in `qubes-grub2` reads past the Intel TXT ACM processor list (`S1-03`).

Patches `0009`–`0011` and `0014`–`0015` harden `libelf` against unaligned loads and overflows, add bounds checks to `lz4` and `unlz4`, and bound inflate and restore in `libxenguest`. Patch `0011` in [Advisory 45](45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md) later fixed the remaining over-read of the input in `lz4_uncompress()` of `unlz4`. On Qubes R4.3, the boot decompressors see only dom0's own kernel image.

## <a name="am-i-affected--workaround-for-s1-01-dispvm-domid-exhaustion"></a>Am I affected?

```bash
# In dom0: check highest allocated domid since boot (exhausts at 32,751 on R4.3):
xl list
```

Until the fix ships, every Qubes R4.3 system is affected when domain IDs run out. `xl list` shows only running domains. IDs are sequential, so a newly started qube's ID shows how many have been used since boot.

## Workaround

Default Qubes 4.3 ships nine `@anyvm @dispvm allow` rules, among them `VMShell`, `VMExec`, `OpenInVM`, `OpenURL`, `StartApp`, `GetImageRGBA` and `PdfConvert`. Even `anon-whonix` inherits `allow` for five of them: `VMShell`, `VMExec`, `VMExecGUI`, `GetImageRGBA` and `PdfConvert`.

Until the fix ships, clear the untrusted qube's `default_dispvm` (`qvm-prefs untrusted default_dispvm ""`), or add `* * untrusted @dispvm ask` to `/etc/qubes/policy.d/30-user.policy`. Then check the file with `qubes-policy-lint /etc/qubes/policy.d/30-user.policy`.

## Fix and how it was tested

The fixes are `20` patches in [`patches/verified/saturation/s1-xen-boot/`](../../patches/verified/saturation/s1-xen-boot/), and [`staging-03-passthrough-pt-irq-bounds.diff`](../../patches/verified/xen-upstream-staging/staging-03-passthrough-pt-irq-bounds.diff) for upstream `staging`. The lock-leak fix is `qubes-vmm-xen-r43-1011-domctl-lock-leak.patch` with `xen-4.19-domctl-createdomain-lock-leak.patch`, and the interrupt fix is `0012-x86-passthrough-validate-PCI-device-intx-bounds-and-.patch`.

The sources tested were `qubes-vmm-xen` `release4.3` (`4.19.6-7`, `9a0e6ec`), `qubes-linux-pvgrub2` (`main` and `release4.3`) and `qubes-grub2` (`release4.3` `00e34f1`). The audit reviewed `74,295` lines of Qubes's `xen-4.19.6-7` line by line: `x86_emulate`, `vmx`/`svm`, `passthrough`/VT-d/AMD-Vi, `libelf`/`lz4` and `libxenguest`. It also covered all 10 boot and hypervisor packaging repositories.

On a throwaway nested Xen `4.19`, failed domain creation hung the toolstack before the fix and returned a clean error after. GCC (release and debug) and Clang `-Werror` built `xen/xen.gz`, `libxenguest.so`, `grub-i386-xen_pvh.bin` and `test_x86_emulator`. A CPU-differential `x86_emulate` harness found `4` differences from hardware before the fixes and `0` after. `18/18` ASan/UBSan/LSan suites failed before the fixes and passed after.

Qubes `qubes-vmm-xen` `4.19.6-7` (`0510-xsa543.patch`) now includes upstream XSA-543 ([QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt), 4 December 2026), which matches this audit's earlier fix [`11327-01`](../../patches/verified/xen-qemu/11327-01-xen-419-hvm-grant-replace-p2m-type.patch). `xen-hypervisor-4.19.6-7.fc41` was then in `current-testing` and `security-testing`. All 14 remaining `xen-qemu` patches and all `20` patches in `s1-xen-boot/` apply cleanly on `4.19.6-7`.

## Upstream

| Finding | State on 21 December 2026 |
|---|---|
| Lock leak | [qubes-issues#11354][i11354] and the PGP-signed pull request [qubes-vmm-xen#226][pr226] are open. Maintainers labelled the issue `P: default`. No new pull request for the next-release branch, because #226 is open. |
| Interrupt bug | Reported privately to the Xen security team on 10 December 2026, and as an [RFC on xen-devel][rfc] on 11 December 2026. Neither had a reply. Xen `staging` has no fix. The RFC still applies to `staging` `fd1959f8f6f5`. Filed on 21 December: [QubesOS/qubes-issues#11437][i11437] (`sec:mid`), with a [proof page][proof-qi4]. |
| `pvgrub2` command line | Mailed to the GRUB development list on 12 December 2026 as patch 2 of an RFC. No Qubes pull request. |
| The rest | No submission recorded |

On 9 December 2026, Jan Beulich's commit `867580e` on Xen staging fixed the FEMMS crash that patch `0006` addresses. The fix was backported to 4.20 and 4.22. As of 21 December 2026, 4.19 (the R4.3 base) still lacked it.

The private report went to `security@xenproject.org`. The GRUB mail's message ID is `<179706402945.2837119.16591537542667985791@proton.me>`.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

These bugs can freeze domain creation. The same proof covers the `vioapic` crash of [Advisory 45](45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md), an unmapped NULL-pointer data access (`cr2=0x18`). No tested guest or stubdomain gained control of Xen's instruction pointer (`RIP`) before or after the fixes (`PC_CONTROLLED = 0`).

<details>
<summary>Results, proof files and rerun command</summary>

The proof files its result as Class A1 / A2 / B / C.

Disassembly across 9 compiled `xen-syms` binaries (`26/26` symbols) and DWARF `pahole -E` ([Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md) `M5`, [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M8`, [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) `M12`) found `0` dynamic indirect calls or jumps in these places:

- `vioapic_write` and `vioapic_read`: a pure 32-bit data access at `NULL+0x18`
- `vpic_ioport_read`: a `ud2` `BUG_ON`
- `dpci_softirq` and `msixtbl_write`
- `x86_emulate`: guest branches update only the shadow `_regs.rip` data, never Ring -1 W^X stubs

`pt_irq_{create,destroy}_bind` have `0` heap or register indirect calls and dispatch only through the post-boot read-only `.rodata` `hvm_funcs`. `struct hvm_irq` and `struct hvm_irq_dpci` contain `0` function pointers. The boot decompressors (`unlzma`/`bunzip2`/`unlz4`, `pvgrub2`/`grub2`) see only dom0's own kernel image on Qubes R4.3. After the fixes (`s1-xen-boot` + `p1-xen-419`), all `14/14` subtests exit `0` with `PC_CONTROLLED = 0`.

The proof is [`lane-05-xen-s1-p1.md`](../../verification/pc-control-proofs/proofs/lane-05-xen-s1-p1.md), with its JSON verdict [`lane-05-xen-s1-p1.json`](../../verification/pc-control-proofs/verdicts/lane-05-xen-s1-p1.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-05-xen-s1-p1/tests/run_test.py
```

</details>

## Corrections to this page

As of 18 December 2026, the submission records show no reply from the Xen security team or xen-devel to the interrupt report.

## Review records

<details>
<summary>Finding IDs and hostile reviews</summary>

| Finding | ID |
|---|---|
| Lock leak | `S1-01` |
| Interrupt bounds | `S1B-01` (`s1-xen-boot/0012`) |
| `FEMMS` crash | `S1B-03` (`0006`) |
| `INVEPT` skipped | `S1B-04` (`0002`) |
| `pvgrub2` command line | `S1-02` |
| TrenchBoot ACM list | `S1-03` |

The hostile reviews are [`01-gemini-review-s1-xen-boot.md`](../../verification/verified-patches/saturation/reviews/01-gemini-review-s1-xen-boot.md) and [`16-opus-review-s1b-xen-15patches.md`](../../verification/verified-patches/saturation/reviews/16-opus-review-s1b-xen-15patches.md). Neither review found live evidence meeting the QSB bar. `16-opus` also noted the unbounded `digl`/`girq` allocation.

`S1B-01` (`s1-xen-boot/0012`) also passed the [`claude-fable-5-2` review](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p1-xen-419-review.md) of 6 December 2026 without changes. It agrees that the patch belongs in folder `02` only because the bug was not shown on a running system. No `claude-fable-5-2` review exists for the other `s1-xen-boot` patches.

</details>

[pr226]: https://github.com/QubesOS/qubes-vmm-xen/pull/226
[i11354]: https://github.com/QubesOS/qubes-issues/issues/11354
[i11437]: https://github.com/QubesOS/qubes-issues/issues/11437
[proof-qi4]: ../../proofs/xenproject__xen__pt-irq-device-intx-bounds/README.md
[i11325]: https://github.com/QubesOS/qubes-issues/issues/11325
[a00a]: ../01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md
[rfc]: https://lore.kernel.org/all/179702198104.2145776.11015581065963018861@proton.me/

Models used: finding by a model the records don't name, review by Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, patches by a model the records don't name, text by Claude Opus 5.5, text review by GPT 6.3 Astra. The 21 December upstream state by Claude Opus 5.5, reviewed by GPT 6.3 Astra.