# A qube that serves a disk or USB device can crash the receiving qube's kernel: 13 Linux 6.18 fixes for USB pass-through, PCI error handling and the Xen disk and network drivers

A qube that serves a disk or a USB device to another qube can crash the receiving qube's kernel. A qube using a USB device can also send `sys-usb` a request whose DMA flag is wrong. Two of the disk-driver crashes were shown live on bare metal, and a third fix, `0013`, was tested there with a test module. The other bugs were shown only in user-space sanitizer tests of the unmodified kernel functions. Attach disks and USB devices only while you need them, and only from qubes you would let crash the receiving qube.

These are not security vulnerabilities under the Qubes OS threat model as shown. The disk-driver crashes are denial of service against a qube that attached a disk from another qube. For the USB flag items only a model was shown, and any DMA effect would stay inside `sys-usb` behind the IOMMU. The other items need a compromised device-model stubdomain during a real PCIe error, dom0 itself, or memory pressure inside one qube. They are still worth fixing, because each is a kernel bug on a path that another qube feeds.

| Status | 18 December 2026 |
|---|---|
| Rating | MEDIUM on this tracker's scale for the disk-driver crashes `0009` and `0010`, LOW for the rest. No security impact demonstrated for the USB flag items. |
| Affected | Qubes `kernel-6.18.65-1.qubes.fc41`. Mainline `v7.4-rc5` still has 12 of the 13 bugs. |
| Shown by | All 13 in user-space sanitizer tests. `0009`, `0010` and `0013` also on bare-metal Qubes OS 4.3.2 with a mainline kernel. |
| Fix | 13 patches in this repository |
| Upstream | `0009`, `0010` and `0013` mailed as RFCs on 12 December 2026. Both disk-driver crashes: [qubes-issues#11434][i11434], opened and closed as not planned on 21 December. The USB flag fixes were declined on linux-usb. `0006` is fixed upstream. Details under [Fix and upstream](#fix-and-upstream). |
| Workaround | Attach disks and USB devices only while you need them |

## What to do

Check which disks and USB devices are passed between qubes, in dom0, and the kernel version of a qube. Both only read:

```bash
# In dom0: disks and USB devices currently passed between qubes
qvm-block list
qvm-usb list
# In any qube: kernel version
uname -r
```

You are exposed to the disk-driver crashes only while a qube has a disk attached from another qube, and to the USB/IP items only while a USB device is attached with `qvm-usb`. Most users need no workaround. Attach disks and USB devices only for as long as you need them, and only from qubes you would accept being able to crash the receiving qube.

After an update, `uname -r` in the qube should show a kernel built with these patches. The source-bound tests can be re-run in the lab, and each must fail on the commit before its fix and pass after it.

## The 13 fixes, most important first

"Test" is the exit status of the same sanitizer test on the commit before the fix and on the fix. 1 is a failed scenario or a kernel `BUG()`, 66 a ThreadSanitizer report, and 0 clean.

| Patch | What breaks, who can trigger it, and the test result |
|---|---|
| `0009` | A qube that serves a disk to another qube closes the disk and then says "connected" again. The receiving qube sets the disk up a second time and stops at `BUG_ON(info->nr_rings)`. With the Qubes setting `CONFIG_PANIC_ON_OOPS=y`, the receiving qube dies. An example is `sys-usb` with a USB stick attached to a work qube using `qvm-block`. The disk-serving qube needs two xenstore writes. Test: 1 before, 0 after. |
| `0010` | Same victim, other path. After one invalid reply the disk is disabled as designed, but a second "connected" makes the receiving qube run its first-time setup again and stop at `BUG_ON(info->gd != NULL)`. Triggered by the disk-serving qube. Test: 1 before, 0 after. |
| `0001` | A client qube of `qvm-usb` can set the USB/IP flag `0x4`, named under this table. It tells the kernel of `sys-usb` that the buffer is already prepared for DMA when it isn't, so the mapping is skipped and `urb->transfer_dma` stays `0`. What was shown: the `sys-usb` stub accepts the flag, and in a source-bound sanitizer model the USB controller is given bus address `0`. No security impact was demonstrated on hardware. Triggered by the qube a USB device is attached to. Test: 1 before, 0 after. |
| `0002` | The USB/IP stub of `sys-usb` read `priv->num_urbs` after handing over the last request, when that request may already have completed and been freed. This is a use-after-free read of one integer field. With the Qubes kernel configuration and the usual USB controllers the stale value is 0 or 1, and no memory corruption was shown. Triggered by the qube using the USB device. Test: 1 and 66 before, 0 after. |
| `0008` | While dom0 waits for a guest to answer a PCIe error-recovery (AER) request, the guest can disconnect. dom0 then unmaps the shared page and keeps using it. Reaching this needs control of the kernel of a device-model stubdomain, or a PV guest with a PCI device, plus a real PCIe AER hardware event. Test: 1 and 66 before, 0 after. |
| `0007` | The single wait queue for those AER requests was set up again every time a device was bound to `pciback`. If that happened during a wait, the answer woke nobody, which stalled for 300 s, and a list check then hit `BUG()`. Triggered by dom0 itself, binding a device during an AER wait. Test: 1 before, 0 after. |
| `0006` | The `gntdev` "map" call held a lock while copying its result to user memory, so two threads of one process using the same `gntdev` file could deadlock. Triggered by a local user of `/dev/xen/gntdev` inside the same qube. Upstream fixed it in 6.18.66 (`7620a997e4`). Test: 1 before, 0 after. |
| `0005` | In the qube using a USB device, a request cancelled before it was sent was never given back when the connection died, so `usb_kill_urb()` waited forever. Triggered by `sys-usb`, which stops reading and then drops the connection. Test: 1 before, 0 after. |
| `0003` | Twin of `0001` on control transfers: with `USBIP_URB_DMA_MAP_SG` on an xHCI control transfer, `sys-usb` maps a scatter list while `urb->transfer_dma` stays `0`, and the controller driver uses that value directly. What was shown: the stub accepts the flag, and in a source-bound model the controller is given bus address `0`. No security impact was demonstrated on hardware. Triggered by the qube using the USB device. Test: 1 before, 0 after. |
| `0004` | `sys-usb`, out of memory while building a request, left a list of request pointers dangling and cleaned it up twice. Memory pressure only. Test: 1 before, 0 after. |
| `0012` | Network driver with several queues: when one queue can't be set up, the clean-up "ends access" to grant reference 0 for queues that were never set up. Reference 0 is the qube's console ring. Triggered only by a resource shortage inside the qube itself; no backend trigger was found. Test: 1 before, 0 after. |
| `0011` | The same mistake in the disk driver. Triggered only by a resource shortage inside the qube itself. Test: 1 before, 0 after. |

The flag `0x4` of `0001` is `USBIP_URB_NO_TRANSFER_DMA_MAP`.
| `0013` | PV kernels such as dom0: two large contiguous allocations of different sizes race, and the loser frees its helper array with the winner's size. That gives pages that never belonged to it back to the allocator. Triggered by dom0 drivers racing, not by a guest. Test: 1 before, 0 after. |

<details>
<summary>More detail on the USB flag items <code>0001</code> and <code>0003</code>, the AER item <code>0008</code> and the <code>gntdev</code> deadlock <code>0006</code></summary>

`0001`: with the flag set, `usb_hcd_map_urb_for_dma()` skips the mapping. The model gave the bus address `0` to the `xhci` or `ehci` controller. The patch was never run on a physical controller, and any DMA effect would stay inside `sys-usb` behind VT-d or AMD-Vi. The patch also strips `URB_FREE_BUFFER`, which avoids an invalid `kfree()` of a scatter-list page on controllers without scatter-gather support. On 6.18.65, `mm/slub.c` warns once and doesn't free the page. Normal x86 `sys-usb` controllers support scatter-gather and don't take that path.

`0002`: the read is in `stub_rx.c`, after the last URB was handed over, when its `stub_priv` may already be freed. The controllers checked were xHCI, EHCI, OHCI and UHCI.

`0003`: the transfer is an `ep0` control transfer, and `xhci_queue_ctrl_tx()` uses `transfer_dma` directly. The patch also rejects negative transfer lengths and scatter lists on isochronous pipes. The separate scatter-list overflow needs a controller without scatter-gather support, not a normal x86 `sys-usb`.

`0008`: the guest side is the PV PCI frontend, `xen-pcifront`. For the default HVM PCI qubes (`sys-net`, `sys-usb`) that frontend runs in the Linux device-model stubdomain (`sys-net-dm`, `sys-usb-dm`, built with `CONFIG_XEN_PCIDEV_FRONTEND=y`).

`0006`: the call held `priv->lock` across `copy_to_user()`. If the copy faults while another thread of the same process is inside `mmap()` or `munmap()` on the same file, holding `mmap_lock` and waiting for `priv->lock`, the two threads deadlock. This was the open item `S3-06`. The patch is the upstream change `7620a997e4` rebased onto an earlier `gntdev` patch of this audit, `11331c`.

The first review also checked all 17 `URB_*` request flags across every transfer type, the `gntdev` clean-up when a second thread maps the area during the copy, and disk-driver resume, online resize and retry after a failed setup. All pass.

</details>

## How it was shown

All 13 bugs were shown source-bound: the real kernel functions, taken unchanged from git, ran in user space under AddressSanitizer, UndefinedBehaviorSanitizer or ThreadSanitizer. Kernel services (locks, xenstore, grant table, block layer) were modelled. 17 test specs fail before and pass after: 15 for the 13 findings, two of them ThreadSanitizer runs, plus 2 that check the audit's own discarded drafts of `0008`. The models can be wrong, and the audit lists the model errors it found and fixed. Every commit builds with `-Wall -Wextra -Wno-unused-parameter -Werror` against the Qubes kernel configuration. All 13 fixes also apply cleanly to plain Linux `v6.18.65`.

On 12 December 2026, three of the fixes were also tested on bare-metal Qubes OS 4.3.2 with Xen 4.19.6: `0009`, `0010` and `0013`. The tests used throwaway guests and a mainline kernel, torvalds/linux `c7e6e95444f8`, before and after each patch. A backend that wrote state 5 and then 4 crashed the stock frontend with `kernel BUG at drivers/block/xen-blkfront.c:1903!` and a panic. With the patch the frontend kept running. The same crash reproduces on the kernel Qubes shipped then, `6.18.64-1.qubes.fc41`. For `0010`, a bogus response followed by state 4 crashed the stock kernel at line 1083, and the patched one kept the device disabled. `0013` needed a test module to drive the race, because no in-tree caller can trigger it. The stock kernel freed with the wrong order in 29 of 47 boots, and the patched one showed no errors. A normal-use regression run passed on both kernels. The records are in the [disk-driver proof](../../proofs/linux__xen-blk__e2e-2026-12-12/README.md) and the [discontig-frames proof](../../proofs/linux__xen-gntalloc-x86__e2e-2026-12-12/README.md).

No hardware test of the USB/IP DMA flag was done, and no real AER event was used.

### Fuzzing on the final tree

| Target | What the fuzzer controls | Runs |
|---|---|---|
| `usbip-stub-rx` | every byte the `sys-usb` stub reads, and completion order | 255,748 |
| `usbip-vhci` | replies, unlinks and connection loss seen by the qube using the device | 833,704 |
| `pciback-conf` | PCI config-space reads and writes | 641,753 |
| `netback-ctrl` | `xen-netback` control-ring requests | 3,905,404 |
| `netback-tx-slots` | `xen-netback` transmit-ring slots | 11,818,661 |
| `blkback-ring` | `xen-blkback` ring, indirect and discard requests | 775,988 |

Six libFuzzer targets ran 45 seconds each with a 512 MB memory limit, 18,231,258 runs in all, with 0 sanitizer findings on the final tree. On older commits, four of the six harnesses reproduced earlier findings, for example the `usbip` use-after-free and the unbounded `netback` control-ring loop, which shows that they reach the code. The transmit-ring and block-ring harnesses never found anything.

### Reproducing the disk-driver crash

This is how a maintainer can check `0009` on a real system. The bare-metal test above used the same two writes. Use throwaway qubes only, because the expected result before the fix is a kernel panic in the victim qube.

1. In dom0, attach a block device of qube `attacker` to qube `victim` (for example `qvm-block attach victim attacker:loop0` after `losetup` in `attacker`).
2. In `attacker`, as root, find the backend directory with `xenstore-ls backend/vbd`; call it `B` (`backend/vbd/<victim-domid>/<devid>`).
3. `xenstore-write B/state 5` (Closing), wait until the victim's frontend state is 6, then `xenstore-write B/state 4` (Connected).
4. Expected without `0009`: `kernel BUG at drivers/block/xen-blkfront.c` on the victim's console, and the victim dies. Expected with `0009`: nothing happens and the disk stays closed.

## Why it stays in this folder

Each item is one of four things. A backend qube can crash or hang the qube that chose to attach its disk or USB device, which is availability only. For the client items of `qvm-usb` only a source-bound model was shown, and any DMA effect would stay inside `sys-usb` behind VT-d or AMD-Vi. The PCI error path needs control of the kernel of `sys-net-dm` or `sys-usb-dm` plus a real PCIe AER hardware event. The rest are local or out-of-memory conditions inside one qube.

For `0001` to `0003`, the closest official bulletins are [QSB-042](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-042-2018.txt) for XSA-270 and [QSB-092](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-092-2023.txt) for XSA-432. In both, a client qube attacks the kernel of the qube that serves it. For the disk-driver crashes it is [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) for XSA-396, which included a backend-triggered `netfront` `BUG_ON`.

## Fix and upstream

The 13 patches are in [`patches/verified/post-saturation/p2-linux-618/`](../../patches/verified/post-saturation/p2-linux-618/), with checksums identical to the verified series. They apply to Qubes `kernel-6.18.65-1.qubes.fc41` on top of the 24 earlier verified kernel patches of this audit.

The disk-driver fixes went to xen-devel and linux-block on 12 December 2026, as the anonymous RFC "xen-blkfront: survive a misbehaving backend". `0013` went to the x86 and Xen maintainers the same day. Both RFCs link the proofs above. Nobody had replied to the disk-driver RFC by 21 December 2026, when the audit reported the two crashes to Qubes OS as [QubesOS/qubes-issues#11434][i11434] (`bug:low`). The audit closed it as not planned that day. Only the qube using the disk crashes, so the bug has no security impact under the Qubes OS threat model. The fix remains in the RFC. Linux v7.4 of 20 December fixes neither.

Part of the USB flag fixes `0001` and `0003` went to linux-usb as an anonymous RFC, [v1](https://lore.kernel.org/all/179702178325.2144882.12541772547559263173@proton.me/) on 11 December 2026 and [v2](https://lore.kernel.org/all/179705376184.2692759.3157093445238577862@proton.me/) on 12 December. Greg Kroah-Hartman declined the series because it has no sign-off from a known identity, so it won't be sent again.

`0006` is fixed upstream in 6.18.66 (`7620a997e4`). Four patches weren't sent, `0007`, `0008`, `0011` and `0012`. The [unsent-patches note](../../docs/not-sent-accounting-2026-12-12.md#3-a-linux-kernel-xen-drivers) gives the reason for each.

One gap is recorded for upstream and not patched: the 9p transport `net/9p/trans_xen.c` in 6.18.65 lacks two mainline fixes, `72cb9ee4f6d8` and `8fc518e489c1`. Qubes doesn't use 9pfs. [Advisory 39](39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md) has related earlier work.

## Code execution

A separate check asked whether any of these kernel bugs lets an attacker control a CPU instruction pointer across a Qubes boundary. None does, before or after the fixes: five whole kernel modules have no dynamic indirect calls, and the IOMMU contains the DMA of `sys-usb`. After the fixes, all 16 cases exit 0 with `PC_CONTROLLED = 0`.

<details>
<summary>Details of the code-execution check and how to reproduce it</summary>

`elf_cfg_check.py --assert-zero-indirect-calls` ran over 5 entire compiled kernel modules (`xen-netfront.ko`, `xen-blkfront.ko`, `vhci-hcd.ko`, `usbip-host.ko`, `xen-blkback.ko`, `442` functions in all), plus `usbip_pad_iso` and `usbip_recv_xbuff` in `usbip-core.ko`. It found `0` dynamic indirect calls and `0` dynamic indirect jumps. Three further proofs ([17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md) `M5`, [17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M8`, [17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) `M6`) show `0` function pointers in the `vhci_*` and `usbip_*` structs, `0` indirect calls on negative `xen-pciback` config offsets (`-0xff0`, `-0x1000`), and deterministic `ud2` traps on the `blkfront` and `v4l2loopback` `BUG_ON` checks. They also show that VT-d or AMD-Vi keeps the DMA of `sys-usb` in its sandbox, so `transfer_dma = 0` can't touch Xen, dom0 or other qubes. The post-fix runs covered `11329a` to `11329d`, `s3` and `p2`. The verdict classes are A1 and C.

The records: [the proof][pc-proof], its [JSON verdict][pc-verdict], the [matrix of all such proofs](../../verification/pc-control-proofs/README.md) (`M1` to `M12`), and the verbatim run in [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt). To reproduce from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-07-11329-linux-frontends-usbip/tests/run_test.py
```

</details>

<details>
<summary>Review records</summary>

Both reviews are complete. They covered models and source, not live tests. [`google/gemini-4-carbon`](../../verification/verified-patches/post-saturation/reviews/verify-carbon-p2.md) gave 13 of 13 PASS. It reproduced all 17 test specs on its own (fail before, pass after, pass on the `git am` result), added 3 edge-case tests that pass, and built the kernel strictly with 0 warnings. [`anthropic/claude-fable-5-2`](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p2-linux-618-review.md) (6 December 2026) gave 13 of 13 PASS. It found no regression for normal `qvm-usb` bulk, isochronous, interrupt or scatter-list transfers, no leak and no new lock-order problem. It re-ran the 17 specs (17 of 17), added four model tests of its own, agreed that nothing here belongs in folder `01`, and asked for wording corrections, which this page applies. The [ledger](../../verification/verified-patches/post-saturation/README.md) lists every step.

Review IDs `P2-01` to `P2-13` correspond in order to patches `0001` to `0013`. The table ranks them by importance.

The source-bound tests are on the lab host: `p2-linux/scripts/srcbound.py` with `tests/specs.json`.

</details>

[pc-proof]: ../../verification/pc-control-proofs/proofs/lane-07-11329-linux-frontends-usbip.md
[pc-verdict]: ../../verification/pc-control-proofs/verdicts/lane-07-11329-linux-frontends-usbip.json
[i11434]: https://github.com/QubesOS/qubes-issues/issues/11434

Models used: finding, patches and the end-to-end tests not recorded, patch review by Gemini 4 Carbon and Claude Fable 5.2, text by Claude Opus 5.5. The 21 December upstream state by Claude Opus 5.5, reviewed by GPT 6.3 Astra.
