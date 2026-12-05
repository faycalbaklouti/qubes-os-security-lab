# Cross-Family Kernel QA & Adversarial Verification (`gemini-4-carbon`): Lane P2 Linux 6.18.65 Findings (`P2-01`..`P2-13`)

- **Reviewer model:** `gemini/gemini-4-carbon`
- **Target directory (read-only):** `/srv/qubes-lab/runs/post-sat-20261204/p2-linux/`
- **Verification workspace:** `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p2/`
- **Baseline commit verified:** `21155a585d04548d8917b4c5cbaee3d17321c887` (`post-sat-baseline`, unified `verified/linux-kernel` + `saturation/s3-linux-kernel` stack, tree `d33b9664b8de7c614808afeac9db57029e1137e4`)
- **Patched tip verified:** `80b953ee4c9a943baf887f2319d2c884e6a7cd07` (reproduced identically via `git am --whitespace=error` of `0001..0013*.patch` as tree `55840c6c94b512ae2376251e289fd82c82ca3831`)

---

## Executive Verdict

1. **Source & Patch Correctness (`13 / 13` PASS, no `patches-fixed/` replacements required):**
   Every one of `P2-01`..`P2-13` is a genuine, reproducible kernel bug in Linux 6.18.65 (`21155a585d04`), and all 13 patches (`0001..0013*.patch`) are minimal, accurate, regression-free, and free of lock-ordering, refcounting, lifetime, or error-unwinding defects.
2. **Patch Application, Strict Kbuild & Sanitizer Verification (`PASS`):**
   - `sha256sum -c SHA256SUMS.txt`: `13 / 13` OK.
   - `git am --whitespace=error` onto `21155a585d04`: `13 / 13` applied cleanly; resulting git tree (`55840c6c94b512ae2376251e289fd82c82ca3831`) is bit-for-bit identical to `fix/post-sat-hardening`.
   - `patch -p1 -F0 --dry-run`: `13 / 13` applied with `fuzz_or_offset=0`.
   - Strict Kbuild (`make -j2`, `KCFLAGS="-Wall -Wextra -Wno-unused-parameter -Werror"` against official Qubes `6.18.65-1.qubes.fc41` `.config`): `QA_KBUILD_EXIT=0` with zero warnings across `xen-blkfront.o`, `xen-netfront.o`, `mmu_pv.o`, `drivers/usb/usbip/*.ko`, `drivers/xen/xen-pciback/xen-pciback.ko`, and `drivers/xen/*.ko`.
   - Independent execution of all 17 P2 ASan/UBSan/TSan test specs (`PRE -> POST -> AM_TIP`): `17 / 17` reproduced `PRE != 0` and passed `POST = 0` and `AM_TIP = 0` with zero sanitizer warnings.
   - 3 additional cross-family QA tests (`qa-extra-01`, `qa-extra-06`, `qa-extra-09-10`) testing edge cases not covered by P2's own harnesses (all 17 `URB_*` wire flags across all transfer types, `gntdev` `11331c` `reapable_maps` + `vma_open`/`vma_close` under `copy_to_user` `-EFAULT`, and `xen-blkfront` `blkfront_resume()` / capacity resize / transient setup retry): `3 / 3` PASS.
3. **Qubes OS 4.3.2 Threat-Model Placement (`0 / 13` QSB, `13 / 13` Non-QSB):**
   All 13 findings belong in **`02-outside-threat-model-worth-fixing`** (0 in `01-in-qubes-threat-model-qsb`). None has live Qubes OS 4.3.2 reproduction (all are source-bound sanitizer results), and even architecturally under Qubes OS 4.3.2 defaults each requires non-default explicit device attachment (`qvm-usb` / `qvm-block`), produces reverse `backend -> client` availability-only DoS (`BUG_ON` / hung task), requires unassisted hardware PCIe AER events on non-default PV PCI passthrough, or requires local/allocation-failure conditions. Lane P2's `report.md` already placed all 13 in `02-outside-threat-model-worth-fixing` with disciplined, non-inflated claims.

---

## Summary Table (`P2-01`..`P2-13`)

| ID | Patch | Subsystem | Bug Confirmed? | Patch Clean? | Pre -> Post -> Tip | Qubes 4.3.2 Placement | Key Reason for Non-QSB Placement |
|---|---|---|---|---|---|---|---|
| `P2-01` | `0001` | `usbip` (`stub_rx`, `usbip_common`) | Yes | Yes | `1 -> 0 -> 0` | `02-outside-threat-model-worth-fixing` | Source-bound only (no hardware test); `qvm-usb` requires explicit non-default user/admin attachment |
| `P2-02` | `0002` | `usbip` (`stub_rx`) | Yes | Yes | `1/66 -> 0 -> 0` | `02-outside-threat-model-worth-fixing` | Source-bound only; `qvm-usb` non-default attachment; 4-byte `num_urbs` read race |
| `P2-03` | `0003` | `usbip` (`stub_rx`) | Yes | Yes | `1 -> 0 -> 0` | `02-outside-threat-model-worth-fixing` | Source-bound only; `qvm-usb` non-default; x86 HCDs have `sg_tablesize = ~0` (`WARN` / ctrl-SG DMA 0) |
| `P2-04` | `0004` | `usbip` (`stub_rx`) | Yes | Yes | `1 -> 0 -> 0` | `02-outside-threat-model-worth-fixing` | Allocation-failure error path only + non-default `qvm-usb` |
| `P2-05` | `0005` | `usbip` (`vhci_hcd`) | Yes | Yes | `1 -> 0 -> 0` | `02-outside-threat-model-worth-fixing` | Reverse `sys-usb -> client` availability hang (`usb_kill_urb`) + non-default `qvm-usb` |
| `P2-06` | `0006` | `xen/gntdev` (`S3-06`) | Yes | Yes | `1 -> 0 -> 0` | `02-outside-threat-model-worth-fixing` | Intra-VM local lock-order deadlock requiring `/dev/xen/gntdev` access |
| `P2-07` | `0007` | `xen-pciback` (`pci_stub.c`) | Yes | Yes | `1 -> 0 -> 0` | `02-outside-threat-model-worth-fixing` | Requires `dom0` PCI bind racing an active hardware AER wait on non-default PV PCI frontend |
| `P2-08` | `0008` | `xen-pciback` (`pci_stub.c`, `xenbus.c`) | Yes | Yes | `1/66 -> 0 -> 0` | `02-outside-threat-model-worth-fixing` | Requires real hardware PCIe AER event + PV `pcifront` (default Qubes 4.3.2 PCI qubes are HVM); source-bound |
| `P2-09` | `0009` | `xen-blkfront` | Yes | Yes | `1 -> 0 -> 0` | `02-outside-threat-model-worth-fixing` | Reverse `backend -> client` availability-only DoS (`BUG_ON(info->nr_rings)`); source-bound |
| `P2-10` | `0010` | `xen-blkfront` | Yes | Yes | `1 -> 0 -> 0` | `02-outside-threat-model-worth-fixing` | Reverse `backend -> client` availability-only DoS (`BUG_ON(info->gd != NULL)`); source-bound |
| `P2-11` | `0011` | `xen-blkfront` | Yes | Yes | `1 -> 0 -> 0` | `02-outside-threat-model-worth-fixing` | Frontend-local resource exhaustion during multiqueue setup; not backend-triggerable |
| `P2-12` | `0012` | `xen-netfront` | Yes | Yes | `1 -> 0 -> 0` | `02-outside-threat-model-worth-fixing` | Frontend-local resource exhaustion during multiqueue setup; not backend-triggerable |
| `P2-13` | `0013` | `arch/x86/xen/mmu_pv.c` | Yes | Yes | `1 -> 0 -> 0` | `02-outside-threat-model-worth-fixing` | PV-only (`dom0`) internal driver race between two >2 MiB contiguous DMA allocations |

---

## Task 1: Deep Source-Level & Invariant Verification (`P2-01`..`P2-13`)

### 1.1 `P2-01` (`0001-usbip-never-take-URB_NO_TRANSFER_DMA_MAP-or-URB_FREE.patch`)

**End-to-end call chain verified in Linux 6.18.65 (`21155a585d04`):**
1. `stub_rx_pdu()` (`drivers/usb/usbip/stub_rx.c:673`) reads a 48-byte `usbip_header` and calls `stub_recv_cmd_submit()`.
2. `get_pipe()` (`stub_rx.c:357`) validates `epnum` (`0..15`), `ep`, and ISO packet count (`0..1024`), returning a valid pipe.
3. `stub_recv_cmd_submit()` allocates `priv->urbs[i]` via `usb_alloc_urb()` (`drivers/usb/core/urb.c:71`), which zeroes the URB via `usb_init_urb()`, leaving `urb->transfer_dma == 0` and `urb->sgt == NULL`.
4. `usbip_pack_pdu(pdu, urb, USBIP_CMD_SUBMIT, 0)` -> `usbip_pack_cmd_submit()` (`drivers/usb/usbip/usbip_common.c:450`) previously assigned `urb->transfer_flags = usbip_to_urb(spdu->transfer_flags)` with no filtering (`tweak_transfer_flags()` was only called in the `pack == 1` client TX branch at line 444).
5. `masking_bogus_flags()` (`stub_rx.c:453`) explicitly kept `URB_NO_TRANSFER_DMA_MAP` and `URB_FREE_BUFFER` in `allowed = (URB_NO_TRANSFER_DMA_MAP | URB_NO_INTERRUPT | URB_DIR_MASK | URB_FREE_BUFFER)`.
6. `usb_submit_urb()` (`drivers/usb/core/urb.c:426,513`) also preserves `URB_NO_TRANSFER_DMA_MAP` and `URB_FREE_BUFFER`, calling `usb_hcd_submit_urb()` -> `map_urb_for_dma()` -> `usb_hcd_map_urb_for_dma()` (`drivers/usb/core/hcd.c:1434`):
   ```c
   if (urb->transfer_flags & URB_NO_TRANSFER_DMA_MAP) {
       if (!urb->sgt)
           return 0;
   ```
   Because `urb->sgt == NULL`, `usb_hcd_map_urb_for_dma()` returns `0` without mapping `urb->transfer_buffer` or `urb->sg` (`urb->num_mapped_sgs` stays `0`, `URB_DMA_MAP_*` stays unset, `urb->transfer_dma` stays `0`).
7. `xhci_urb_enqueue()` (`drivers/usb/host/xhci.c:1629`) dispatches to:
   - `xhci_queue_bulk_tx()` (`xhci-ring.c:3694-3703`): even if `urb->num_sgs > 0`, `num_mapped_sgs == 0` or without SG `addr = (u64)urb->transfer_dma` (`0`).
   - `xhci_queue_ctrl_tx()` (`xhci-ring.c:3928-3935`): `xhci_urb_suitable_for_idt()` checks `!(urb->transfer_flags & URB_NO_TRANSFER_DMA_MAP)`, so IDT is bypassed and `addr = (u64)urb->transfer_dma` (`0`).
   - `xhci_queue_isoc_tx()` (`xhci-ring.c:4163,4176`): `addr = 0 + urb->iso_frame_desc[i].offset`.

**Exhaustive check of all 17 `URB_*` bits in `include/linux/usb.h:1395-1416` & `flag_map[17]` (`usbip_common.c:387-405`):**
- `URB_SHORT_NOT_OK (0x0001)`: caller request policy (non-ISO IN only); properly gated in `masking_bogus_flags()`.
- `URB_ISO_ASAP (0x0002)`: caller ISO scheduling policy (ISO only); properly gated in `masking_bogus_flags()`.
- `URB_NO_TRANSFER_DMA_MAP (0x0004)`: caller buffer DMA ownership flag; stripped by `0001` in both `usbip_pack_cmd_submit()` and `masking_bogus_flags()`.
- `URB_ZERO_PACKET (0x0040)`: caller bulk OUT short-packet termination flag; properly gated in `masking_bogus_flags()`.
- `URB_NO_INTERRUPT (0x0080)`: caller interrupt coalescing hint; safe.
- `URB_FREE_BUFFER (0x0100)`: caller `urb_destroy()` `kfree(urb->transfer_buffer)` ownership flag; stripped by `0001` in both `usbip_pack_cmd_submit()` (which also protects `vudc_rx.c` and pre-`masking_bogus_flags()` `err_urb` unwinding) and `masking_bogus_flags()`.
- `URB_DIR_IN (0x0200)` / `URB_DIR_OUT (0)` / `URB_DIR_MASK`: unconditionally recomputed from endpoint/setup direction in `usb_submit_urb()` (`urb.c:426-430`); `usbip_recv_xbuff()` and `stub_tx.c` inspect `urb->pipe` rather than `URB_DIR_MASK`.
- Internal HCD flags (`URB_DMA_MAP_SINGLE (0x00010000)`, `URB_DMA_MAP_PAGE (0x00020000)`, `URB_DMA_MAP_SG (0x00040000)`, `URB_MAP_LOCAL (0x00080000)`, `URB_SETUP_MAP_SINGLE (0x00100000)`, `URB_SETUP_MAP_LOCAL (0x00200000)`, `URB_DMA_SG_COMBINED (0x00400000)`, `URB_ALIGNED_TEMP_BUFFER (0x00800000)`):
  - `USBIP_URB_DMA_MAP_SG` is read from `pdu->u.cmd_submit.transfer_flags` before `usbip_pack_pdu()` to select `sgl_alloc()`.
  - All 8 internal flags (`0x00010000..0x00800000`) are stripped by `masking_bogus_flags()` (`urb->transfer_flags &= allowed`), and `usb_submit_urb()` (`urb.c:426-429`) also clears `0x00010000..0x00400000`. Note: `urb.c:426` does not list `URB_ALIGNED_TEMP_BUFFER` (used only by non-x86 `dwc2`/`chipidea`/`musb`/`octeon` HCDs), so we verified all 4 early-return guards in `masking_bogus_flags()` (`stub_rx.c:428-445`): in every case where `masking_bogus_flags()` returns early (`!urb`, `dev->state < USB_STATE_UNAUTHENTICATED`, `!ep`, control `!setup`), `usb_submit_urb()` (`urb.c:377-409`) also returns `-EINVAL`/`-ENODEV`/`-ENOENT`/`-ENOEXEC` before `usb_hcd_submit_urb()` is ever reached.

**Preservation of legitimate `qvm-usb` transfers:**
`vhci_hcd` already strips `URB_NO_TRANSFER_DMA_MAP` before transmission via `tweak_transfer_flags()` (`usbip_common.c:344`), and `URB_FREE_BUFFER` only governs how the submitting side frees its own local buffer (`stub` manages its own `buffer`/`sgl` in `stub_free_priv_and_urb()`). Verified across Control, Bulk, SG Bulk, Isochronous, and tweaked requests in `qa-extra-01`.

### 1.2 `P2-02`..`P2-05` (`0002`..`0005` in `drivers/usb/usbip/`)

- **`P2-02` (`0002` — `stub_rx.c` loop bound `num_urbs`):**
  Once `usb_submit_urb()` submits the last URB (or `stub_complete()` is called synchronously for `is_tweaked`), `stub_complete()` moves `priv` to `sdev->priv_tx` and wakes `stub_tx`, which sends `RET_SUBMIT` and frees `priv` via `kmem_cache_free(stub_priv_cache, priv)`. Evaluating `i < priv->num_urbs` on loop exit read freed `stub_priv` (and any non-1 value in freed/reused memory would dereference `priv->urbs[1]`). Replacing `priv->num_urbs` with stack-local `num_urbs` eliminates the race with zero behavioral change. On the `ret != 0` error branch of `usb_submit_urb()`, HCD never took ownership so `stub_complete()` never ran and `priv` remains valid on `priv_init`.
- **`P2-03` (`0003` — `stub_rx.c` negative length & control/iso SG rejection + `__GFP_NOWARN`):**
  - `pdu->u.cmd_submit.transfer_buffer_length` is `__s32`; rejecting `< 0` and `(use_sg && !usb_pipebulk(pipe) && !usb_pipeint(pipe))` happens *before* `stub_priv_alloc()`, so early `return` after `usbip_event_add(ud, SDEV_EVENT_ERROR_TCP)` leaks nothing.
  - Verified in `lib/scatterlist.c:589-632` (`sgl_alloc_order()`): `gfp & ~GFP_DMA` preserves `__GFP_NOWARN` into both `kmalloc_array(nalloc, ...)` (when `nalloc * 32 > KMALLOC_MAX_SIZE`, e.g. `buf_len = 0x7fffffff`) and `alloc_pages()`, suppressing page-allocator `WARN_ON_ONCE(order > MAX_PAGE_ORDER)` cleanly.
- **`P2-04` (`0004` — `stub_rx.c` `err_urb` / `err_urbs` cleanup):**
  - `stub_rx` runs in a single kthread and `stub_device_cleanup_urbs()` runs only after `kthread_stop_put(ud->tcp_rx)`.
  - Initializing `i = 0`, allocating `priv->urbs` with `kcalloc`, setting `priv->num_urbs = num_urbs` only after `priv->urbs` succeeds, freeing `priv->urbs[0..i-1]` in `err_urb` (safe because `0001` already stripped `URB_FREE_BUFFER` in `usbip_pack_pdu()`), and resetting `priv->urbs = NULL` and `priv->num_urbs = 0` ensures `stub_device_cleanup_urbs()` and `stub_free_priv_and_urb()` neither touch freed `urbs` nor leak `priv` (fixing the pre-existing `if (!urb) return;` leak in `stub_free_priv_and_urb()`).
- **`P2-05` (`0005` — `vhci_hcd.c` `vhci_giveback_unlinked_urbs()`):**
  - Verified interaction with `e6570ba66` (`vdev->tx_priv` / `finish_priv_tx()`): `vhci_shutdown_connection()` stops `tcp_rx` and `tcp_tx` *before* clearing `vdev->ud.tcp_socket = NULL` and calling `vhci_device_unlink_cleanup()`. Thus `vdev->tx_priv` is guaranteed `NULL` and every queued `vhci_priv` is on `vdev->priv_tx` or `vdev->priv_rx`.
  - Lock hierarchy (`spin_lock_irqsave(&vhci->lock, flags)` -> `spin_lock(&vdev->priv_lock)`) matches `vhci_urb_enqueue()`, `vhci_urb_dequeue()`, and `vhci_cleanup_unlink_list()`.
  - `list_del(&priv->list)`, `kfree(priv)`, `urb->hcpriv = NULL`, and `usb_hcd_unlink_urb_from_ep(hcd, urb)` occur atomically under both locks; both locks are dropped across `usb_hcd_giveback_urb()` (which delivers `urb->unlinked` to the completion handler) followed by `goto restart`, preventing any race with concurrent `vhci_urb_dequeue()` calls from client drivers.
  - *Informational upstream note (not a regression in `0005`):* Upstream `vhci_tx.c:106` sets `urb->transfer_flags |= URB_DMA_MAP_SG` on SG URBs and only clears it in `vhci_recv_ret_submit()` (omitting it in `vhci_recv_ret_unlink()`, `vhci_cleanup_unlink_list()`, `vhci_urb_dequeue()`, and `vhci_giveback_unlinked_urbs()` on `priv_rx`). On Qubes x86 (`dma-direct` on virtual `platform_device`), `dma_unmap_sg` is a benign no-op unless `CONFIG_DMA_API_DEBUG=y`.

### 1.3 `P2-06` (`0006-xen-gntdev-do-not-hold-priv-lock-across-copy_to_user.patch` — `S3-06` Rebase)

Verified every invariant introduced by `5be68f64d` (`11331c` in earlier lab tracking) in `drivers/xen/gntdev.c`:
1. **Lock ordering (`mmap_lock -> priv->lock`):** `gntdev_mmap()` holds `mmap_lock` (write) and takes `priv->lock`. Dropping `priv->lock` before `copy_to_user()` in `gntdev_ioctl_map_grant_ref()` eliminates the last site in `gntdev.c` where a user memory access fault (`mmap_read_lock`) could occur under `priv->lock`.
2. **Concurrent lookup & `reapable_maps` pinning:** Once `priv->lock` is released before `copy_to_user()`, another thread sharing the `gntdev` fd may `mmap()` the new `op.index` (`map->vma_count = 1`, `refcount_inc(&map->users)`) or unmap it via `IOCTL_GNTDEV_UNMAP_GRANT_REF`. On `-EFAULT`, `0006` re-acquires `priv->lock`, looks up `map = gntdev_find_map_index(priv, op.index >> PAGE_SHIFT, op.count)` (`gntdev-dmabuf.c` never inserts into `priv->maps`), unlinks `map->next`, and if `map->vma_count > 0` calls `gntdev_add_reapable_map(priv, map)` — matching `gntdev_ioctl_unmap_grant_ref()` (`gntdev.c:846-849`) identically.
3. **`live_grants` and `unmap_data` lifetime:** `gntdev_put_map(priv, map)` runs outside `priv->lock` (handling `map == NULL` safely if another thread already unmapped it). If a VMA was created concurrently, `map` stays alive (`users >= 1`) with its `reapable_maps` range pinned and `live_grants` / `unmap_data` intact until the final `gntdev_vma_close()`. Proven end-to-end in `qa-extra-06`.

### 1.4 `P2-07` & `P2-08` (`0007` & `0008` in `drivers/xen/xen-pciback/`)

- **`P2-07` (`0007` — static `DECLARE_WAIT_QUEUE_HEAD(xen_pcibk_aer_wait_queue)`):**
  Fixes both the uninitialized-queue hazard (if `xen_pcibk_disconnect()` wakes `xen_pcibk_aer_wait_queue` before any PCI device is bound to `pciback`, caught by P2 in `p2-draft-aer-v1`) and the list-head overwrite when a second PCI device is bound to `pciback` while `common_process()` is sleeping on `xen_pcibk_aer_wait_queue`.
- **`P2-08` (`0008` — `pdev->aer_lock` protecting `sh_info` and `evtchn_irq` across AER and disconnect):**
  - **Lock hierarchy audit (no deadlock / no sleep-in-atomic):**
    - Sleeping locks (`pcistub_sem`, `pdev->dev_lock`, and `vpci_dev->lock` / `passthrough_dev->lock` inside `xen_pcibk_get_pcifront_dev()`) are strictly outer to `pdev->aer_lock`.
    - `wake_up(&xen_pcibk_aer_wait_queue)` in `xen_pcibk_disconnect()` is called *after* `spin_unlock(&pdev->aer_lock)`.
    - In `wait_event_timeout(xen_pcibk_aer_wait_queue, pcistub_aer_done(pdev, sh_info), 300*HZ)`, `pcistub_aer_done()` is evaluated only in process context outside `wq_head.lock` (`autoremove_wake_function` does not evaluate the wait condition).
    - `xen_pcibk_handle_event()` (hardirq/evtchn handler in `pciback_ops.c`) is untouched and never acquires `pdev->aer_lock`, so plain `spin_lock(&pdev->aer_lock)` in process context cannot deadlock against an interrupt on the same CPU.
    - Verified in `drivers/xen/events/events_base.c:578,749` that both `notify_remote_via_irq()` and `xen_irq_lateeoi()` (called inside `pdev->aer_lock`) are purely atomic (RCU + `spin_lock_irqsave(&eoi->eoi_list_lock)`) and safely no-op if `irq == INVALID_EVTCHN_IRQ (-1)`.
  - **Teardown & `p2-draft-aer-v1`/`v2` lessons verified:**
    - `xen_pcibk_disconnect()` calls synchronous `disable_irq(pdev->evtchn_irq)` and `flush_work(&pdev->op_work)` before clearing `pdev->evtchn_irq` and `pdev->sh_info` under `pdev->aer_lock`, waking `xen_pcibk_aer_wait_queue`, and only then unbinding the IRQ and calling `xenbus_unmap_ring_vfree(pdev->xdev, sh_info)`.
    - `free_pdev()` cannot `kfree(pdev)` while `common_process()` is running because `common_process()`'s callers hold `down_write(&pcistub_sem)` and `free_pdev()` -> `xen_pcibk_release_devices()` -> `pcistub_put_pci_dev()` blocks on `down_write(&pcistub_sem)` (`pci_stub.c:303`) before `kfree(pdev)`.
    - After `wait_event_timeout()`, `common_process()` unconditionally clears `_PCIB_op_pending` and runs `if (!test_bit(_PDEVF_op_active, &pdev->flags)) xen_pcibk_lateeoi(pdev, 0)` *before* checking `if (pdev->sh_info != sh_info) return PCI_ERS_RESULT_NONE;`, preventing both stale `_PCIB_op_pending` on timeout and stale `_EOI_pending` when the frontend acked and immediately disconnected (`p2-draft-aer-v2` lesson).

### 1.5 `P2-09`..`P2-12` (`0009`..`0012` in `xen-blkfront.c` & `xen-netfront.c`)

- **`P2-09` (`0009` — `if (info->nr_rings) return -EBUSY;` in `talk_to_blkback()`):**
  - Prevents a block backend that transitions `Closing/Closed -> Connected` from driving `blkback_changed()` into `talk_to_blkback()` -> `negotiate_mq()` -> `BUG_ON(info->nr_rings)` while `info` still holds its rings prior to `blkfront_remove()`.
  - Verified zero regression on all normal paths (`qa-extra-09-10`):
    - Initial `qvm-block attach`: `info` is `kzalloc`'d with `info->nr_rings == 0`.
    - Earlier failed `talk_to_blkback()`: `destroy_blkring` calls `blkif_free(info, 0)` which resets `info->nr_rings = 0` (`xen-blkfront.c:1345`).
    - Normal suspend/resume (`blkfront_resume()`): calls `blkif_free()` (`info->nr_rings = 0`) at line 2162 immediately before `talk_to_blkback()` at line 2164.
    - Online capacity resize (`Connected -> Connected`): `dev->state == XenbusStateConnected`, so `blkback_changed()` skips `talk_to_blkback()` and calls `blkfront_connect()` directly.
- **`P2-10` (`0010` — `case BLKIF_STATE_ERROR: return;` in `blkfront_connect()`):**
  - Prevents a backend that triggered `BLKIF_STATE_ERROR` via a malformed ring response from writing `XenbusStateConnected` again and falling through `blkfront_connect()` into `blkfront_setup_indirect()` / `xlvbd_alloc_gendisk()` (`BUG_ON(info->gd != NULL)`). Normal `qvm-block detach` (`blkfront_closing()` -> `blkfront_remove()`) remains unaffected.
- **`P2-11` & `P2-12` (`0011` & `0012` — `INVALID_GRANT_REF` initialization in `negotiate_mq()` and `xennet_init_queue()`):**
  - Both drivers allocate multiqueue ring/queue arrays zeroed (`ring_ref == 0 == GNTTAB_RESERVED_CONSOLE`), and on partial setup failure (`setup_blkring()` / `setup_netfront()` failing at queue `k < num_queues - 1`) tear down *all* allocated queues (`0 .. num_queues - 1`), calling `gnttab_end_foreign_access(0, NULL)` (`blkfront`) or `gnttab_end_foreign_access(0, virt_to_page(NULL))` (`netfront`) on untouched queues. Initializing `ring_ref[]` / `tx_ring_ref` / `rx_ring_ref` to `INVALID_GRANT_REF` (`(grant_ref_t)-1`) at allocation time completely fixes both error paths without affecting normal setup or resume.

### 1.6 `P2-13` (`0013-x86-xen-free-the-unused-discontig-frames-array-with-.patch`)

In `arch/x86/xen/mmu_pv.c:130-156` (`alloc_discontig_frames(unsigned int order)`):
- `new_array` is allocated with `__get_free_pages(GFP_KERNEL, order - MIN_CONTIG_ORDER)`.
- Before `0013`, `old_order` was unconditionally set to `discontig_frames_order`; when a concurrent caller with a larger order won the race (`else` branch: `old_array = new_array;`), `free_pages((unsigned long)old_array, old_order - MIN_CONTIG_ORDER)` freed `new_array` with the winner's larger order, corrupting the page allocator.
- Setting `old_order = order;` in the `else` branch matches the exact allocation order `order - MIN_CONTIG_ORDER`.

---

## Task 2: Independent `git am`, Strict Kbuild & Sanitizer Verification

All commands were executed strictly inside `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p2/` (`<= -j2`, `< 1 GiB` RAM); `diff -u logs/p2-stat-before.txt logs/p2-stat-after.txt` confirmed zero modifications to `/srv/qubes-lab/runs/post-sat-20261204/p2-linux/`.

### 2.1 Patch Integrity, `git am --whitespace=error` & `checkpatch.pl` (`logs/qa-git-am-checkpatch.log`)
- `sha256sum -c SHA256SUMS.txt`: `0001..0013` all `OK`.
- `git am --whitespace=error` on `21155a585d04548d8917b4c5cbaee3d17321c887`: all 13 applied cleanly; `HEAD^{tree}` = `55840c6c94b512ae2376251e289fd82c82ca3831` == `80b953ee4c9a943baf887f2319d2c884e6a7cd07^{tree}` (`TREE_MATCH=IDENTICAL`).
- `patch -p1 -F0 --dry-run`: `0001..0013` all applied sequentially with `fuzz_or_offset=0`.
- `scripts/checkpatch.pl --no-tree --terse`: zero code/formatting issues across all 13 patches (only the expected workspace commit-policy notices: `Co-authored-by` and omitted `Signed-off-by`).

### 2.2 Independent Strict Kbuild (`logs/qa-kbuild.log`)
Built at the `git am` tip (`tree 55840c6c94b512ae2376251e289fd82c82ca3831`) against Qubes `.config` (`sha256: 817215d62446617f5d2942bb9ebf4f31dbb71b9788f6588124eb762b962a4e2d`) with `make -j2 KCFLAGS="-Wall -Wextra -Wno-unused-parameter -Werror"`:
- `drivers/block/xen-blkfront.o` (`dd9eb334dc6d809d6e013ded177c2ec92cd313f93ef235ba78fe1cbff1984f9f`)
- `drivers/net/xen-netfront.o` (`56901796de470a481090a96c11c302bb8d49b41b66706bafaadd4f80effbb1f3`)
- `arch/x86/xen/mmu_pv.o` (`552a943a29ebe9b5e370bcbaaaa4c0eb4622175f54f38914ff26735af8e0fca8`)
- `M=drivers/usb/usbip`: `usbip-core.ko`, `usbip-host.ko`, `usbip-vudc.ko`, `vhci-hcd.ko`
- `M=drivers/xen/xen-pciback`: `xen-pciback.ko`
- `M=drivers/xen`: `xen-gntdev.ko`, `xen-gntalloc.ko`, `xen-privcmd.ko`, `xen-evtchn.ko`, `xen-front-pgdir-shbuf.ko`, `xen-scsiback.ko`, `xen-acpi-processor.ko`, `xenfs.ko`
- Result: `QA_KBUILD_EXIT=0` (zero warnings, zero errors).

### 2.3 Independent Execution of ASan/UBSan/TSan Harnesses (`logs/qa-harnesses-summary.log` & `logs/qa-extra-tests.log`)
- **All 17 P2 specs (`PRE -> POST -> AM_TIP`):**
  - `p2-01-usbip-stub-dma-flag`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-02-usbip-stub-submit-uaf`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-02-tsan-usbip-stub-rx-tx-hcd` (TSan, 3 threads, 2000 rounds): `PRE=66 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-03-usbip-stub-sg-len`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-04-usbip-stub-alloc-fail`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-05-usbip-vhci-unlink-unsent`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-06-gntdev-map-ioctl-deadlock`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-07-pciback-aer-waitqueue-reinit`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-08-pciback-aer-disconnect`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-08-tsan-pciback-aer-disconnect` (TSan, 3 threads, 2000 rounds): `PRE=66 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `qa-p2-08-draft-without-waitqueue-fix`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `qa-p2-08-v2-stale-eoi`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-09-blkfront-closed-device-reconnect`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-10-blkfront-error-state-connect`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-11-blkfront-ring-ref-zero`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-12-netfront-ring-ref-zero`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
  - `p2-13-xen-discontig-free-order`: `PRE=1 -> POST=0 -> AM_TIP=0` (`PASS`)
- **3 Independent Cross-Family QA Harnesses (`scripts/qa_extra_tests.py`):**
  - `qa-extra-01`: All 17 `USBIP_URB_*` wire flags (`0xffffffff`) across Control IN, Bulk OUT (`URB_ZERO_PACKET`), Bulk IN SG (`URB_DMA_MAP_SG` + `URB_SHORT_NOT_OK`), Isochronous IN (`URB_ISO_ASAP`), and tweaked `SET_INTERFACE` -> `PASS`.
  - `qa-extra-06`: Concurrent `mmap` (`vma_count = 1`, `live_grants = 2`) during `copy_to_user` `-EFAULT` -> `reapable_maps` index-pinning (`index 2` assigned to next map) + `gntdev_vma_open`/`gntdev_vma_close` + `unmap_data` async unmap + index `0` reuse -> `PASS`.
  - `qa-extra-09-10`: `xen-blkfront` 2-queue transient `talk_to_blkback` failure & retry -> online capacity resize (`Connected -> Connected`) -> `blkfront_resume()` suspend/resume -> hostile `Closing -> Connected` rejection -> `blkfront_remove()` -> `PASS`.

---

## Task 3: Qubes OS 4.3.2 Threat-Model & QSB Placement Evaluation

Strictly applying Qubes OS 4.3.2 default architecture and the workspace QSB / claim bar:

1. **Evidence-Tier Bar (applies to all `P2-01`..`P2-13`):**
   None of the 13 findings has been executed on the live Qubes OS 4.3.2 system; all 13 are currently proven via source-bound user-space harnesses. None may be published in `01-in-qubes-threat-model-qsb` without end-to-end live verification of real security impact in a common Qubes OS 4.3.2 configuration.
2. **`P2-01`..`P2-05` (`usbip`):**
   - In Qubes OS 4.3.2 defaults, no USB device is attached to any client qube; `qvm-usb attach` requires explicit user/admin action.
   - Even when `qvm-usb` is explicitly attached, `sys-usb` runs in HVM mode behind VT-d/AMD-Vi IOMMU (isolating `dom0` and all other qubes; bus address `0` is GPA `0` inside `sys-usb` itself, and on `IN` transfers `stub_tx` returns `urb->transfer_buffer`, not GPA `0`). `P2-01` is the strongest defense-in-depth fix in the `usbip` group because `client -> sys-usb` is an untrusted-to-service-VM interface whenever `qvm-usb` is used, but without non-default `qvm-usb` attachment and live hardware demonstration of `sys-usb` compromise, it belongs in `02-outside-threat-model-worth-fixing`.
   - `P2-05` is reverse `sys-usb -> client` availability-only (`usb_kill_urb` hang on disconnect), and `P2-04` is OOM-only.
3. **`P2-06` (`xen/gntdev` `S3-06`):**
   - Purely local intra-VM lock-order deadlock requiring `/dev/xen/gntdev` access inside the same VM (`02-outside-threat-model-worth-fixing`).
4. **`P2-07` & `P2-08` (`xen-pciback` AER):**
   - In Qubes OS 4.3.2 defaults, PCI passthrough qubes (`sys-net`, `sys-usb`) run in `virt_mode = hvm`, whereas `xen-pcifront` PV AER recovery (`_XEN_PCIB_AERHANDLER`) is PV-only (`!xen_pv_domain()` returns `-ENODEV` in `pcifront_init`), and triggering `common_process()` additionally requires a real hardware PCIe Root Port AER event (`02-outside-threat-model-worth-fixing`).
5. **`P2-09` & `P2-10` (`xen-blkfront` backend reconnect / error-state `BUG_ON`s):**
   - Reverse `backend -> client` availability-only DoS (`sys-usb` or another block-serving qube panicking the client qube that attached its block device via deterministic `BUG_ON()` with `CONFIG_PANIC_ON_OOPS=y`, with no code execution or cross-VM memory disclosure). Under Qubes security policy, availability-only DoS of a client qube by a backend qube whose virtual disk it attached is non-QSB (`02-outside-threat-model-worth-fixing`), while still being a clean, worthwhile upstream Linux fix.
6. **`P2-11`..`P2-13` (`xen-blkfront`/`xen-netfront` `INVALID_GRANT_REF` init & `mmu_pv.c` `alloc_discontig_frames`):**
   - `P2-11` and `P2-12` require frontend-internal resource exhaustion during multiqueue setup (not triggerable by the backend), and `P2-13` is an internal `dom0` PV race between concurrent >2 MiB DMA allocations (`02-outside-threat-model-worth-fixing`).
