# Thirteen Linux 6.18 kernel fixes for USB pass-through, PCI error handling and the Xen disk and network drivers inside qubes (shown with source-level tests only) — not a Qubes security bulletin

> **Upstream (checked 12 December 2026):** usbip RFC v1 (covers part of `p2/0001` and `0003`), linux-usb, 11 Dec 2026 [`<179702178325.2144882.12541772547559263173@proton.me>`](https://lore.kernel.org/all/179702178325.2144882.12541772547559263173@proton.me/); usbip RFC v2, 12 Dec 2026 [`<179705376184.2692759.3157093445238577862@proton.me>`](https://lore.kernel.org/all/179705376184.2692759.3157093445238577862@proton.me/).

If you pass USB devices or disks between qubes, a misbehaving qube on the other end can, through the bugs fixed here, make the receiving qube's kernel stop at a fixed `BUG()` check (disk drivers) or hand `sys-usb`'s USB/IP code a request that claims its buffer is already prepared for DMA when it is not; all 13 bugs were shown by running the unmodified kernel functions in user-space sanitizer tests, not on a running Qubes system or physical USB hardware. For two `qvm-usb` client → `sys-usb` items (`0001`, `0003`) what was shown is: the `sys-usb` stub accepts the flag; in a source-bound sanitizer model the USB controller is given bus address `0`; no security impact demonstrated on hardware. `0002` is a use-after-free read of one integer field with no memory corruption shown. The remaining items are backend → client `BUG_ON` crashes, hangs, or local/out-of-memory robustness fixes.

| | |
|---|---|
| **Classification** | Outside the Qubes security-bulletin bar (`02-outside-threat-model-worth-fixing`): **`qvm-usb` client → `sys-usb` items `0001`/`0003`/`0002` (Non-QSB; no security impact demonstrated):** for `0001`/`0003`, the `sys-usb` stub accepts the flag; in a source-bound sanitizer model the USB controller is given bus address `0`; no security impact demonstrated on hardware (any DMA effect would in any case stay inside `sys-usb` behind VT-d/AMD-Vi); `0002` is a use-after-free read of one integer field (`priv->num_urbs`) with no memory corruption shown; **MEDIUM** availability DoS for `xen-blkfront` `BUG_ON` (`0009`/`0010`); **LOW** local/PV-AER/OOM robustness for the rest. |
| **Closest official Qubes bulletins** | `0001`–`0003`: [QSB-042](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-042-2018.txt) (XSA-270) and [QSB-092](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-092-2023.txt) (XSA-432) — a client qube attacking the kernel of the qube that serves it; `0009`/`0010`: [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) (XSA-396, which included a backend-triggered `netfront` `BUG_ON`). Source-bound tests only, no physical USB hardware, and the IOMMU keeps `0001`/`0003` inside `sys-usb`. |
| **Kernel** | Qubes `kernel-6.18.65-1.qubes.fc41` with this project's 24 earlier verified kernel patches. All 13 fixes also apply cleanly to plain Linux `v6.18.65`. Mainline `v7.4-rc5` still has the same code for 12 of the 13; the `gntdev` deadlock is fixed upstream in 6.18.66. |
| **How it was proven** | **Source-bound only:** the real kernel functions, taken unchanged from git, run in user space under AddressSanitizer, UndefinedBehaviorSanitizer or ThreadSanitizer, with kernel services (locks, xenstore, grant table, block layer) modelled. 17 test specs fail before and pass after (15 for the 13 findings, two of them ThreadSanitizer runs, plus 2 that check the lane's own discarded drafts of `0008`). Six libFuzzer targets on the final tree: 18,231,258 runs, 0 findings. Every commit builds with `-Wall -Wextra -Wno-unused-parameter -Werror` against the Qubes kernel configuration. |
| **Reviews** | Both hostile reviews are complete. [`google/gemini-4-carbon`](../../verification/verified-patches/post-saturation/reviews/verify-carbon-p2.md): **13/13 PASS** — all 17 test specs independently reproduced (fail before, pass after, pass on the `git am` result), 3 extra edge-case tests of its own pass, strict kernel build with 0 warnings. [`anthropic/claude-fable-5-2`](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p2-linux-618-review.md) (6 December 2026): **13/13 PASS** — no regression for normal `qvm-usb` bulk, isochronous, interrupt or scatter-list transfers, no leak, no new lock-order problem; it re-ran the 17 specs (17/17) and added four model tests of its own; it agrees nothing here belongs in folder `01`, and its wording corrections are applied on this page. Both are model and source reviews, not live tests. See the [ledger](../../verification/verified-patches/post-saturation/README.md). |
| **Fix** | 13 patches published under [`patches/verified/post-saturation/p2-linux-618/`](../../patches/verified/post-saturation/p2-linux-618/) (checksums identical to the lane's verified series). |
| **Workaround** | Not needed for most users; see "Am I affected?" below. |

## The 13 fixes, most important first

"Before → after" is the exit status of the same sanitizer test on the commit before the fix and on the fix (1 = failed scenario or kernel `BUG()`, 66 = ThreadSanitizer report, 0 = clean).

| Patch | What breaks, in plain words | Who can trigger it | Before → after |
|---|---|---|---|
| `0009` | A qube that serves a disk to another qube (for example `sys-usb` with a USB stick attached to a work qube using `qvm-block`) closes the disk and then says "connected" again; the receiving qube sets the disk up a second time and stops at `BUG_ON(info->nr_rings)`. With the Qubes setting `CONFIG_PANIC_ON_OOPS=y` the receiving qube dies. | The disk-serving qube, with two xenstore writes | 1 → 0 |
| `0010` | Same victim, other path: after one invalid reply the disk is disabled as designed, but a second "connected" makes the receiving qube run its first-time setup again and stop at `BUG_ON(info->gd != NULL)`. | The disk-serving qube | 1 → 0 |
| `0001` | A `qvm-usb` client AppVM can set the USB/IP flag `USBIP_URB_NO_TRANSFER_DMA_MAP` (`0x4`), which tells `sys-usb`'s kernel that the buffer is already prepared for DMA when it is not, so `usb_hcd_map_urb_for_dma()` skips the mapping and `urb->transfer_dma` stays `0`. **What was shown:** the `sys-usb` stub accepts the flag, and in a source-bound sanitizer model the USB controller (`xhci`/`ehci`) is given bus address `0`. **No security impact demonstrated on hardware** (never run on a physical controller; any DMA effect would stay inside `sys-usb` behind VT-d/AMD-Vi). The patch also strips `URB_FREE_BUFFER`, which avoids an invalid `kfree()` of a scatter-list page on controllers without scatter-gather support (`mm/slub.c` warns once and does not free the page on 6.18.65); normal x86 `sys-usb` controllers support scatter-gather and do not take that path. | The qube a USB device is attached to (`qvm-usb attach`) | 1 → 0 |
| `0002` | `sys-usb`'s USB/IP stub (`stub_rx.c`) read `priv->num_urbs` after handing over the last URB, when that URB may already have completed and its `stub_priv` been freed. This fixes a use-after-free read of one integer field (`priv->num_urbs`); with the Qubes kernel configuration and xHCI/EHCI/OHCI/UHCI the stale value is 0 or 1 and no memory corruption was shown. | The qube using the USB device (`qvm-usb attach`) | 1 and 66 → 0 |
| `0008` | While dom0 waits for a guest to answer a PCIe error-recovery (AER) request, the guest can disconnect; dom0 unmaps the shared page and keeps using it. The guest side is the PV PCI frontend (`xen-pcifront`). For default HVM PCI qubes (`sys-net`, `sys-usb`) that frontend runs in the Linux device-model stubdomain (`sys-net-dm`, `sys-usb-dm`, built with `CONFIG_XEN_PCIDEV_FRONTEND=y`), so reaching `0008` requires control of that stubdomain kernel plus a real PCIe AER hardware event. | A compromised device-model stubdomain (or a PV guest) with a PCI device, during a real AER event | 1 and 66 → 0 |
| `0007` | The single wait queue for those AER requests was re-initialised every time a device was bound to `pciback`; if that happened during a wait, the answer woke nobody (300 s stall) and a list check then hit `BUG()`. | dom0 itself (binding a device during an AER wait) | 1 → 0 |
| `0006` | The `gntdev` "map" call held `priv->lock` while copying its result to user memory. If `copy_to_user()` faults while another thread of the same process is inside `mmap()` or `munmap()` on the same `gntdev` file, holding `mmap_lock` and waiting for `priv->lock`, the two threads deadlock. This is the open item `S3-06`; upstream fixed it in 6.18.66 (`7620a997e4`), and this patch is that change rebased onto this project's earlier `gntdev` patch `11331c`. | A local user of `/dev/xen/gntdev` inside the same qube | 1 → 0 |
| `0005` | In the qube using a USB device, a request cancelled before it was sent was never given back when the connection died, so `usb_kill_urb()` waited forever. | `sys-usb` (stops reading, then drops the connection) | 1 → 0 |
| `0003` | Twin of `0001` on control transfers: a client that sends `USBIP_URB_DMA_MAP_SG` on an xHCI control (`ep0`) transfer makes `sys-usb` map `urb->sg` while `urb->transfer_dma` stays `0`, and `xhci_queue_ctrl_tx()` uses `transfer_dma` directly. **What was shown:** the stub accepts the flag, and in a source-bound sanitizer model the controller is given bus address `0`; **no security impact demonstrated on hardware**. The patch also rejects negative transfer lengths and scatter lists on isochronous pipes (the separate scatter-list overflow needs a controller without scatter-gather support, not a normal x86 `sys-usb`). | The qube using the USB device (`qvm-usb attach`) | 1 → 0 |
| `0004` | `sys-usb`, out of memory while building a request, left a list of request pointers dangling and cleaned it up twice. | Memory pressure only | 1 → 0 |
| `0012` | Network driver with several queues: when one queue cannot be set up, clean-up "ends access" to grant reference 0 for queues never set up. Reference 0 is the qube's console ring. | Resource shortage inside the qube itself (no backend trigger found) | 1 → 0 |
| `0011` | Same mistake in the disk driver. | Resource shortage inside the qube itself | 1 → 0 |
| `0013` | PV kernels (dom0): two large contiguous allocations of different sizes race, and the loser frees its helper array with the winner's size, giving pages that never belonged to it back to the allocator. | dom0 drivers racing, not a guest | 1 → 0 |

The Gemini review also checked all 17 `URB_*` request flags across every transfer type, the `gntdev` clean-up when a second thread maps the area during the copy, and disk-driver resume, online resize and retry after a failed setup: all pass.

## Fuzzing on the final tree

| Target | What the fuzzer controls | Runs |
|---|---|---|
| `usbip-stub-rx` | every byte the `sys-usb` stub reads, completion order | 255,748 |
| `usbip-vhci` | replies, unlinks and connection loss seen by the qube using the device | 833,704 |
| `pciback-conf` | PCI config-space reads and writes | 641,753 |
| `netback-ctrl` | `xen-netback` control-ring requests | 3,905,404 |
| `netback-tx-slots` | `xen-netback` transmit-ring slots | 11,818,661 |
| `blkback-ring` | `xen-blkback` ring, indirect and discard requests | 775,988 |

45 seconds per target with a 512 MB memory limit; 0 sanitizer findings on the final tree. On older commits, four of the six harnesses reproduced earlier findings (for example the `usbip` use-after-free and the unbounded `netback` control-ring loop), which shows they reach the code; the two transmit-ring and block-ring harnesses never found anything.

## Why this is not a Qubes Security Bulletin

Nothing here was run on a live Qubes system. Even taken at face value, each item is one of: a backend qube crashing or hanging the qube that chose to attach its disk or USB device (availability only); `qvm-usb` client → `sys-usb` items (`0001`–`0003`) for which only a source-bound model was shown (no security impact demonstrated on hardware; any DMA effect would stay inside `sys-usb` behind VT-d/AMD-Vi); a PCI error path that needs control of the kernel of `sys-net-dm` or `sys-usb-dm` (the device-model stubdomain where the PV PCI frontend runs for default HVM PCI qubes) plus a real PCIe AER hardware event; or a local or out-of-memory condition inside one qube.

## How a maintainer can check the disk-driver crash on a real system (not run by this audit)

Use **throw-away qubes only**: the expected result before the fix is a kernel panic in the victim qube.

1. In dom0, attach a block device of qube `attacker` to qube `victim` (for example `qvm-block attach victim attacker:loop0` after `losetup` in `attacker`).
2. In `attacker`, as root, find the backend directory with `xenstore-ls backend/vbd`; call it `B` (`backend/vbd/<victim-domid>/<devid>`).
3. `xenstore-write B/state 5` (Closing), wait until the victim's frontend state is 6, then `xenstore-write B/state 4` (Connected).
4. Expected without `0009`: `kernel BUG at drivers/block/xen-blkfront.c` on the victim's console, and the victim dies. Expected with `0009`: nothing happens and the disk stays closed.

## Am I affected? (read-only)

```bash
# In dom0: disks and USB devices currently passed between qubes
qvm-block list
qvm-usb list
# In any qube: kernel version
uname -r
```

You are exposed to the disk-driver crashes only while a qube has a disk attached from another qube, and to the USB/IP items only while a USB device is attached with `qvm-usb`.

## Immediate workaround

None needed for most users. Attach disks and USB devices only for as long as you need them, and only from qubes you would accept being able to crash the receiving qube.

## Verify after updating

`uname -r` in the qube should show a kernel built with these patches. The source-bound tests can be re-run in the lab (`p2-linux/scripts/srcbound.py` with `tests/specs.json`); each must fail on the commit before its fix and pass after.

## Limits — what was not done

- No live reproduction; the `BUG()` lines come from running the unmodified functions in a harness whose `BUG()` aborts. The models can be wrong; the lane lists the model errors it found and fixed.
- No hardware test of the USB/IP DMA flag; no real AER event.
- The `claude-fable-5-2` and `gemini-4-carbon` reviews (13/13 PASS each) are source and model reviews; neither ran anything on a live system or on hardware.

Not patched, recorded for upstream: `net/9p/trans_xen.c` in 6.18.65 lacks two mainline fixes (`72cb9ee4f6d8`, `8fc518e489c1`); Qubes does not use 9pfs. Related earlier work: [Advisory 39](39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md).

Internal tracking IDs used in the review files: `P2-01`–`P2-13` = patches `0001`–`0013` in the same order (the table above is sorted by importance instead).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / Class C (`0` dynamic indirect calls across 5 entire `.ko` modules / 442 functions + VT-d/AMD-Vi IOMMU containment; `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: none of these Linux frontend, `pciback`, or `qvm-usb` kernel bugs lets an attacker hijack a CPU instruction pointer across a Qubes boundary. Module-wide `elf_cfg_check.py --assert-zero-indirect-calls` across **5 entire compiled kernel modules** (`xen-netfront.ko`, `xen-blkfront.ko`, `vhci-hcd.ko`, `usbip-host.ko`, `xen-blkback.ko` — `442` functions total) plus `usbip_pad_iso`/`usbip_recv_xbuff` in `usbip-core.ko` proves **`0` dynamic indirect calls and `0` dynamic indirect jumps**. Obscure-mechanism proofs ([Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md) `M5`, [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M8`, [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) `M6`) further prove `0` function pointers in `vhci_*`/`usbip_*` structs, `0` indirect calls on negative `xen-pciback` config offsets (`-0xff0`/`-0x1000`), deterministic `ud2` traps on `blkfront`/`v4l2loopback` `BUG_ON`, and hardware VT-d/AMD-Vi IOMMU sandboxing of `sys-usb` DMA (`transfer_dma = 0` cannot touch Xen/`dom0`/other qubes). Post-fix (`11329a..d`, `s3`, `p2`), all `16/16` cases exit `0` with `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-07-11329-linux-frontends-usbip.md`](../../verification/pc-control-proofs/proofs/lane-07-11329-linux-frontends-usbip.md) (JSON verdict: [`lane-07-11329-linux-frontends-usbip.json`](../../verification/pc-control-proofs/verdicts/lane-07-11329-linux-frontends-usbip.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-07-11329-linux-frontends-usbip/tests/run_test.py
  ```

