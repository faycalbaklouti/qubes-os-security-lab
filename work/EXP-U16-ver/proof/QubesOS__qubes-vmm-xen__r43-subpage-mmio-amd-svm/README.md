# QubesOS/qubes-vmm-xen `release4.3` (`0301`/`0302` sub-page read-only MMIO): AMD SVM HVM crash and Intel VMX offset bug on shared xHCI DbC page

On Qubes OS 4.3.2 (`xen-hypervisor-4.19.6-7`), the downstream sub-page read-only MMIO backport (`0301`/`0302`) breaks HVM guests that own a shared xHCI debug console (`console=xhci dbgp=xhci,share=yes`). On AMD SVM hosts, the first write by the HVM guest to a writable register on the 4 KiB page that contains the 64-byte DbC block fails emulation and crashes the guest (`domain_crash called from arch/x86/hvm/svm/svm.c:1659`). On Intel VMX hosts, the same writable write is redirected to offset `0x00` of the page (missing `+ offset` in `subpage_mmio_write_emulate()`, tracked as `C-01`), and a write to the read-only DbC range crashes the guest on an EPT violation.

Tracker-only reliability bug in an opt-in debug configuration (`share=yes` is explicitly documented as debug-only and not security supported). No user report exists on `qubes-issues`. Already fixed upstream in Xen 4.21+ (`8f36bde2b2a1`), so `qubes-vmm-xen` `main` (Xen 4.22) is unaffected.

## Versions and environment

- Upstream repo checked: `QubesOS/qubes-vmm-xen` `release4.3` at `9a0e6ec386ae5e0960a63c665147bf8c67abe0b7` (`xen-4.19.6-7`).
- Shipped R4.3.2 SRPM: `xen-4.19.6-7.fc41.src.rpm` (sha256 `c19c1700160e24521d096cc2eb772fa7eb4d8b2c7307da7267f098cc2b7f555c`).
- Shipped R4.3.2 binary RPM: `xen-hypervisor-4.19.6-7.fc41.x86_64.rpm` (sha256 `2286f8f11396e3e29e1c39828ba66f5fe630b9019b0a00c6efbbde535856fc96`, build-id `0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`).
- Patch verified: `patches/qubes-vmm-xen-r43-fix-subpage-mmio-amd-and-offset.patch` (adds `0308-x86-hvm-fix-handling-of-accesses-to-partial-r-o-MMIO.patch`, backporting upstream Xen commit `8f36bde2b2a1` plus `subpage_ro_active()` and `+ offset` in `subpage_mmio_write_emulate()`).
- Test environment: QEMU 9.0.2 with a minimal USB3 Debug Capability added to `hw/usb/hcd-xhci.c` (at BAR0 `0x40..0x7f`) and a 3-line fix for QEMU 9.0.2 TCG's unpaged-guest stage-2 NPT translation in `excp_helper.c` (`harness/qemu-9.0.2-xhci-dbc-and-npt-harness.diff`), booting the unmodified shipped `xen-4.19.6.gz` and the patched `xen.gz` with a standalone PVH Dom0 harness (`harness/dom0_main.c`) that maps BAR0 (`0xfebf0000`) into an unprivileged HVM Domain 1 (`GFN 0x2`). AMD runs used QEMU TCG (`-cpu EPYC-v4,svm=on` with NPT); Intel runs and the normal-use Qubes `6.18.66-2` dom0 regression boot used KVM (`-enable-kvm -cpu host`). Lab host had KSM on at L0 (not a timing or memory-accounting test).

## Before and after

The HVM guest writes `0x12345640` to the writable xHCI operational register `DCBAAP` (`BAR0 + 0xb0`), records checkpoint `0x22222222`, then attempts to write `0x0000dead` to the read-only DbC register `DBC_ERSTSZ` (`BAR0 + 0x48`, initialised to `0x1` by Xen's `xhci-dbc` driver), records checkpoint `0x33333333`, and executes `cli; hlt`.

| Scenario | Hypervisor | Guest outcome | Checkpoints | `BAR0+0x00` shadow (`0x3c`) | `DBC_ERSTSZ` (`0x48`, R/O) | `OPER_DCBAAP` (`0xb0`, R/W) |
|---|---|---|---|---|---|---|
| AMD SVM (NPT) | Shipped `4.19.6-7` | Crashed on first writable write (`MMCFG emulation failed (1)`, `domain_crash` at `svm.c:1659`, `SHUTDOWN_crash`) | `[0x11111111, 0x0, 0x0]` | `0x00000000` | `0x00000001` | `0x1ffdfd80` (unchanged) |
| AMD SVM (NPT) | Patched `+0308` | Survived both writes; R/O write ignored (`ignoring write to R/O MMIO 0xfebf0048 len 4`); clean HLT exit (`reason=0`) | `[0x11111111, 0x22222222, 0x33333333]` | `0x00000000` | `0x00000001` (protected) | `0x12345640` (updated) |
| Intel VMX (EPT) | Shipped `4.19.6-7` | Writable write misdirected to offset `0x00` (`C-01`); crashed on R/O write (`EPT violation gpa 0x2048`, `SHUTDOWN_crash`) | `[0x11111111, 0x22222222, 0x0]` | `0x12345640` (corrupted offset `0x00`) | `0x00000001` | `0x1ffdfd80` (unchanged) |
| Intel VMX (EPT) | Patched `+0308` | Survived both writes; R/O write ignored (`ignoring write to R/O MMIO 0xfebf0048 len 4`); clean HLT exit (`reason=0`) | `[0x11111111, 0x22222222, 0x33333333]` | `0x00000000` | `0x00000001` (protected) | `0x12345640` (updated) |
| Normal-use regression (no `dbgp=xhci`) | Patched `+0308` | Qubes `6.18.66-2.qubes.33` PV dom0 boots cleanly under KVM; `subpage_ro_active()` false; `/sys/hypervisor/version` = `4.19.6` | n/a | n/a | n/a | n/a |

## Key verbatim output (AMD SVM before vs after)

Before (shipped `xen-hypervisor-4.19.6-7`, `logs/amd-svm-before-shipped-4.19.6-7.log`):

```text
(XEN) MMCFG emulation failed (1): d1v0 32bit @ 0000:0000100a -> c7 05 b0 20 00 00 40 56 34 12 c7 05 04 30 00 00
(XEN) domain_crash called from arch/x86/hvm/svm/svm.c:1659
(XEN) Domain 1 (vcpu#0) crashed on cpu#0:
[DOM0-HARNESS] RESULT: dom1 flags=0x00030106 shutdown=1 reason=3 (SHUTDOWN_crash!)
[DOM0-HARNESS] RESULT: guest checkpoints=[0x11111111, 0x00000000, 0x00000000]
[DOM0-HARNESS] RESULT: BAR0[0x3c/CAP0_SHADOW]=0x00000000 BAR0[0x48/DBC_ERSTSZ]=0x00000001 BAR0[0xb0/OPER_DCBAAP]=0x1ffdfd80
```

After (with `0308`, `logs/amd-svm-after-patched-4.19.6-7.log`):

```text
(XEN) d1v0 ignoring write to R/O MMIO 0xfebf0048 len 4
[DOM0-HARNESS] RESULT: dom1 flags=0x00000106 shutdown=1 reason=0
[DOM0-HARNESS] RESULT: guest checkpoints=[0x11111111, 0x22222222, 0x33333333]
[DOM0-HARNESS] RESULT: BAR0[0x3c/CAP0_SHADOW]=0x00000000 BAR0[0x48/DBC_ERSTSZ]=0x00000001 BAR0[0xb0/OPER_DCBAAP]=0x12345640
```

## What was not tested

Tested on emulated AMD SVM/NPT (QEMU TCG `EPYC-v4,svm=on`) and KVM Intel VMX with an emulated xHCI DbC controller rather than physical AMD hardware with a real USB3 DbC cable and full `sys-usb` Linux xHCI driver.

## Files

- `logs/verify-summary.txt`: RPM SHA-256 sums and `xen-syms-4.19.6` before/after symbol and disassembly checks.
- `logs/amd-svm-before-shipped-4.19.6-7.log`: full serial log of AMD SVM crash on shipped `xen-4.19.6-7`.
- `logs/amd-svm-after-patched-4.19.6-7.log`: full serial log of AMD SVM pass with `0308`.
- `logs/intel-vmx-before-shipped-4.19.6-7.log`: full serial log of Intel VMX offset-0 miswrite and EPT crash on shipped `xen-4.19.6-7`.
- `logs/intel-vmx-after-patched-4.19.6-7.log`: full serial log of Intel VMX pass with `0308`.
- `logs/reg-419-post.log`: full serial log of normal-use Qubes `6.18.66-2.qubes.33` PV dom0 boot on patched `xen-4.19.6-7` without `dbgp=xhci`.
- `harness/`: `entry.S`, `dom0_main.c`, `link.ld`, and `qemu-9.0.2-xhci-dbc-and-npt-harness.diff`.
- `patches/0308-x86-hvm-fix-handling-of-accesses-to-partial-r-o-MMIO.patch` and `patches/qubes-vmm-xen-r43-fix-subpage-mmio-amd-and-offset.patch`.
