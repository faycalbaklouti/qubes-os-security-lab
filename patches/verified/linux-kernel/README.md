# Linux 6.18.65 Xen and USB/IP driver patches for the Qubes OS 4.3 kernel

These 14 patches fix bugs in the Xen and USB/IP drivers of the Qubes OS 4.3 kernel. They include use-after-free bugs and races in the disk, network, event-channel and grant-table drivers that a qube can reach through a backend or frontend. The two most important, a dom0 `xen-blkback` use-after-free and a `xen-netback` multicast race that panicked the net qube, are fixed upstream as XSA-544 and XSA-546 and ship with [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt). On 18 December 2026 the fixed kernels were in the R4.3 testing repositories, not yet in stable ([upstream status page](../../../advisories/UPSTREAM-STATUS.md)).

All patches target `linux-6.18.65` with the Qubes OS 4.3 `stable-6.18` patches applied.

## The patches

| Patch | What it fixes |
|---|---|
| [11315-linux-xen-blkback-events-uaf.patch](11315-linux-xen-blkback-events-uaf.patch) | dom0 frees a qube's `xenbus_device` while its event-channel bindings still point to it (`xen-blkback`, `events_base`) |
| [11328a-linux-xen-netback-mcast-locking.patch](11328a-linux-xen-netback-mcast-locking.patch) | Multi-queue multicast list updates race in `xen-netback` |
| [11328b-linux-xen-netback-xdp-headroom-bounds.patch](11328b-linux-xen-netback-xdp-headroom-bounds.patch) | `xen-netback` doesn't bound per-packet XDP headroom |
| [11328c-linux-xen-netback-hash-safety.patch](11328c-linux-xen-netback-hash-safety.patch) | Toeplitz hash teardown and key handling in `xen-netback` |
| [11329a-linux-xen-netfront-rx-single-fetch.patch](11329a-linux-xen-netfront-rx-single-fetch.patch) | `xen-netfront` reads a shared RX response twice, and the XDP tailroom |
| [11329b-linux-xen-blkfront-ring-cleanup.patch](11329b-linux-xen-blkfront-ring-cleanup.patch) | Ring, grant and resume cleanup in `xen-blkfront` |
| [11329c-linux-usbip-core-bounds.patch](11329c-linux-usbip-core-bounds.patch) | Bounds of isochronous IN frames and `actual_length` in `usbip-core` |
| [11329d-linux-usbip-vhci-rootport-race.patch](11329d-linux-usbip-vhci-rootport-race.patch) | The root-hub port and a TX/RX race in `vhci-hcd` |
| [11331b-linux-xen-gntalloc.patch](11331b-linux-xen-gntalloc.patch) | Per-VMA `grefs[]` in `xen-gntalloc` |
| [11331c-linux-xen-gntdev.patch](11331c-linux-xen-gntdev.patch) | `xen-gntdev` rejects `mremap` too late, and `dmabuf` |
| [11331d-linux-xen-evtchn.patch](11331d-linux-xen-evtchn.patch) | `kfree_rcu` and `eoi_list_lock` in `xen-evtchn` and `events_base` |
| [11331e-linux-xen-privcmd.patch](11331e-linux-xen-privcmd.patch) | VMA bounds and rollback in `xen-privcmd` |
| [11331f-linux-xen-pciback.patch](11331f-linux-xen-pciback.patch) | `xen-pciback` doesn't flush `op_work` before it unbinds on disconnect |
| [11331g-linux-xen-scsiback.patch](11331g-linux-xen-scsiback.patch) | Bounds of indirect scatter-gather lists and the IRQ drain in `xen-scsiback` |

## Where they were sent

State on 18 December 2026, from the advisories and [`docs/submissions.md`](../../../docs/submissions.md):

| Patch | Upstream |
|---|---|
| `11315` | Fixed as XSA-544 by QSB-129 (11 December 2026), in the dom0 kernel packages `7.3.7-2`, `6.18.66-2` and `6.12.120-2`. [qubes-issues#11315](https://github.com/QubesOS/qubes-issues/issues/11315) is closed, and this audit's [qubes-linux-kernel#1426](https://github.com/QubesOS/qubes-linux-kernel/pull/1426), which applies the XSA-544 patches, was merged ([advisory 01](../../../advisories/01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md)). |
| `11328a` | Fixed as XSA-546 by QSB-129. marmarek applied XSA-546 directly on 10 December, and this audit's [qubes-linux-kernel#1427](https://github.com/QubesOS/qubes-linux-kernel/pull/1427) was closed. [qubes-issues#11328](https://github.com/QubesOS/qubes-issues/issues/11328) is closed ([advisory 06](../../../advisories/01-in-qubes-threat-model-qsb/06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md)). |
| `11328b` | Not fixed upstream on 10 December 2026. The hardening went to netdev and xen-devel as an RFC on 11 December 2026. |
| `11328c` | Fixed in Linux mainline as XSA-547 (`d369d8cad458`, `Cc: stable`). XSA-547 follows regular Linux stable updates, outside QSB-129. |
| `11329a` to `11329d` | The bundled issue [qubes-issues#11329](https://github.com/QubesOS/qubes-issues/issues/11329) was closed by this audit (not planned). The `11329a` double fetch went to netdev and xen-devel on 12 December 2026 as `[net] xen-netfront: do not read RX responses twice`, with no reply. No submission is recorded for the other three. |
| `11331b`, `11331c` | Not sent: the trigger stays in one domain ([advisory 28](../../../advisories/02-outside-threat-model-worth-fixing/28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md#upstream)) |
| `11331d` | The `BIND_STATIC` hardening went to Juergen Gross and Stefano Stabellini on 11 December 2026, as a two-patch RFC with a new status ioctl |
| `11331e` | Sent on 12 December 2026 as an RFC, with the Xen security team in Cc. No reply on the lists, and no privcmd commit in Linux mainline since. |
| `11331f` | Not sent: requires a compromised stubdomain or a real AER event and affects only availability ([record of unsent patches](../../../docs/not-sent-accounting-2026-12-12.md#3-a-linux-kernel-xen-drivers)) |
| `11331g` | Not sent: no Qubes tool sets up vscsi devices, so users are not affected |

File names retain the original issue numbers. [qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331) was a bundled issue. A maintainer requested separate issues. Since 3 December 2026 it tracks only a `qrexec-daemon` bug, not these kernel patches. The bulletin-class attack claim for the frontend drivers in `11329a` to `11329d` was [retracted on 2 December 2026](../../../advisories/retracted/RETRACTED-00e-CRITICAL-reverse-boundary-xen-netfront-blkfront-usbip-ring0.md); the underlying source defects remain valid.

## How they were tested

Every patch builds `.ko` and `.o` kernel objects with Kbuild flags `KCFLAGS="-Wall -Wextra -Wno-unused-parameter -Werror"` ([Kbuild log](../../../verification/verified-patches/linux-kernel/kbuild-all-modules.log)). Each ASan, UBSan and LSan test links to the real source, fails before the fix and passes after, with zero `#ifdef FIXED` switches. All passed a hostile kernel review: [round-1 report](../../../verification/verified-patches/linux-kernel/adversarial-review-round1.md), [resolved round-1 PoC verification](../../../verification/verified-patches/linux-kernel/adv-review-pocs-verification.log), [full summary](../../../verification/verified-patches/linux-kernel/SUMMARY.md).

Live Qubes OS 4.3.2 kernel boots and 10,000-round post-fix runs for all 14 patches are in [Traces 27, 32, 34 and 35](../../../traces/README.md). `11331c` includes the `reapable_maps` index-reuse fix documented in [`repair-11331c-SUMMARY.md`](../../../verification/verified-patches/frontiers/repair-11331c-SUMMARY.md).

<details>
<summary>Kbuild targets and sanitizer logs by patch</summary>

| Patch | Kbuild `-Werror` target | Real-source sanitizer results, before -> after |
|---|---|---|
| `11315` | `events_base.o`, `xen-blkback.ko` | [`11315-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11315-asan-pre-post.log) (`exit=1 -> 0`; resume `rebind_evtchn_irq` and `XenbusStateUnknown` refcounts = `0`) |
| `11328a` | `xen-netback.ko` | [`11328a-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11328a-asan-pre-post.log) (`exit=1 -> 0`; `common.h` intact, `fe_mcast_lock` + `kfree_rcu`) |
| `11328b` | `xen-netback.ko` | [`11328b-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11328b-asan-pre-post.log) (`exit=1 -> 0`; per-SKB `XENVIF_RX_CB` snapshot) |
| `11328c` | `xen-netback.ko` | [`11328c-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11328c-asan-pre-post.log) (`exit=1 -> 0`) |
| `11329a` | `xen-netfront.ko` | [`11329a-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11329a-asan-pre-post.log) (`exit=1 -> 0`) |
| `11329b` | `xen-blkfront.ko` | [`11329b-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11329b-asan-pre-post.log) (`exit=1 -> 0`; split-request `blkfront_resume` and deferred ownership of foreign-access pages) |
| `11329c` | `usbip-core.ko` | [`11329c-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11329c-asan-pre-post.log) (`exit=-6 -> 0`; `usb_pipein` + monotonic non-overlapping ISO frames) |
| `11329d` | `vhci-hcd.ko` | [`11329d-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11329d-asan-pre-post.log) (`exit=1 -> 0`) |
| `11331b` | `xen-gntalloc.ko` | [`11331b-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11331b-asan-pre-post.log) (`exit=1 -> 0`) |
| `11331c` | `xen-gntdev.ko` | [`11331c-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11331c-asan-pre-post.log) (`exit=1 -> 0`; `get_unmapped_area` rejects a PV `mremap` before `move_page_tables`) |
| `11331d` | `events_base.o`, `xen-evtchn.ko` | [`11331d-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11331d-asan-pre-post.log) (`exit=1 -> 0`; `-F0` commutative with `11315`) |
| `11331e` | `xen-privcmd.ko` | [`11331e-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11331e-asan-pre-post.log) (`exit=1 -> 0`) |
| `11331f` | `xen-pciback.ko` | [`11331f-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11331f-asan-pre-post.log) (`exit=1 -> 0`) |
| `11331g` | `xen-scsiback.ko` | [`11331g-asan-pre-post.log`](../../../verification/verified-patches/linux-kernel/11331g-asan-pre-post.log) (`exit=1 -> 0`) |

</details>

## Kernel 6.18.66

Qubes `stable-6.18` moved to kernel 6.18.66 (`4d5ced87b9`) on 5 December 2026 (checked 8 December). These patches apply to 6.18.65. On 6.18.66, [`11331c-linux-xen-gntdev.patch`](11331c-linux-xen-gntdev.patch) no longer applies (`drivers/xen/gntdev.c`), and neither do `saturation/s3-linux-kernel/0004`, which stacks on `11331c`, and `post-saturation/p2-linux-618/0006`, because 6.18.66 has upstream's own fix for that deadlock. The remaining 34 of 37 published in-tree patches still apply. Only patch application was checked on 6.18.66; no rebase or build.

## Stacking with the later kernel series

After this folder, apply in order with `git am --whitespace=error`:

1. [`../saturation/s3-linux-kernel/`](../saturation/s3-linux-kernel/), 20 patches: 10 in-tree `6.18.65` patches for `usbip-host`, `xen-pciback`, the `xen-netback` control ring and Toeplitz bounce-buffering, `gntdev-dmabuf`, `gntalloc`, `xenbus`, `xen-blkback` and `privcmd`, plus 10 out-of-tree and packaging patches for `v4l2loopback v0.15.3`, `dummy-psu` and `u2mfn` ([`39-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md)).
2. [`../post-saturation/p2-linux-618/`](../post-saturation/p2-linux-618/README.md), 13 post-saturation `6.18.65` patches, `0001`–`0013`, which complete the conflict-free 55-patch R4.3 kernel stack. They cover the DMA flags and URB lifecycle of `usbip` / `vhci`, `0006` (`xen-gntdev` calls `copy_to_user()` outside `priv->lock`), the AER wait queue and `aer_lock` of `xen-pciback`, the reconnect `BUG_ON` and `INVALID_GRANT_REF` of `xen-blkfront` / `xen-netfront`, and `alloc_discontig_frames()` in `mmu_pv` ([`48-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md)).

Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.
