# Thirteen Linux 6.18 kernel fixes for USB pass-through, PCI error handling and the Xen disk and network drivers inside qubes (shown with source-level tests only) — not a Qubes security bulletin

If you pass USB devices or disks between qubes, a misbehaving qube on the other end can, through the bugs fixed here, make the receiving qube's kernel stop at a fixed `BUG()` check (disk drivers) or hand `sys-usb`'s USB/IP code a request that claims its buffer is already prepared for DMA when it is not; all 13 bugs were shown by running the unmodified kernel functions in user-space sanitizer tests, not on a running Qubes system or physical USB hardware. In the source-bound models, two cross-qube `qvm-usb` bugs (`0001`, `0003`) program `sys-usb`'s USB controller with bus address `0` (`transfer_dma = 0`, enabling low-GPA physical RAM DMA overwrite/exfiltration inside `sys-usb` behind VT-d/AMD-Vi) and `0002` triggers a `sys-usb` Ring-0 `stub_priv` slab UAF; the remaining items are backend->client `BUG_ON` crashes, hangs, or local/OOM robustness fixes.

| | |
|---|---|
| **Classification** | Outside the Qubes security-bulletin bar (`02-outside-threat-model-worth-fixing`): **MEDIUM-HIGH opt-in `qvm-usb` client -> `sys-usb` Ring-0 security bugs (source-confirmed, not yet tested on physical USB hardware; Non-QSB)** for `0001`/`0003` (bus-address-0 DMA read/write into/out of `sys-usb` low guest physical RAM, bounded to `sys-usb` by VT-d/AMD-Vi) and `0002` (`stub_priv_cache` Ring-0 slab UAF); **MEDIUM** availability DoS for `xen-blkfront` `BUG_ON` (`0009`/`0010`); **LOW** local/PV-AER/OOM robustness for the rest. |
| **Kernel** | Qubes `kernel-6.18.65-1.qubes.fc41` with this project's 24 earlier verified kernel patches. All 13 fixes also apply cleanly to plain Linux `v6.18.65`. Mainline `v7.4-rc5` still has the same code for 12 of the 13; the `gntdev` deadlock is fixed upstream in 6.18.66. |
| **How it was proven** | **Source-bound only:** the real kernel functions, taken unchanged from git, run in user space under AddressSanitizer, UndefinedBehaviorSanitizer or ThreadSanitizer, with kernel services (locks, xenstore, grant table, block layer) modelled. 17 test specs fail before and pass after (15 for the 13 findings, two of them ThreadSanitizer runs, plus 2 that check the lane's own discarded drafts of `0008`). Six libFuzzer targets on the final tree: 18,231,258 runs, 0 findings. Every commit builds with `-Wall -Wextra -Wno-unused-parameter -Werror` against the Qubes kernel configuration. |
| **Reviews** | `google/gemini-4-carbon`: all 13 patches confirmed and clean, all 17 test specs independently reproduced (fail before, pass after, pass on the `git am` result), 3 extra edge-case tests of its own pass, strict kernel build with 0 warnings. **No `claude-fable-5-2` review was run for this lane**, so the dual hostile review is incomplete. See the [ledger](../../verification/verified-patches/post-saturation/README.md). |
| **Fix** | 13 patches published under [`patches/verified/post-saturation/p2-linux-618/`](../../patches/verified/post-saturation/p2-linux-618/) (checksums identical to the lane's verified series). |
| **Workaround** | Not needed for most users; see "Am I affected?" below. |

## The 13 fixes, most important first

"Before → after" is the exit status of the same sanitizer test on the commit before the fix and on the fix (1 = failed scenario or kernel `BUG()`, 66 = ThreadSanitizer report, 0 = clean).

| Patch | What breaks, in plain words | Who can trigger it | Before → after |
|---|---|---|---|
| `0009` | A qube that serves a disk to another qube (for example `sys-usb` with a USB stick attached to a work qube using `qvm-block`) closes the disk and then says "connected" again; the receiving qube sets the disk up a second time and stops at `BUG_ON(info->nr_rings)`. With the Qubes setting `CONFIG_PANIC_ON_OOPS=y` the receiving qube dies. | The disk-serving qube, with two xenstore writes | 1 → 0 |
| `0010` | Same victim, other path: after one invalid reply the disk is disabled as designed, but a second "connected" makes the receiving qube run its first-time setup again and stop at `BUG_ON(info->gd != NULL)`. | The disk-serving qube | 1 → 0 |
| `0001` | A `qvm-usb` client AppVM can set `USBIP_URB_NO_TRANSFER_DMA_MAP` (`0x4`), making `usb_hcd_map_urb_for_dma()` skip mapping and leaving `urb->transfer_dma == 0`. `xhci`/`ehci` then program `sys-usb`'s physical USB controller with **bus address `0` (`GPA 0..len`, up to 4 MiB)**: IN transfers overwrite `sys-usb`'s low guest physical RAM, and OUT transfers exfiltrate `sys-usb`'s low RAM to the attached USB device (confined to `sys-usb` by VT-d/AMD-Vi; **not observed on physical hardware**). For `URB_FREE_BUFFER`, on normal x86 `sys-usb` HCDs (`sg_tablesize = ~0`) `stub_free_priv_and_urb()` sets `transfer_buffer = NULL` before `usb_free_urb()`, so it does **not** double-free on x86 xHCI; its invalid `kfree(sg_virt(sg))`/page double-free hits only non-SG HCDs (`sg_tablesize == 0`, `priv->sgl` split path) and stripping it also prevents `err_urb` double-frees under `0004`. | The qube a USB device is attached to (`qvm-usb attach`) | 1 → 0 |
| `0002` | Cross-qube (`qvm-usb` client -> `sys-usb` Ring 0) `stub_priv_cache` slab UAF: `stub_rx.c` reads `priv->num_urbs` after submitting the last URB when completion finishes quickly or under synchronous `SET_CONFIGURATION` tweaks (`CONFIG_PREEMPT=y`); if reclaimed with `priv->num_urbs > 1`, the next loop iteration dereferences `priv->urbs[1]` from reused slab memory. | The qube using the USB device (`qvm-usb attach`) | 1 and 66 → 0 |
| `0008` | While dom0 waits for a guest to answer a PCIe error-recovery (AER) request, the guest can disconnect; dom0 unmaps the shared page and keeps using it. Needs a real AER event and the PV PCI frontend; default R4.3 PCI qubes are HVM. | A guest (or its stubdomain) with a PCI device, during an AER event | 1 and 66 → 0 |
| `0007` | The single wait queue for those AER requests was re-initialised every time a device was bound to `pciback`; if that happened during a wait, the answer woke nobody (300 s stall) and a list check then hit `BUG()`. | dom0 itself (binding a device during an AER wait) | 1 → 0 |
| `0006` | The `gntdev` "map" call held a lock while copying to user memory; if that memory is itself a `gntdev` mapping, the page fault needs the same lock: deadlock. This is the open item `S3-06`; upstream fixed it in 6.18.66 (`7620a997e4`), and this patch is that change rebased onto this project's earlier `gntdev` patch `11331c`. | A local user of `/dev/xen/gntdev` inside the same qube | 1 → 0 |
| `0005` | In the qube using a USB device, a request cancelled before it was sent was never given back when the connection died, so `usb_kill_urb()` waited forever. | `sys-usb` (stops reading, then drops the connection) | 1 → 0 |
| `0003` | **Hidden twin of `0001`'s bus-address-0 DMA bug (plus negative-length & non-SG bounds):** sending `USBIP_URB_DMA_MAP_SG` on an xHCI **control (`ep0`)** transfer maps `urb->sg` via `dma_map_sg()` while leaving `urb->transfer_dma == 0`, which `xhci_queue_ctrl_tx()` reads directly (ignoring `urb->sg`) — giving the **exact same `sys-usb` low-GPA (`0..len`) DMA overwrite/exfiltration** as `0001` (not merely kernel warnings; still not observed on physical hardware). Also rejects negative transfer lengths and scatterlists on isochronous pipes (the separate SG overflow needs a non-SG HCD, not normal x86 `sys-usb`). | The qube using the USB device (`qvm-usb attach`) | 1 → 0 |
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

Nothing here was run on a live Qubes system. Even taken at face value, each item is one of: a backend qube crashing or hanging the qube that chose to attach its disk or USB device (availability only); opt-in `qvm-usb` client -> `sys-usb` DMA/UAF primitives (`0001`–`0003`) whose worst modelled effect stays inside `sys-usb` behind VT-d/AMD-Vi and has not been observed on physical USB hardware; a PCI error path that needs real hardware AER events and the PV PCI frontend, which default R4.3 PCI qubes do not use; or a local or out-of-memory condition inside one qube.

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
- No Fable review for this lane.

Not patched, recorded for upstream: `net/9p/trans_xen.c` in 6.18.65 lacks two mainline fixes (`72cb9ee4f6d8`, `8fc518e489c1`); Qubes does not use 9pfs. Related earlier work: [Advisory 39](39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md).

Internal tracking IDs used in the review files: `P2-01`–`P2-13` = patches `0001`–`0013` in the same order (the table above is sorted by importance instead).
