# R4.3 sub-page read-only MMIO: guest crash on AMD, wrong write offset on Intel (tracker only)

On Qubes OS 4.3.2, an HVM guest that owns a shared xHCI debug console of Xen crashes on AMD hosts, and its writes land at the wrong offset on Intel hosts. The cause is the downstream backport of sub-page read-only MMIO, patches `0301` and `0302`, in `xen-hypervisor-4.19.6-7`. The console is shared with `console=xhci dbgp=xhci,share=yes`.

On AMD SVM hosts, the first write by the guest to a writable register on the 4 KiB page that holds the 64-byte DbC block fails emulation and crashes the guest. On Intel VMX hosts, the same write goes to offset `0x00` of the page, and a write to the read-only DbC range crashes the guest on an EPT violation. A backport of the upstream fix passed under both. The serial logs are in [logs/](logs/).

This is a reliability bug in an opt-in debug configuration, kept in this tracker: `share=yes` is documented as debug-only and not security supported, and no user has reported it on `qubes-issues`. Upstream fixed it in Xen 4.21 with commit `8f36bde2b2a1`, so `main` of `qubes-vmm-xen`, which builds Xen 4.22, is not affected. On 18 December 2026 `release4.3` was at 4.19.6-9 (`60777e871b5a`). Later releases added XSA patches but kept `0301` and `0302` unchanged from the tested 4.19.6-7. The advisory [08-LOW-xen-hypervisor-and-toolstack-fixes.md](../../advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md) rates it Low.

## Result

The HVM guest writes `0x12345640` to the writable xHCI operational register `DCBAAP` (`BAR0 + 0xb0`) and records checkpoint `0x22222222`. Then it tries to write `0x0000dead` to the read-only DbC register `DBC_ERSTSZ` (`BAR0 + 0x48`, set to `0x1` by the `xhci-dbc` driver of Xen), records checkpoint `0x33333333`, and runs `cli; hlt`.

AMD SVM, with NPT:

| | shipped | patched |
|---|---|---|
| guest | crashed on the first writable write | survived both writes |
| steps | the first only | all three |
| `0x3c` | `0x00000000` | `0x00000000` |
| `0x48` | `0x00000001` | protected: `0x00000001` |
| `0xb0` | unchanged: `0x1ffdfd80` | updated: `0x12345640` |

Intel VMX, with EPT:

| | shipped | patched |
|---|---|---|
| guest | wrote to offset `0x00`, then crashed on the read-only write | survived both writes |
| steps | the first two | all three |
| `0x3c` | corrupted at offset `0x00`: `0x12345640` | `0x00000000` |
| `0x48` | `0x00000001` | protected: `0x00000001` |
| `0xb0` | unchanged: `0x1ffdfd80` | updated: `0x12345640` |

The columns are the shipped `4.19.6-7` and the same with `0308`, and "steps" counts the checkpoints that the guest reached. The rows `0x3c`, `0x48` and `0xb0` are the registers at those offsets of BAR0: the `BAR0+0x00` shadow (`0x3c`), the read-only `DBC_ERSTSZ` (`0x48`) and the writable `OPER_DCBAAP` (`0xb0`). The checkpoints the harness read were `[0x11111111, 0x0, 0x0]` on AMD and `[0x11111111, 0x22222222, 0x0]` on Intel before the fix, and `[0x11111111, 0x22222222, 0x33333333]` with it.

On AMD the shipped hypervisor reported `MMCFG emulation failed (1)` and `domain_crash` at `svm.c:1659`, then `SHUTDOWN_crash`. On Intel the writable write went to offset `0x00` (`C-01`), and the read-only write crashed the guest with `EPT violation gpa 0x2048` and `SHUTDOWN_crash`. With `0308` the read-only write was ignored on both (`ignoring write to R/O MMIO 0xfebf0048 len 4`), and the guest stopped cleanly with HLT (`reason=0`).

The Intel offset bug is the missing `+ offset` in `subpage_mmio_write_emulate()`. The advisory above and the hypervisor audit call it `C-01`.

Normal use: the patched hypervisor without `dbgp=xhci` boots the Qubes `6.18.66-2.qubes.33` PV dom0 cleanly under KVM. `subpage_ro_active()` is false, and `/sys/hypervisor/version` is `4.19.6` ([logs/reg-419-post.log](logs/reg-419-post.log)).

### The AMD SVM run, before and after

Before, with the shipped `xen-hypervisor-4.19.6-7` ([logs/amd-svm-before-shipped-4.19.6-7.log](logs/amd-svm-before-shipped-4.19.6-7.log)):

```text
(XEN) MMCFG emulation failed (1): d1v0 32bit @ 0000:0000100a -> c7 05 b0 20 00 00 40 56 34 12 c7 05 04 30 00 00
(XEN) domain_crash called from arch/x86/hvm/svm/svm.c:1659
(XEN) Domain 1 (vcpu#0) crashed on cpu#0:
[DOM0-HARNESS] RESULT: dom1 flags=0x00030106 shutdown=1 reason=3 (SHUTDOWN_crash!)
[DOM0-HARNESS] RESULT: guest checkpoints=[0x11111111, 0x00000000, 0x00000000]
[DOM0-HARNESS] RESULT: BAR0[0x3c/CAP0_SHADOW]=0x00000000 BAR0[0x48/DBC_ERSTSZ]=0x00000001 BAR0[0xb0/OPER_DCBAAP]=0x1ffdfd80
```

After, with `0308` ([logs/amd-svm-after-patched-4.19.6-7.log](logs/amd-svm-after-patched-4.19.6-7.log)):

```text
(XEN) d1v0 ignoring write to R/O MMIO 0xfebf0048 len 4
[DOM0-HARNESS] RESULT: dom1 flags=0x00000106 shutdown=1 reason=0
[DOM0-HARNESS] RESULT: guest checkpoints=[0x11111111, 0x22222222, 0x33333333]
[DOM0-HARNESS] RESULT: BAR0[0x3c/CAP0_SHADOW]=0x00000000 BAR0[0x48/DBC_ERSTSZ]=0x00000001 BAR0[0xb0/OPER_DCBAAP]=0x12345640
```

## Versions and test setup

- Upstream repository checked: `QubesOS/qubes-vmm-xen` `release4.3` at `9a0e6ec386ae5e0960a63c665147bf8c67abe0b7` (`xen-4.19.6-7`).
- Shipped R4.3.2 source RPM: `xen-4.19.6-7.fc41.src.rpm`, sha256 `c19c1700160e24521d096cc2eb772fa7eb4d8b2c7307da7267f098cc2b7f555c`.
- Shipped R4.3.2 binary RPM: `xen-hypervisor-4.19.6-7.fc41.x86_64.rpm`, sha256 `2286f8f11396e3e29e1c39828ba66f5fe630b9019b0a00c6efbbde535856fc96`, build-id `0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`.
- The patch verified is [patches/qubes-vmm-xen-r43-fix-subpage-mmio-amd-and-offset.patch](patches/qubes-vmm-xen-r43-fix-subpage-mmio-amd-and-offset.patch). It adds [0308-x86-hvm-fix-handling-of-accesses-to-partial-r-o-MMIO.patch](patches/0308-x86-hvm-fix-handling-of-accesses-to-partial-r-o-MMIO.patch), a backport of upstream Xen commit `8f36bde2b2a1` plus `subpage_ro_active()` and the `+ offset` in `subpage_mmio_write_emulate()`.

The test machine is QEMU 9.0.2 with a minimal USB3 Debug Capability added to `hw/usb/hcd-xhci.c`, at BAR0 `0x40..0x7f`. A 3-line fix in `excp_helper.c` corrects the stage-2 NPT translation of QEMU 9.0.2 TCG for unpaged guests. Both changes are in [harness/qemu-9.0.2-xhci-dbc-and-npt-harness.diff](harness/qemu-9.0.2-xhci-dbc-and-npt-harness.diff).

It boots the unmodified shipped `xen-4.19.6.gz` and the patched `xen.gz`, with a standalone PVH dom0 ([harness/dom0_main.c](harness/dom0_main.c)). That dom0 maps BAR0, at `0xfebf0000`, into an unprivileged HVM domain 1 at `GFN 0x2`. The AMD runs used QEMU TCG (`-cpu EPYC-v4,svm=on`, with NPT). The Intel runs and the normal-use boot of the Qubes `6.18.66-2` dom0 used KVM (`-enable-kvm -cpu host`). KSM was on in the host, which doesn't matter here: this isn't a timing or memory-accounting test.

## Not covered

The AMD SVM and NPT runs were emulated (QEMU TCG `EPYC-v4,svm=on`), and the Intel VMX runs used KVM, both with an emulated xHCI DbC controller. No run used physical AMD hardware with a real USB3 DbC cable and the full Linux xHCI driver of `sys-usb`.

## Files

| File | What it holds |
|---|---|
| [logs/verify-summary.txt](logs/verify-summary.txt) | RPM sha256 sums, and symbol and disassembly checks of `xen-syms-4.19.6` before and after |
| [logs/amd-svm-before-shipped-4.19.6-7.log](logs/amd-svm-before-shipped-4.19.6-7.log) | the full serial log of the AMD SVM crash on the shipped `xen-4.19.6-7` |
| [logs/amd-svm-after-patched-4.19.6-7.log](logs/amd-svm-after-patched-4.19.6-7.log) | the full serial log of the AMD SVM pass with `0308` |
| [logs/intel-vmx-before-shipped-4.19.6-7.log](logs/intel-vmx-before-shipped-4.19.6-7.log) | the full serial log of the Intel VMX write to offset 0 and the EPT crash on the shipped `xen-4.19.6-7` |
| [logs/intel-vmx-after-patched-4.19.6-7.log](logs/intel-vmx-after-patched-4.19.6-7.log) | the full serial log of the Intel VMX pass with `0308` |
| [logs/reg-419-post.log](logs/reg-419-post.log) | the full serial log of the normal-use boot of the Qubes `6.18.66-2.qubes.33` PV dom0 on the patched `xen-4.19.6-7`, without `dbgp=xhci` |
| [harness/](harness/) | `entry.S`, `dom0_main.c`, `link.ld` and `qemu-9.0.2-xhci-dbc-and-npt-harness.diff` |
| [patches/](patches/) | `0308-x86-hvm-fix-handling-of-accesses-to-partial-r-o-MMIO.patch` and `qubes-vmm-xen-r43-fix-subpage-mmio-amd-and-offset.patch` |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
