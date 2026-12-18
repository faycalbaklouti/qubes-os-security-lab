# Fourth-pass patches of 2 December 2026

This folder is a record of the fourth-pass patches as they stood on 2 December 2026. Don't use them. Fourteen are withdrawn, ten were only checked to apply, one is partial, and one is a one-line fix with a sanitizer test. On 5 December 2026 the replacement patches in [`patches/verified/`](../verified/README.md) superseded this folder.

> [!WARNING]
> Patches 10 to 13, 15 to 22, 24 and 25 are [withdrawn](../WITHDRAWN.md) as unsafe or incomplete. Their original links now hold a warning with no diff that applies. Patch 25 has a `qrexec` authorization change that fails open, and patch 10 can write through a freed XenStore domain.

## Replacements and upstream fixes

`verified/` has replacements for every valid defect here. The replacements were rebuilt and compiled with `-Werror` (`xen.gz`, `qemu-system-i386`, `.ko` modules, and userspace on Fedora 41 and 44), then tested with sanitizers. That folder has 405 verified patch files in all, [`post-saturation/`](../verified/post-saturation/README.md) included. Live and nested-Xen runs after the fixes are in [Traces 26 to 56](../../traces/README.md).

Upstream fixes:

- Patch 02 (`11327-01`): Xen fixed the grant part as XSA-543 in [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt), with the same check. `qubes-vmm-xen` v4.19.6-7 ships it as `0510-xsa543.patch`. It was in R4.3 `security-testing` on 5 December 2026 and had reached `current` by 15 December.
- Patch 03: the race on the vCPU time area followed as [XSA-552](https://xenbits.xen.org/xsa/advisory-552.html) on 15 December 2026 ([retracted reports](../../advisories/retracted/README.md)).
- Patch 16: Qubes shipped the upstream fix for the netback multicast race (#11328) in [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt).

The verified `xenstored` replacement for patch 10 needs `0010`, `0017` and `0018` from [`p1-xen-419/`](../verified/post-saturation/p1-xen-419/README.md) with it.


## Logs that don't count as evidence

Don't use the old [`verification.log`](verification.log), the [log of applying 26 diffs](../../verification/maintainer-triage/series-check-2026-12-02.txt) or the [log of applying 25 diffs](../../verification/maintainer-triage/series-check-after-withdrawal-2026-12-02.txt) as evidence of a fix. They accepted dangerous diffs without building them.

The [historical log of applying 20 changes](../../verification/maintainer-triage/series-check-active-2026-12-02.txt) is also invalid as evidence, after eight more withdrawals. In that check, the [12 remaining changes](../../verification/maintainer-triage/series-check-active-after-review-2026-12-02.txt) were only checked to apply on copies. Patch 26 also has the sanitizer test described below. Applying is not compiling, integrating or fixing anything live, so each change still needs a focused commit and a regression test on the real code.

## The patches

### Checked only to apply: 01 to 09 and 14

These ten passed only a check that they apply on copied sources. That is not a Xen or QEMU package build, a full regression test on the real source, or a booted result after the fix.

| Patch | Target tree |
|---|---|
| [01 ioreq P2M use-after-free](01-xen-419-ioreq-p2m-uaf.patch) | `xen-4.19` |
| [02 HVM grant replace P2M type](02-xen-419-hvm-grant-replace-p2m-type.patch) | `xen-4.19` |
| [03 vCPU time area use-after-free](03-xen-419-vcpu-time-area-uaf.patch) | `xen-4.19` |
| [04 compat memory increase-reservation translation](04-xen-419-compat-memory-increase-reservation-xlat.patch) | `xen-4.19` |
| [05 soft reset shared-info reference count](05-xen-419-soft-reset-shared-info-refcount.patch) | `xen-4.19` |
| [06 PV software interrupt address size](06-xen-419-pv-sw-interrupt-addr-size.patch) | `xen-4.19` |
| [07 x86 emulator `vcvtps2ph` FPU](07-xen-419-x86-emul-vcvtps2ph-get-fpu.patch) | `xen-4.19` |
| [08 ioreq requires a mapped page](08-xen-419-ioreq-require-mapped-page.patch) | `xen-4.19` |
| [09 P2M PoD ioreq superpage and read-only grant table](09-xen-419-p2m-pod-ioreq-superpage-and-gnttab-ro.patch) | `xen-4.19` |
| [14 QEMU `xen-pt` and USB `libusb` hardening](14-qemu-xen-pt-and-usb-libusb-hardening.patch) | `qemu-11.1.3` |

The ioreq bug of patch 01 is open as [#11325](https://github.com/QubesOS/qubes-issues/issues/11325). Two pull requests for it, [qubes-vmm-xen#227](https://github.com/QubesOS/qubes-vmm-xen/pull/227) and [#228](https://github.com/QubesOS/qubes-vmm-xen/pull/228), were closed unmerged.

### Withdrawn: 10 to 13, 15 to 22, 24 and 25

[`WITHDRAWN.md`](../WITHDRAWN.md) gives the full reasons and the checksums of the archived originals.

| Patch | Why it was withdrawn |
|---|---|
| [10](10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch) `xenstored` and `libxenvchan` ([original](withdrawn/10-UNSAFE-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch)) | Fails: an unsafe write to a freed domain. |
| [11](11-qemu-xen-hvm-dirty-bitmap-bounds.patch) ([original](withdrawn/11-INCOMPLETE-qemu-xen-hvm-dirty-bitmap-bounds.patch)) | Not a patch: the dirty-bitmap diff lacks the range containment check and the dirty offset for split ranges. There is no QEMU 9.0.2 package and no test on the real code before and after. |
| [12](12-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch) ([original](withdrawn/12-UNSAFE-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch)) | Not a patch: three of its four hunks fail on Qubes QEMU 9.0.2. The diff for a newer tree unmaps grant-backed entries incorrectly and leaves the replacement lookup ambiguous. |
| [13](13-qemu-lsi53c895a-unplug-uaf-and-msgout.patch) ([original](withdrawn/13-UNSAFE-qemu-lsi53c895a-unplug-uaf-and-msgout.patch)) | Not a patch: the bundled QEMU LSI diff fails on QEMU 9.0.2, where an `object_unref` can lack its paired `object_ref`. Default Linux HVMs unplug this device. |
| [15](15-qubes-stubdom-double-buffer-fix.patch) ([original](withdrawn/15-UNVERIFIED-qubes-stubdom-double-buffer-fix.patch)) | Not a patch: the published QSTUB-05 test failed to link, and a separate UBSan check after the patch found `memcpy` called with NULL and a length of zero. |
| [16](16-linux-xen-netback-mcast-xdp-hash-fixes.patch) netback, `linux-full` ([original](withdrawn/16-UNSAFE-linux-xen-netback-mcast-xdp-hash-fixes.patch)) | Fails the quality bar: it deletes `common.h`, deadlocks a reader and fails the reported headroom guard. |
| [17](17-linux-xen-pciback-and-scsiback-fixes.patch) PCI and SCSI backends ([original](withdrawn/17-UNSAFE-linux-xen-pciback-and-scsiback-fixes.patch)) | Fails: invalid C and a duplicate IRQ unbind. |
| [18](18-linux-usbip-core-iso-and-actual-length.patch) ([original](withdrawn/18-UNVERIFIED-linux-usbip-core-iso-and-actual-length.patch)) | Not a patch: a limited build of the kernel object is not a test of the real driver before and after. The advisory wrongly credits this patch with a separate hunk that resets errors. |
| [19](19-linux-usbip-vhci-tx-rx-dequeue-uaf.patch) ([original](withdrawn/19-UNSAFE-linux-usbip-vhci-tx-rx-dequeue-uaf.patch)) | Not a patch: the VHCI dequeue uses the port of the immediate USB child instead of the root hub port, so it picks the wrong vdev behind an external hub. |
| [20](20-linux-xen-netfront-rx-double-fetch-and-xdp.patch) ([original](withdrawn/20-UNSAFE-linux-xen-netfront-rx-double-fetch-and-xdp.patch)) | Not a patch: an XDP tailroom regression, and multislot final fragments are not handled. The published pre-fix model ran the fixed code. |
| [21](21-linux-xen-blkfront-free-ring-uaf-double-free.patch) ([original](withdrawn/21-INCOMPLETE-linux-xen-blkfront-free-ring-uaf-double-free.patch)) | Not a patch: split block requests may leak grant and bounce-page references. The published pre-fix model ran the fixed code. |
| [22](22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch) dom0 Xen drivers ([original](withdrawn/22-UNSAFE-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch)) | Fails: never built, with a potential deadlock. |
| [24](24-qubes-gui-agent-linux-clipboard-and-window-flags.patch) GUI agent ([original](withdrawn/24-INCOMPLETE-qubes-gui-agent-linux-clipboard-and-window-flags.patch)) | Fails: incomplete bounds and type checks. |
| [25](25-qubes-core-qrexec-daemon-oob-and-null-deref.patch) qrexec daemon ([original](withdrawn/25-UNSAFE-qubes-core-qrexec-daemon-oob-and-null-deref.patch)) | Fails: the policy check fails open, and the code doesn't compile. |

### Partial: 23

[`23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch`](23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch) changes only the reconnect cleanup in `pulse/pacat-simple-vchan.c` of `qubes-gui-daemon`. Its dry run passes. It doesn't fix the `-p` cardinal overflow in `qubes-guid`, the lock and leak bugs of `parse_cmdline_prop` and the clipboard, `pa_stream_is_corked(NULL)` (`:487`), or the `pa_operation*` leaks of `pa_stream_cork()` (`:482, 509`). The cork bugs were later sent as [qubes-gui-daemon#200](https://github.com/QubesOS/qubes-gui-daemon/pull/200), which is open.

### One-line fix: 26

[`26-qubes-gui-daemon-cardinal-overflow.patch`](26-qubes-gui-daemon-cardinal-overflow.patch) fixes the heap overflow of cardinal properties in `gui-daemon/xside.c` of `qubes-gui-daemon`. It passes `git am` on upstream `qubes-gui-daemon`. An ASan and UBSan test of the real parser fails before it and passes after it ([Trace 24](../../traces/24-real-source-setuid-gui-cardinal-overflow.txt)).

The adjacent `strtok` still aborts on an empty token in `assert(i == nelements)`, and there is no full Fedora RPM build. A [GCC 13 build of the component](../../verification/maintainer-triage/gui-component-build-attempt-2026-12-02.txt) failed on the same upstream `strncpy` warning before and after the patch. No installed setuid binary, RPM or live Qubes test after the fix is claimed. The same fix was later sent as [qubes-gui-daemon#191](https://github.com/QubesOS/qubes-gui-daemon/pull/191), which is open and doesn't fix the empty-element abort of [#11330](https://github.com/QubesOS/qubes-issues/issues/11330).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
