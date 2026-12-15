# finding-02: on AMD hosts, R4.3's sub-page read-only MMIO backport crashes the qube that owns a shared XHCI debug controller instead of passing its writes through

R4.3 backports the upstream "mark only part of an MMIO page read-only" API (`0300`-`0302` in `qubes-vmm-xen` `release4.3`) so that Xen's XHCI debug console (DbC) can share its controller with a qube such as sys-usb. On AMD hosts that sharing cannot work: when the HVM qube that owns the controller writes to the writable part of the page that holds the DbC registers, Xen refuses to emulate the write and crashes the qube. On Intel the write is emulated, but lands on the wrong offset (that part is tracker item `C-01`).

This only happens with the opt-in debug console `dbgp=xhci,share=yes` and the controller assigned to an HVM qube. It has no security impact; it is a reliability bug in a debug configuration. Recommended handling: `tracker-only`, as an addendum to `C-01`. Upstream fixed it in Xen 4.21, so `main` (4.22) is not affected.

## What happens

In the shipped `release4.3` tree (Xen 4.19.6 with Qubes' 80 patches, `9a0e6ec`, which is `xen-4.19.6-7`), all line numbers from `poc/source-evidence.txt`:

1. `0302` registers the DbC register block with `subpage_mmio_ro_add()`, which puts the whole page into `mmio_ro_ranges` (`mm.c:5115`). `p2m_type_to_flags()` only sets `_PAGE_RW` for `p2m_mmio_direct` pages outside `mmio_ro_ranges`, so the page is read-only in the qube's NPT.
2. A write to that page from the HVM qube faults. `0301` added a branch to `hvm_hap_nested_page_fault()` that accepts the write when `subpage_mmio_write_accept(mfn, gla)` says the offset is writable, and emulates it with `hvm_emulate_one_mmio(mfn, gla)`, which sets `cr2 = gla` (`hvm.c:2024-2026`, `emulate.c:2886`).
3. On AMD, `svm_do_nested_pgfault()` passes `~0UL` as the guest linear address, because SVM does not report it (`svm.c:1617`; VMX passes the real `gla`, `vmx.c:3826`). `mmio_ro_emulated_write()` only allows stores at `cr2`, so it returns `X86EMUL_UNHANDLEABLE` before `subpage_mmio_write_emulate()` is reached (`mm.c:5242-5248`).
4. Nothing else handles `p2m_mmio_direct`, so `hvm_hap_nested_page_fault()` returns `rc = fall_through`, which is 0 here (`hvm.c`, function lines 11, 187-189, 252), and `svm_do_nested_pgfault()` prints "SVM violation" and calls `domain_crash()`.

Upstream describes the same failure in the commit that fixed it, `8f36bde2b2a1` ("x86/hvm: fix handling of accesses to partial r/o MMIO pages", April 2025, `poc/upstream-8f36bde2b2a1.txt`): the old logic "caused mmio_ro_emulated_write() to always fail before calling subpage_mmio_write_emulate() when running on AMD and called from an HVM context". The fix replaces this path with an HVM MMIO handler (`register_subpage_ro_handler()`, present in Xen 4.22's `xen/arch/x86/hvm/mmio.c`). `release4.3` has neither the fix nor the handler.

## Relation to tracker item C-01

`C-01` is the missing `+ offset` in `subpage_mmio_write_emulate()` of the same backport, and its proposed fix adds the offset. That makes the Intel path write to the right register, but on AMD the write never reaches `subpage_mmio_write_emulate()`. Backporting `8f36bde2b2a1` (together with the offset fix) covers both. The 0302 comment notes that Linux's XHCI driver "works without writing to the whole page" on some layouts, so whether a given sys-usb ever writes to that page depends on the controller.

## Evidence (tier: shipped source plus upstream's own description; not reproduced)

`poc/source-evidence.sh` applies the `release4.3` patch queue to the Xen 4.19.6 tarball in spec order and prints the lines quoted above; `poc/source-evidence.txt` is its output (aws3, boot_id `b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, 12 Dec 2026 23:52 UTC).

Not reproduced: it needs an AMD host with an XHCI controller that has the debug capability, a DbC cable, and `dbgp=xhci,share=yes`. The lab has none of these, and QEMU's emulated xHCI does not implement the debug capability, so a nested run cannot register a sub-page range either. No patch is attached, because a backport could not be tested end to end here.

## Duplicate check

The tracker has `C-01` (offset) but nothing about AMD, `gla` or SVM for this code (grep for `subpage` together with `amd`, `gla`, `~0`, `svm`, `handler`, 12 Dec 2026). No qubes-issues ticket reports it: searches for `dbgp xhci`, `xhci console sys-usb`, `"share=yes" xhci`, `XHCI debug capability AMD` and `"SVM violation"` found nothing matching. The closest, `qubes-issues#7637` (2022), is about starting sys-usb while a DbC cable is in use without `share=yes`, before this backport existed; `#10774` and `#8794` are sys-usb kernel crashes on AMD with other causes (`__amd_smn_rw`, ACPI).
