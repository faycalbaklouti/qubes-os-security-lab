# Linux 6.18.65: 13 patches for USB/IP, Xen PCI error handling and the Xen disk and network frontends (`p2-linux-618`)

On Qubes OS R4.3, a qube that serves a disk can crash the client qube's kernel (`xen-blkfront` `BUG_ON`, `0009` and `0010`). 

All 13 findings are source-bound only: none was tested in a live dom0 or on physical USB hardware. They sit outside the Qubes security bulletin bar, in [`48-MEDIUM`](../../../../advisories/02-outside-threat-model-worth-fixing/48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md).

## The patches

| Patch | What it fixes |
|---|---|
| [0001](0001-usbip-never-take-URB_NO_TRANSFER_DMA_MAP-or-URB_FREE.patch), [0003](0003-usbip-stub_rx-reject-negative-lengths-and-scatterlis.patch) | The USB/IP stub in `sys-usb` accepts DMA flags from a `qvm-usb` client; `0001` also stops an invalid `kfree()` |
| [0002](0002-usbip-stub_rx-do-not-read-stub_priv-after-the-last-U.patch) | A use-after-free read of one integer field, `priv->num_urbs` |
| [0004](0004-usbip-stub_rx-do-not-leave-dangling-URB-pointers-on-.patch), [0005](0005-usbip-vhci_hcd-give-back-unlinked-URBs-that-were-nev.patch) | `stub_rx` leaves dangling URB pointers after an allocation failure, and `vhci_hcd` doesn't give back unlinked URBs that were never sent |
| [0006](0006-xen-gntdev-do-not-hold-priv-lock-across-copy_to_user.patch) | A deadlock when `copy_to_user()` faults while `xen-gntdev` holds `priv->lock` |
| [0007](0007-xen-pciback-initialise-the-AER-wait-queue-statically.patch), [0008](0008-xen-pciback-do-not-use-the-shared-page-in-the-AER-pa.patch) | The AER wait queue and `aer_lock` of the PV `xen-pciback` |
| [0009](0009-xen-blkfront-do-not-set-up-the-rings-of-a-closed-dev.patch), [0010](0010-xen-blkfront-do-not-connect-a-device-again-that-was-.patch) | A misbehaving disk backend can make `xen-blkfront` hit `BUG_ON` in the receiving qube (availability only) |
| [0011](0011-xen-blkfront-mark-the-ring-references-of-a-new-ring-.patch), [0012](0012-xen-netfront-mark-the-ring-references-of-a-new-queue.patch) | Ring references of a new ring or queue start as `0` instead of `INVALID_GRANT_REF` |
| [0013](0013-x86-xen-free-the-unused-discontig-frames-array-with-.patch) | `alloc_discontig_frames()` in `mmu_pv` frees its array with the wrong order |

Impact:

- `0001` (`URB_NO_TRANSFER_DMA_MAP`) and `0003` (`USBIP_URB_DMA_MAP_SG` on xHCI control pipes) are reached from a `qvm-usb` client → `sys-usb`.  In a source-bound sanitizer model the controller receives bus address 0. No security impact was demonstrated on hardware, and any DMA effect would stay inside `sys-usb` behind VT-d / AMD-Vi. `0001` also strips `URB_FREE_BUFFER`, which avoids an invalid `kfree()` of a scatter-list page on controllers without scatter-gather support; on 6.18.65 `mm/slub.c` warns once and doesn't free the page.
- `0002`: With the Qubes kernel configuration and xHCI, EHCI, OHCI or UHCI, the stale `priv->num_urbs` value is 0 or 1. No memory corruption was shown.
- `0006` moves `copy_to_user()` outside `priv->lock` in `xen-gntdev`. If `copy_to_user()` faults while another thread of the same process is inside `mmap()` or `munmap()` on the same `gntdev` file, holding `mmap_lock` and waiting for `priv->lock`, the two threads deadlock.
- `0007`–`0008`: For the default HVM PCI qubes (`sys-net`, `sys-usb`) the PV PCI frontend (`xen-pcifront`) runs in the Linux device-model stubdomain (`sys-net-dm`, `sys-usb-dm`, `CONFIG_XEN_PCIDEV_FRONTEND=y`). Reaching `0008` needs control of that stubdomain's kernel plus a real PCIe AER hardware event.

- Before-and-after tests on Linux mainline on 12 December 2026 used rebased `0002`, `0004` and `0005`: KASAN catches the memory-safety errors of `0002` and `0004` in `usbip-host`, and without `0005` a USB/IP client hangs in `D` state when it detaches a device while the network to the server is down ([record](../../../../proofs/linux__usbip__stub-rx-vhci-four-fixes/README.md)).

## Where they were sent

State on 17 December 2026, from [advisory 48](../../../../advisories/02-outside-threat-model-worth-fixing/48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md#fix-and-upstream) and the [record of the usbip series](../../../../proofs/linux__usbip__stub-rx-vhci-four-fixes/README.md):

| Patch | Upstream |
|---|---|
| `0009`, `0010` | Sent to xen-devel and linux-block on 12 December 2026 as the anonymous RFC "xen-blkfront: survive a misbehaving backend" |
| `0013` | Sent to the x86 and Xen maintainers on 12 December 2026 |
| `0001`, `0003` | Part of these USB flag fixes went to linux-usb as an anonymous RFC, [v1](https://lore.kernel.org/all/<email>/) on 11 December 2026 and [v2](https://lore.kernel.org/all/<email>/) on 12 December. Greg Kroah-Hartman declined the series because it has no sign-off from a known identity, so it won't be sent again. |
| `0002`, `0004`, `0005` | Rebased onto Linux mainline, they were patches 2/4 to 4/4 of the anonymous `[RFC PATCH 0/4]` to linux-usb on 12 December 2026. The USB maintainer declined it on 13 December ("Again, no, please stop."), so it is not sent again. |
| `0006` | Fixed upstream in 6.18.66 (`7620a997e4`) |
| `0007`, `0008`, `0011`, `0012` | Not sent. The [record of unsent patches](../../../../docs/not-sent-accounting-2026-12-12.md#3-a-linux-kernel-xen-drivers) gives the reason for each. |

## Kernel 6.18.66

Qubes `stable-6.18` has been at kernel 6.18.66 since 5 December 2026; this was checked on 8 December.  `0006` no longer applies to `drivers/xen/gntdev.c` on 6.18.66, which already fixes the deadlock upstream (`7620a997e4`: `gntdev_ioctl_map_grant_ref()` unlocks before `copy_to_user()` and looks the map up again on failure). The other 12 still apply. The apply-only check followed the documented stack order, skipping three inapplicable files: `linux-kernel/11331c`, `saturation/s3-linux-kernel/0004` and this `0006`. Nothing was rebased or built on 6.18.66.

## How to apply

### Stack A: the full Qubes OS R4.3 `6.18.65` kernel stack (`55` patches in all)

1. The upstream tarball `linux-6.18.65.tar.xz` (`v6.18.65`).
2. The `18` Qubes `stable-6.18` packaging patches from `qubes-linux-kernel`'s `kernel.spec.in`: `Patch1` (`0002-mce-...`) through `Patch63` (`xen-pciback-pm-suspend.patch`) in spec order. This gives the tree `bb397411e8df63659b56d43b0ebcd410ada103aa`, identical to `p2-linux` `ba4fc73ae^{tree}`.
3. The `14` earlier verified patches in [`../../linux-kernel/`](../../linux-kernel/README.md), with `git am --whitespace=error`. There is no `11331a` in `linux-kernel/`; `11331a` is `qubes-core-qrexec-daemon-safety` in [`../../userspace-c/`](../../userspace-c/README.md).
   1. `11315-linux-xen-blkback-events-uaf.patch`
   2. `11328a-linux-xen-netback-mcast-locking.patch`
   3. `11328b-linux-xen-netback-xdp-headroom-bounds.patch`
   4. `11328c-linux-xen-netback-hash-safety.patch`
   5. `11329a-linux-xen-netfront-rx-single-fetch.patch`
   6. `11329b-linux-xen-blkfront-ring-cleanup.patch`
   7. `11329c-linux-usbip-core-bounds.patch`
   8. `11329d-linux-usbip-vhci-rootport-race.patch`
   9. `11331b-linux-xen-gntalloc.patch`
   10. `11331c-linux-xen-gntdev.patch`
   11. `11331d-linux-xen-evtchn.patch`
   12. `11331e-linux-xen-privcmd.patch`
   13. `11331f-linux-xen-pciback.patch`
   14. `11331g-linux-xen-scsiback.patch`
4. The `10` in-tree patches in [`../../saturation/s3-linux-kernel/`](../../saturation/s3-linux-kernel/), with `git am --whitespace=error`. The other files cover out-of-tree `u2mfn`, `dummy_psu` and `v4l2loopback`, plus `qubes-linux-kernel` packaging.
   15. `S3-01-K1-usbip-stub_rx-do-not-touch-stub_priv-after-dropping-.patch`
   16. `S3-02-K2-xen-pciback-reject-config-space-offsets-outside-0.40.patch`
   17. `S3-05-K3-xen-pciback-handle-missing-driver-data-in-Qubes-susp.patch` (Qubes only; it patches `xen-pciback-pm-suspend.patch`)
   18. `0001-xen-netback-validate-control-ring-producer-index-and.patch`
   19. `0002-xen-netback-bounce-buffer-Toeplitz-hash-mappings-and.patch`
   20. `0003-xen-privcmd-forbid-full-VMA-mremap-relocation-and-re.patch`
   21. `0004-xen-gntdev-validate-imported-dma-buf-SG-alignment-an.patch`
   22. `0005-xen-gntalloc-fix-page-leak-and-gref_size-underflow-o.patch`
   23. `0006-xen-xenbus-reject-invalid-duplicate-XS_TRANSACTION_E.patch`
   24. `0007-xen-blkback-mark-rings-active-only-after-setup-and-c.patch`

   This gives the tree `d33b9664b8de7c614808afeac9db57029e1137e4`, identical to `p2-linux` `21155a585d04^{tree}`.
5. This series, `0001..0013*.patch`, with `git am --whitespace=error`:
   - `0001`–`0005`: `usbip` (`stub_rx`, `usbip_common`, `vhci_hcd`)
   - `0006`: `xen/gntdev` (`P2-06`, `copy_to_user()` outside `priv->lock`, rebased onto `11331c`)
   - `0007`–`0008`: `xen-pciback` AER wait queue and `aer_lock`
   - `0009`–`0012`: the reconnect and error-state `BUG_ON` and the `INVALID_GRANT_REF` initialization of `xen-blkfront` and `xen-netfront`
   - `0013`: the order fix in `alloc_discontig_frames()` of `arch/x86/xen/mmu_pv.c`

   This gives the tree `55840c6c94b512ae2376251e289fd82c82ca3831`, bit for bit identical to `p2-linux` `80b953ee4c9a^{tree}`.

The two `0006` patches don't overlap. `s3-linux-kernel/0006-xen-xenbus-reject-invalid-duplicate-XS_TRANSACTION_E.patch` fixes `drivers/xen/xenbus/xenbus_dev_frontend.c` and applies unchanged. `s3-linux-kernel/` had no patch for the `xen/gntdev` deadlock fixed upstream in Linux 6.18.66 (`7620a997e4`). This series supplies `0006-xen-gntdev-do-not-hold-priv-lock-across-copy_to_user.patch`, rebased onto `11331c` (`reapable_maps` + `gntdev_find_map_index()`). No replacement is needed in `s3-linux-kernel/`.

### Stack B: pristine upstream `v6.18.65`, without the Qubes `stable-6.18` patches

Skipping only the Qubes-specific `S3-05-K3`, all `14` [`../../linux-kernel/`](../../linux-kernel/README.md) patches, the `9` remaining in-tree patches of [`../../saturation/s3-linux-kernel/`](../../saturation/s3-linux-kernel/) and all `13` `P2` patches (`0001..0013*.patch`) apply cleanly (`36/36`) onto pristine upstream `v6.18.65` with `git am --whitespace=error`.

## How they were tested

Kbuild with `-Wall -Wextra -Wno-unused-parameter -Werror` is clean. `17/17` P2 tests and `3/3` extra ASan, UBSan and TSan tests pass. Normal `qvm-usb` traffic doesn't regress, and nothing leaks.

<details>
<summary>Review records</summary>

Both hostile reviews are complete. `gemini-4-carbon` ([`verify-carbon-p2.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p2.md)): `13/13` PASS, `-Wall -Wextra -Wno-unused-parameter -Werror` Kbuild clean, `17/17` P2 plus `3/3` extra ASan/UBSan/TSan tests PASS. `claude-fable-5-2` ([`fable-5-2-p2-linux-618-review.md`](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p2-linux-618-review.md), 6 December 2026): `13/13` PASS, no regression for normal `qvm-usb` traffic, no leak, `17/17` specs re-run plus 4 model tests of its own.

</details>

## Checksums

Check the files with `sha256sum -c SHA256SUMS.txt` (`13/13 OK`).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
