> **Published copy.** Copied on 7 December 2026 from the lab run directory `verify-fable-p2/review.md` (SHA-256 `5ed69da3ed640b55eec86c6c7f6acf57ebf851d0d93e4f5004c2bdef39886679`). Only these changes were made: public lab IP addresses and cloud instance IDs were replaced by placeholders, and links to files outside this repository were turned into plain text or re-pointed to the same file in this repository. Paths under `/srv/qubes-lab/` name lab directories that are not published.

# Independent review of the 13 Linux 6.18.65 patches in `p2-linux-618`

| | |
|---|---|
| Reviewer | `anthropic/claude-fable-5-2` (run `verify-fable-p2`) |
| Date | 2026-12-06 (UTC) |
| Reviewed | The 13 published patches `0001`..`0013` in `/srv/qubes-lab/tracker/patches/verified/post-saturation/p2-linux-618/`. All 13 match `SHA256SUMS.txt`, are byte-identical to the lane's `patches/` and have the same patch-id as the 13 lane commits `c590ac6bca17`..`80b953ee4c9a`. |
| Tree they were read against | Lane repository `/srv/qubes-lab/runs/post-sat-20261204/p2-linux/src`. Base `21155a585d04` (tree `d33b9664b8de`), tip `80b953ee4c9a` (tree `55840c6c94b5`). The base is Linux 6.18.65 + the Qubes `stable-6.18` patches + the 24 earlier lab kernel patches. Line numbers below are those of the tip. |
| My files | Only this file and `logs/` next to it (`/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-fable-p2/`). |
| Not touched | Nothing was written to `/srv/qubes-lab/tracker/` or `/srv/qubes-lab/repos/`. No command was run in dom0 or in any lab VM. One unintended side effect on file timestamps inside the lane repository is reported in section 9. |

## 1. Result

1. **All 13 patches: `PASS`.** Every hunk does what its commit message says, I found no regression for normal use, no new lock-order problem and no leak. No patch has to change before it is used.
2. **Nothing here belongs in `advisories/01-in-qubes-threat-model-qsb/`.** No finding was shown on a running Qubes system or on hardware. Under the upstream Qubes precedents, 10 of the 13 would not be bulletin material even if they were shown live (stop or hang of one qube, local conditions, dom0-internal). Three (`0001`, the control-pipe part of `0003`, and `0008`) describe memory effects that would have to be demonstrated before any security claim is made. Details in section 6.
3. **Five statements in the published `README.md` and in advisory 48 are not exact** and should be corrected (section 7). The most important ones: the `URB_FREE_BUFFER` case is not a double free on 6.18.65, the `0002` finding is a stale read with no further effect on a normal sys-usb, and default PCI qubes *do* have a PV PCI frontend (in their stubdomain).
4. **Three optional follow-ups**, none blocking: initialise three local variables in `0008`; add a comment there about the order it relies on; and, as a separate patch, bound the transfer length and the number of pending requests in the usbip stub (sections 4 and 8).
5. I reproduced the lane's 17 test specs (17 of 17: fail before the fix, pass after) and added four test programs of my own: normal USB traffic, normal block-device life cycle, URB states at disconnect, and the new unlocked window in `gntdev`. All results are model tests, not live tests (section 5).

### Answers to the questions asked

| Question | Answer | Basis |
|---|---|---|
| Do `0001`-`0005` break legitimate `qvm-usb` bulk, isochronous, interrupt or scatter-list transfers? | No. | Source reading; 16 request shapes of a well-behaved client give identical replies before and after (model test); normal RET_SUBMIT and RET_UNLINK handling in `vhci_hcd` unchanged (model test). |
| Do they leak memory? | No leak found. | Source reading of every exit path; 70 injected allocation failures on the patched stub with an explicit LeakSanitizer check: 0 leaks; 7 URB states at disconnect: each given back once. |
| `0002`: is `stub_priv` still read after the last URB was handed over? | No. | Source reading; lane ThreadSanitizer spec re-run. |
| `0003`: negative length and scatter list on a control pipe refused? | Yes, before anything is allocated. | Source reading; lane spec re-run. |
| `0004`: error-path cleanup correct? | Yes. | Source reading; allocation sweep. |
| `0005`: unsubmitted unlinked URBs given back exactly once? | Yes. | Source reading; model test. |
| `0006`: are `live_grants` and the map lifetime preserved after the lock is dropped before `copy_to_user()`? | Yes. | Source reading; mainline has the same change; model test of the new window. |
| `0007`-`0013` | PASS each, see section 3. | Source reading; lane specs re-run; own block-device flows. |

## 2. Kinds of evidence used here

These are different observations. They are kept apart in the whole document.

| Tier | Meaning in this review |
|---|---|
| **Live Qubes** | **Not used.** |
| **Hardware** | **Not used.** No USB controller and no PCIe error event was involved. |
| **Source reading** | Reading the code of the tip (and of the base where the two differ). |
| **Model test** | The real kernel functions, copied unchanged out of git by the lane's extractor, compiled for user space with AddressSanitizer and UBSan (two specs with ThreadSanitizer). Locks, memory, xenstore, grants, the USB core and the host controller are a model. A model can be wrong. |
| **Compile** | Kbuild of the touched objects with the Qubes configuration. |
| **Patch application** | `git am --whitespace=error` on the base commit. |
| **Upstream text** | Files fetched today from `git.kernel.org`, `cdn.kernel.org`, `xenbits.xen.org`, `qubes-os.org` and the `qubes-secpack` repository. |

## 3. Verdict for each patch

| Patch | Verdict | What it changes | Main points checked |
|---|---|---|---|
| `0001` usbip: drop `URB_NO_TRANSFER_DMA_MAP` and `URB_FREE_BUFFER` taken from the wire | **PASS** | The receiving side removes both flags when it unpacks a request, and the stub's flag filter no longer allows them. | Defect confirmed in the 6.18.65 source. Both receivers (stub, vudc) covered. Buffers are still freed by the stub itself. Honest clients do send `URB_FREE_BUFFER`; replies are identical before and after. |
| `0002` usbip stub: loop bound | **PASS** | The submit loop uses the local `num_urbs` instead of `priv->num_urbs`. | Nothing reads `priv` after the last URB was handed over. |
| `0003` usbip stub: negative length, scatter list only on bulk and interrupt pipes | **PASS** | Refuses the request and resets the connection; `__GFP_NOWARN` on the two peer-sized allocations. | Matches what the USB core supports. Bulk and interrupt scatter-list requests still work. Check runs before anything is allocated. |
| `0004` usbip stub: allocation-failure cleanup | **PASS** | The URB array is zero-allocated, `num_urbs` is set only when the array exists, and the error path frees what it allocated and leaves an empty request. | Every exit path walked. 70 injected allocation failures: no sanitizer report, no leak. |
| `0005` vhci_hcd: give back unlinked URBs at disconnect | **PASS** | After the unlink lists are processed, every URB still queued and already marked as unlinked is given back. | Lock order, exactly-once giveback, loop termination, no change to the normal reply paths. |
| `0006` gntdev: no `copy_to_user()` under `priv->lock` | **PASS** | Lock dropped before the copy; on failure the map is looked up again and removed like the unmap ioctl does. | Same approach as mainline `7620a997e4`. Reference count, index pinning and `live_grants` stay consistent. |
| `0007` pciback: AER wait queue | **PASS** | The global wait queue is initialised statically and no longer re-initialised per device. | Needed by `0008`. |
| `0008` pciback: AER code and disconnect | **PASS** | New spinlock `aer_lock`; the AER code uses the shared page and the event channel only under it and only while `pdev->sh_info` still points to the page it started with. | No sleep under the lock, lock never taken in interrupt context, correct order in `xen_pcibk_disconnect()`. Relies on the earlier lab patch `11331f`. |
| `0009` blkfront: no second ring setup | **PASS** | `talk_to_blkback()` returns `-EBUSY` while the device still has rings. | All three callers. Connect, resize, retry after a failed setup, resume and detach are unchanged. |
| `0010` blkfront: disabled device stays disabled | **PASS** | `blkfront_connect()` returns for `BLKIF_STATE_ERROR`. | State only set by the interrupt handler; no other user of that state is affected. |
| `0011` blkfront: ring references start as invalid | **PASS** | `ring_ref[]` set to `INVALID_GRANT_REF` when the rings are allocated. | Array size matches the loop bound. Normal setup overwrites the values. |
| `0012` netfront: ring references start as invalid | **PASS** | Same for `tx_ring_ref` and `rx_ring_ref`. | `setup_netfront()` sets the same values again; no change on the normal path. |
| `0013` x86/xen: free with the right order | **PASS** | The caller that lost the race frees its own array with the order it allocated it with. | One-line fix; the other branch is unchanged and was already consistent. |

## 4. Patch by patch

The 13 patches are not stand-alone. They apply on top of the 24 earlier lab patches, and three of them were written against code that those patches changed: `0005` (`11329d`, vhci transmit state), `0006` (`11331c`, gntdev index pinning), `0008` (`11331f`, pciback disconnect order).

### `0001` — PASS

- **Defect, by source reading.** With the flag set and `urb->sgt == NULL`, `usb_hcd_map_urb_for_dma()` returns without mapping the data buffer (`drivers/usb/core/hcd.c:1434-1436`). The stub never sets `urb->transfer_dma`, so it is 0. xHCI then programs the data stage with `urb->transfer_dma`: `xhci-ring.c:3702` (bulk, interrupt), `:3934` (control), `:4163` (isochronous). EHCI does the same (`ehci-q.c:636`). The flag also disables the xHCI "immediate data" shortcut (`xhci.h:2002-2012`). What a real controller and IOMMU then do was not tested by anyone.
- **Both hunks.** `usbip_common.c:458-459` removes the two flags for every receiver (the stub at `stub_rx.c:613,621` and vudc at `vudc_rx.c:29`). `stub_rx.c:457` is then only a second line of defence. The sending side is unchanged.
- **No leak.** The stub frees its buffers itself in `stub_free_priv_and_urb()` (`stub_main.c:288-322`), vudc in its own `free_urb()`. `URB_FREE_BUFFER` never was what freed them: on the normal path the pointer is already `NULL` when `urb_destroy()` runs.
- **Honest clients.** `vhci_hcd` never sends flag `0x4` (`tweak_transfer_flags()`, `usbip_common.c:342-346,444`). It does send `URB_FREE_BUFFER` when the client driver sets it, which several in-tree drivers do (`btusb.c:1544`, `uas.c:486`, `usbnet.c`, `usblp.c`). My model test sends that flag on bulk, interrupt and scatter-list requests: replies are byte-count identical before and after the series.
- **Other private flags** (`URB_DMA_MAP_*`, `URB_SETUP_MAP_*`, `URB_ALIGNED_TEMP_BUFFER`) are still removed by `masking_bogus_flags()`. Where that function returns early (device gone, endpoint gone, no setup packet) `usb_submit_urb()` refuses the URB for the same reason.
- **Correction to the published text.** On the SG-split path (controller without scatter-gather support) the old code makes `urb_destroy()` call `kfree()` on a page that came from `alloc_pages()`. In 6.18.65 `kfree()` notices this, warns once, dumps the page and returns **without freeing it** (`mm/slub.c:6816-6819`). This is an invalid `kfree()`, not a double free. The lane's model treats `kfree()` as `free()`, so the model (and my `freebuf` run) reports a double free that the real kernel does not perform. See section 7.

### `0002` — PASS

- **Change.** `stub_rx.c:656`: `i < num_urbs`.
- **Checked.** After the last `usb_submit_urb()` or `stub_complete()` the function reads only the on-stack `pdu` (`stub_rx.c:656-687`). For a request with several URBs (SG-split only) `priv` cannot be freed before the last one is submitted, because `stub_complete()` waits until all of them completed (`stub_tx.c:79-88`). Requests the stub executes itself always have one URB (control pipe; scatter lists there are refused by `0003`). The event handler stops the rx thread before it frees anything (`stub_dev.c:170-191`).
- **Size of the defect on a Qubes sys-usb.** It is a read of one `int` from a freed `stub_priv`. In the Qubes configuration slab caches are not merged (`CONFIG_SLAB_MERGE_DEFAULT` not set), so the slot can only be reused by another `stub_priv`, and freed objects are zeroed (`CONFIG_INIT_ON_FREE_DEFAULT_ON=y`). On xHCI, EHCI, OHCI and UHCI (`sg_tablesize = ~0`: `xhci.c:5446`, `ehci-hcd.c:564`, `ohci-hcd.c:459`, `uhci-hcd.c:585`) `num_urbs` of any `stub_priv` is 0 or 1. The stale value is therefore 0 or 1 and the loop ends. The further dereference of `priv->urbs[1]` named in the commit message needs a controller without scatter-gather support. No memory corruption is shown for a normal sys-usb. The fix is still right.
- The sentence "which wake-up preemption makes the common case" in the commit message depends on the preemption model and on both threads sharing a CPU. It is a description, not a tested fact.

### `0003` — PASS

- **Change.** `stub_rx.c:518-526` refuses `transfer_buffer_length < 0` and the scatter-list flag on anything but bulk and interrupt pipes; `:547` and `:574` add `__GFP_NOWARN`.
- **Checked.** The wire field is `__s32`. The check runs before `stub_priv_alloc()`, so there is nothing to free. `SDEV_EVENT_ERROR_TCP` ends the connection, so the unread payload does not matter.
- **Normal clients.** The USB core builds scatter lists for bulk and interrupt only: `usb_sg_init()` refuses control and isochronous pipes (`message.c:568-572`), usbfs uses them for bulk only (`devio.c:1714-1725`), and for isochronous the core itself warns and fails. So nothing a real `vhci_hcd` sends is refused. Model test: bulk IN and OUT with scatter lists and interrupt IN with a scatter list work the same before and after.
- **Control pipe on xHCI.** With a scatter list the immediate-data shortcut is off (`xhci.h:2008`) and `xhci_queue_ctrl_tx()` uses `urb->transfer_dma`, which stays 0 because the core mapped the scatter list instead (`xhci-ring.c:3928-3935`). The length is at most 65535 bytes because `wLength` must equal the buffer length (`urb.c:415`). EHCI uses the scatter list for control transfers, so this part is xHCI-specific. Same evidence tier as `0001`: source reading and model.
- **Scope.** The task text mentions a negative `actual_length`. That field belongs to replies on the client side and is not part of this patch; it is handled by the earlier patch `11329c` (`usbip_common.c:882-884` in the tip). I saw those lines but did not review `11329c`.
- **Not covered (optional follow-up).** Positive lengths are limited only by the allocator (4 MiB for a plain buffer, more with a scatter list) and the number of pending requests is unlimited. A client can make sys-usb allocate a lot of memory. This is unchanged upstream behaviour and the lane lists it as not patched.

### `0004` — PASS

- **Change.** `kcalloc()` for the array (`stub_rx.c:581`), `priv->num_urbs` set after it (`:584`), `err_urb` frees the URBs allocated so far and clears the array (`:689-698`), `err_urbs` sets `num_urbs = 0` (`:700`), `i` starts at 0.
- **Every exit walked.** Array allocation fails: `urbs == NULL`, `num_urbs == 0`. Single-URB path, `usb_alloc_urb()` fails: `i == 0`, nothing to free, array freed and cleared. SG-split path, URB `i` fails: URBs `0..i-1` freed, array freed and cleared, then the scatter list is freed; `priv->sgl` was not set yet, so the later cleanup does not free it again. With `0001` first in the series, `usb_free_urb()` no longer calls `kfree()` on a scatter page. The unchanged `kmemdup()` failure leaves a consistent one-URB request that the cleanup frees. In all cases `stub_device_cleanup_urbs()` and `stub_free_priv_and_urb()` see an empty or valid request.
- **Model test with explicit leak check.** 7 request shapes times "allocation 1..10 fails" = 70 cases. Base: 16 sanitizer aborts. Tip: 0 aborts, 0 leaks.

### `0005` — PASS

- **Change.** New `vhci_giveback_unlinked_urbs()` (`vhci_hcd.c:1049-1085`), called for `priv_tx` and `priv_rx` at the end of `vhci_device_unlink_cleanup()` (`:1095-1097`).
- **Checked.**
  - Lock order `vhci->lock` then `vdev->priv_lock`, as in `vhci_urb_dequeue()` and `vhci_cleanup_unlink_list()`.
  - When it runs, both threads are stopped and `tcp_socket` is already `NULL` (`vhci_shutdown_connection()`, `:1105-1134`). So no request is "being sent" (the `tx_priv` state added by the earlier lab patch `11329d` is empty: every path of `vhci_send_cmd_submit()` ends in `finish_priv_tx()`), and every later `vhci_urb_dequeue()` gives the URB back itself.
  - Under both locks the entry is unlinked, freed, `urb->hcpriv` cleared and the URB taken off its endpoint. Both locks are dropped for `usb_hcd_giveback_urb()`, then the list is scanned again from the start. No stale pointer is used.
  - The loop ends: only URBs unlinked while the socket was alive qualify, and that set can only shrink.
  - The driver gets its own unlink status (`urb->unlinked`), as for any unlinked URB.
  - The giveback runs in process context with interrupts enabled. That is what the neighbouring `vhci_cleanup_unlink_list()` (`:1029`) and three other vhci call sites do (`:963`, `vhci_rx.c:126`, `:203`); only `vhci_urb_enqueue()` keeps interrupts disabled (`:851-855`). The patch follows the existing convention of the same context and does not change it.
- **Model test.** RET_SUBMIT, RET_UNLINK and "pending URBs without unlink" behave the same before and after. Seven URBs in seven different states at disconnect: base gives back 4 and leaves 3 that `usb_kill_urb()` would wait for forever; tip gives back all 7, each once, and the four driver lists are empty.

### `0006` — PASS

- **Change.** `gntdev.c:803` unlocks before the copy; `:811-823` is the new failure path.
- **Checked.**
  - `op.index` is computed under the lock. After the unlock the local `map` pointer is not used again, only the result of the new lookup.
  - The failure path is the unmap ioctl (`:843-855`): `list_del()`, pin on `reapable_maps` if a VMA exists, drop the list reference outside the lock. `gntdev_put_map(priv, NULL)` returns at once.
  - `live_grants` is changed in two places only (`:455` after mapping grant pages, `:497` after unmapping them). This patch does not touch them. A map that a second thread mapped in the window keeps its VMA reference and its grants until `gntdev_vma_close()`.
  - In this tree `priv->lock` is taken under `mmap_lock` in more places than upstream (`gntdev_mmap()` `:1235`, `gntdev_get_unmapped_area()` `:1348`, `gntdev_vma_open()` `:590`, `gntdev_vma_close()` `:606`), so the old order could deadlock in more ways here.
- **Upstream.** I fetched mainline `7620a997e4854c94eacebf0c2d453fbd78ccdb46` ("xen/gntdev: fix deadlock between map ioctl and mmap", reviewed by Juergen Gross) and `ChangeLog-6.18.66`, which contains it. The lab patch is the same change plus the two lines that keep a mapped map pinned.
- **Same-process corner case (not a defect).** If a second thread unmaps the new map and creates another one with the same index and count before the copy fails, the failure path removes that second map. Reference counts stay balanced: model test, no page set left, no sanitizer report. Mainline behaves the same. All threads involved share one file descriptor, so no boundary is crossed.
- **Model test** (only meaningful with the patch): copy outside the lock in all three scenarios; a map that was `mmap()`ed in the window stays alive and pinned, the next map gets index `0x2000` instead of 0, and index 0 is free again after the unmap.

### `0007` — PASS

- `DECLARE_WAIT_QUEUE_HEAD(xen_pcibk_aer_wait_queue)` (`pci_stub.c:37`); the `extern` declaration in `pciback.h:73` still fits; the per-device `init_waitqueue_head()` is gone.
- It must come before `0008`, because `xen_pcibk_disconnect()` now wakes the queue even when no device was ever seized.
- With the Qubes configuration (`CONFIG_LIST_HARDENED=y`, `CONFIG_DEBUG_LIST=y`, `CONFIG_BUG_ON_DATA_CORRUPTION=y`, `CONFIG_PANIC_ON_OOPS=y`) the old list damage would stop dom0, but only if a device is bound to pciback in dom0 while an AER request is waiting.

### `0008` — PASS

- **Checked, point by point.**
  1. Every use of `sh_info` and `evtchn_irq` in the AER code is under `aer_lock`: `pcistub_aer_frontend()` (`pci_stub.c:752-765`), `pcistub_aer_done()` (`:768-779`), and the two locked sections of `common_process()` (`:804-841`, `:846-874`). After the sleep the code first compares `pdev->sh_info` with the pointer it started with.
  2. `xen_pcibk_disconnect()` (`xenbus.c:68-104`): interrupt disabled and `op_work` flushed (both from the earlier lab patch `11331f`), then both fields cleared under the lock, waiter woken, event channel unbound, page unmapped. An AER section that still sees the old pointer therefore runs completely before the unmap.
  3. `aer_lock` is taken in process context only, so a plain `spin_lock()` is correct. Nothing sleeps under it: `notify_remote_via_irq()` and `xen_irq_lateeoi()` are atomic and do nothing for irq `-1` (`events_base.c:435-447`, `:578-584`, `:749-761`).
  4. `xen_pcibk_get_pcifront_dev()` takes a mutex and is called before the lock.
  5. `pdev` cannot be freed while an AER callback runs: the callbacks hold `pcistub_sem`, and `free_pdev()` must pass `pcistub_put_pci_dev()`, which takes the same semaphore, before `kfree(pdev)`.
  6. `_PCIB_op_pending` is now cleared on every path and before the late EOI. The old order (EOI first, clear later) had a short window in which an event that carries no request was neither taken as an answer nor acknowledged, which leaves the event channel of that frontend masked.
  7. The wait condition runs in the waiting task, outside the wait-queue lock.
  8. Semantics of the four callbacks are unchanged: "not connected" and "no handler" lead to the same branches as before.
- **Dependency worth writing down.** The interrupt handler and the work function still read `pdev->sh_info` without `aer_lock` (`pciback_ops.c:280-316`, `:333-390`). They are safe only because the interrupt is disabled and the work flushed before the pointer is cleared. That order comes from `11331f`; this patch cannot be used without it. A one-line comment in `xen_pcibk_disconnect()` would help the next reader.
- **Optional follow-up.** `domain`, `bus`, `devfn` in `common_process()` are not initialised. If `xen_pcibk_get_pcifront_dev()` ever took its fallback `return -1` (no backend `find` operation), the new code would copy stack values into the page shared with the guest, where the old code wrote nothing. Not reachable today: both backends define `.find` (`vpci.c:263`, `passthrough.c:192`), and the Qubes configuration zero-initialises stack variables (`CONFIG_INIT_STACK_ALL_ZERO=y`). `= 0` on the declaration would close it.
- **Who the frontend is.** See section 6.3: for the default HVM PCI qubes the frontend is the device-model stubdomain.

### `0009` — PASS

- **Change.** `xen-blkfront.c:1818-1819`.
- **Callers.** (a) Backend `InitWait` while the frontend is `Initialising` (`:2499-2503`): no rings exist then, because every failed attempt ends in `blkif_free()`, which sets `nr_rings = 0` (`:1345`). (b) Backend `Connected` while the frontend is neither `Initialised` nor `Connected` (`:2524-2528`): this is the path that reached `BUG_ON(info->nr_rings)` (`:1939`); with `-EBUSY` the caller stops and does not call `blkfront_connect()`. (c) `blkfront_resume()` frees the rings first (`:2162-2164`).
- `blkfront_closing()` really leaves the rings in place and sets the state to `Closed` (`:2177-2199`). The disk is marked dead there, so a closed device could not be revived anyway; nothing useful is lost.
- **Model test.** Five normal flows are identical before and after: online resize, two-queue device, failed ring setup followed by a successful retry, xenbus resume, detach. Three backend sequences end in `BUG_ON(info->nr_rings)` on the base and are ignored on the tip. Two of them are not in the lane report: `InitWait, Closing, Connected` (the device was never connected), and `Connected` with `sector-size = 0` followed by `Connected` again (no `Closing` needed: the frontend refuses the fields, goes to `Closing` and keeps its rings).

### `0010` — PASS

- `BLKIF_STATE_ERROR` is set only by `blkif_interrupt()` (`:1700`) on a connected device. The new case (`:2400-2405`) stops the first-time setup from running again, which would reach `BUG_ON(info->gd != NULL)` (`:1085`) or `BUG_ON(!list_empty(&rinfo->indirect_pages))` (`:2251`).
- Capacity updates still work for connected devices (`:2377-2390`); the resume path (`:2391-2399`) is unchanged.
- Model test: invalid response, `Connected`, `Closing`, `Connected`: base stops at `xlvbd_alloc_gendisk`, tip stays disabled.

### `0011` and `0012` — PASS

- `ring_ref` is `unsigned int ring_ref[XENBUS_MAX_RING_GRANTS]` (`xen-blkfront.c:181`); the loop bound is the array size. `xenbus_setup_ring()` overwrites the values on success and sets them to invalid on failure, so normal setup is unchanged.
- netfront: `setup_netfront()` starts with the same two assignments (`xen-netfront.c:2000-2001`); the new lines in `xennet_init_queue()` (`:2054-2056`) only cover queues that `setup_netfront()` never reached.
- One detail of the old behaviour: reserved references (0..7) are never put on the free list (`grant-table.c:333`). The damage on the error path is the cleared flags of the console grant or a deferred entry for it, and in netfront `put_page()` on `virt_to_page(NULL)`. The commit messages say exactly this.
- I agree with the lane that the failing step is a shortage inside the frontend qube. I found no way for a backend to cause it.

### `0013` — PASS

- `alloc_discontig_frames()` (`mmu_pv.c:121-159`): in the branch where another caller already installed a larger array, the function frees the array it just allocated; `old_order = order` (`:151`) makes it use the order of that allocation. In the other branch `old_order` is the order of the array being replaced, which was already right.
- Users read the array pointer under `xen_reservation_lock` (`:2382-2401`), so the replaced array is not in use when it is freed.
- PV kernels only (dom0 in Qubes); needs two concurrent contiguous allocations larger than 2 MiB with different orders.

## 5. Tests I ran

All commands ran on the lab host with `-j2` or less. Logs are in `logs/`; `logs/README.txt` lists them and `logs/SHA256SUMS.txt` covers them.

| What | Tier | Result | Log |
|---|---|---|---|
| The 13 published patches applied with `git am --whitespace=error` to `21155a585d04` | Patch application | 13 of 13 apply; resulting tree `55840c6c94b512ae2376251e289fd82c82ca3831`, identical to the lane tip | `logs/01-git-am-check.log` |
| Kbuild of every touched object at the tip, lane `.config` (sha256 `817215d6…`), `KCFLAGS="-Wall -Wextra -Wno-unused-parameter -Werror"` | Compile | exit 0, no warning. A second build with `W=1` shows one warning, in `vhci_sysfs.c:474`, a file the series does not touch | `logs/02-kbuild.log` |
| The lane's 17 specs, unchanged harnesses (checksums compared), private work directory | Model test | 17 of 17: fail before the fix (exit 1, or 66 under ThreadSanitizer), pass after | `logs/srcbound/logs/rerun-all.log` |
| `fable-usbip-legit legit`: 16 requests of a well-behaved client (bulk, interrupt, isochronous, control, scatter lists, SG-split, unlink, a pipeline of 8), several with `URB_FREE_BUFFER` | Model test | 16 of 16 clean on base and tip, same reply counts and sizes, no DMA outside the stub buffers, no leak | `…/fable-usbip-legit-legit-base-tip.log` |
| `fable-usbip-legit allocfail`: 70 injected allocation failures | Model test | base 16 sanitizer aborts; tip 0 aborts, 0 leaks | `…/fable-usbip-legit-allocfail-base-tip.log` |
| `fable-usbip-legit freebuf`: `URB_FREE_BUFFER` on the SG-split path | Model test | base: double free **in the model**; tip clean. See the correction under `0001` | `…/fable-usbip-legit-freebuf-base-tip.log` |
| `fable-usbip-legit selftest` | Model test | A deliberate leak is reported when LeakSanitizer is called explicitly, and is **not** reported otherwise | `…/fable-usbip-legit-selftest-base-tip.log` |
| `fable-vhci-flows normal` / `teardown` | Model test | normal: same on base and tip. teardown: base leaves 3 of 7 URBs, tip gives back 7 of 7 once | `…/fable-vhci-flows-*.log` |
| `fable-blkfront-flows legit` / `hostile` | Model test | legit: 5 of 5 identical on base and tip. hostile: 4 kernel `BUG` on base, 0 on tip | `…/fable-blkfront-flows-*.log` |
| `fable-gntdev-window` | Model test | before `0006`: copy runs under the lock; tip: 3 of 3 clean | `…/fable-gntdev-window-base-tip.log` |
| Mainline `v7.4-rc5` files, mainline commit `7620a997e4`, `ChangeLog-6.18.66`, Qubes XSA tracker rows, XSA impact texts | Upstream text | 12 of 13 code sites unchanged in mainline, `0006` fixed there and listed in 6.18.66 | `logs/03-upstream-checks.log` |

Two remarks on method:

- The lane's harnesses run each scenario in a forked child that ends with `_exit()`. LeakSanitizer does not run then, so the lane's own tests detect use-after-free and double free but **not leaks**. My harnesses call the leak check explicitly and test that it works.
- My harnesses reuse the lane's models. If a model is wrong in a way that hides a defect, my tests inherit that.

## 6. Threat model and QSB classification

### 6.1 The upstream precedents

Read today from `qubes-secpack` and from the Qubes XSA tracker:

- **QSB-042** (XSA-270, netback): a frontend makes the backend "make out of bounds memory accesses, potentially resulting in one or more of privilege escalation, Denial of Service (DoS), or information leaks". Qubes: "any qube with access to a network can attack the qube that provides it with access to that network".
- **QSB-092** (XSA-432, netback): buffer overrun; "Data corruption or privilege escalation seem unlikely but have not been ruled out".
- **QSB-064** (XSA-365, blkback): a frontend may crash the backend; "Privilege escalation and information leaks cannot be ruled out".
- **QSB-082** (XSA-403 and XSA-405, PV frontends): a backend can leak data from its frontend; "The ability to execute code in the frontend cannot be ruled out". It names the case "sys-usb could attack qubes to which a USB drive is attached as a block device". So the direction backend qube to frontend qube is inside the Qubes model.
- **The rule for stops and hangs.** The Qubes XSA tracker states: "we do not classify mere denial-of-service (DoS) attacks as affecting the security of Qubes OS". Examples the tracker marks as not affecting Qubes: XSA-391 ("Rogue backends can cause DoS of guests via high frequency events", the closest match for `0009`/`0010`), XSA-362 ("Linux: backends treating grant mapping errors as bugs", a deliberate kernel stop that the peer can cause), XSA-448 and XSA-423 (netback crash or reset).

In short: memory-safety problems across a qube boundary received bulletins. A controlled kernel stop or a hang did not, in either direction.

### 6.2 Each patch against both bars

"Upstream precedent" is my reading of how the Qubes security team classified comparable issues; it is not their decision. "This repository" means the rule that folder `01` needs a live before/after trace.

| Patch | Who could trigger it, who is affected | Worst effect the source supports | Upstream precedent | This repository |
|---|---|---|---|---|
| `0001` | Qube with a USB device attached by `qvm-usb` → sys-usb kernel | Controller transfers to or from bus address 0 of sys-usb instead of the stub buffer | Same kind as QSB-042/092 (a qube damaging memory of the qube that serves it) **if it is shown on a controller**. Not shown. | `02`, no security impact demonstrated |
| `0002` | same | Stale read of one integer; no further effect with xHCI/EHCI/OHCI/UHCI and the Qubes configuration | Below the bulletin level | `02` |
| `0003` | same | Control pipe + scatter list on xHCI: as `0001`, at most 64 KiB. Negative length and isochronous scatter list: kernel warnings | Control-pipe part: as `0001`. Rest: no | `02` |
| `0004` | Nobody on purpose (memory shortage in sys-usb) | Crash or double free on an error path | No | `02` |
| `0005` | sys-usb → qube using the device | USB core workers of that qube wait forever | Hang; XSA-391 rule: no | `02` |
| `0006` | Threads of one process using `/dev/xen/gntdev` | Deadlock of that process | No (upstream fixed it as an ordinary bug) | `02` |
| `0007` | dom0 administrator action during an AER wait | dom0 stops at a list check | dom0-local stop: no | `02` |
| `0008` | Stubdomain or PV qube with a PCI device, during a real AER event → dom0 | dom0 touches an unmapped address: most likely an oops, which stops dom0 with this configuration; a write of one bit and one 32-bit value to a reused address is possible in principle | A dom0 stop alone falls under the DoS rule. Memory corruption in dom0 would be the QSB-064 kind, but is not shown and needs a hardware event | `02` |
| `0009`, `0010` | Qube serving a disk → qube using it | `BUG_ON`, the using qube stops (`CONFIG_PANIC_ON_OOPS=y`) | XSA-362 and XSA-391 rule: no, **even if shown live** | `02` |
| `0011`, `0012` | Nobody on purpose (shortage inside the frontend qube) | Wrong grant handling or crash on an error path | No | `02` |
| `0013` | dom0 drivers racing | Page allocator damage in dom0 | No (not reachable by a guest) | `02` |

Result: **0 of 13 in `01`, 13 of 13 in `02`.** This agrees with the placement in advisory 48.

### 6.3 Points that affect the placement

- **`qvm-usb` is opt-in but supported.** The stub in sys-usb parses bytes sent by the qube the device is attached to (`qubes.USB` hands its socket to the kernel). The two Qubes documentation pages I read ("Device handling security", "How to use USB devices") warn that the attached qube is exposed; they do not say that sys-usb is exposed to that qube. If `0001` were shown on a controller it would be a real cross-qube issue while a device is attached. That is the one item in this series for which a live test would change the picture.
- **What a live test of `0001` needs.** A USB controller assigned to sys-usb (a QEMU-emulated xHCI behind an emulated IOMMU may be enough in the lab), a client that writes its own `CMD_SUBMIT`, and a before/after observable such as the first bytes of guest-physical page 0 of sys-usb. Whether a real controller and the IOMMU accept a transfer at address 0, and what happens above 640 KiB where an HVM qube has no RAM, is unknown.
- **`0008`: the PV PCI frontend exists in default installations.** HVM qubes with PCI devices use a Linux stubdomain, and its kernel is built with `CONFIG_XEN_PCIDEV_FRONTEND=y` (`repos/qubes-vmm-xen-stubdom-linux/linux/config/20-qemu:23`). pcifront sets the AER-handler flag unconditionally (`drivers/pci/xen-pcifront.c:707` in the tree reviewed here) and runs in PV domains only (`:1077`). So dom0's pciback does wait for `sys-net-dm` or `sys-usb-dm` during AER recovery. An attacker needs control of the stubdomain kernel and a real AER event on the device. The Qubes kernel also has `CONFIG_PCIEAER_INJECT=m`; a test with injected errors would be a lab-assisted test, not an attacker capability.
- **`0009`/`0010` are the easiest to show live** (the advisory already gives the steps). A live trace would raise the evidence tier but, by the DoS rule, not the folder.
- The security team should not be contacted on the basis of this series as it stands; that follows from the repository rule and from the table above.
- Independent of the Qubes classification: 12 of the 13 defects are also in mainline (`v7.4-rc5`, checked today). The fixes are ordinary upstream material once they are rebased onto mainline and carry a `Signed-off-by`.

## 7. Corrections recommended for the published texts

I did not edit the tracker. These are proposals for whoever owns `p2-linux-618/README.md` and advisory 48.

1. **`URB_FREE_BUFFER` is not a double free on 6.18.65.** README: "preventing SG-split page double-free on non-SG HCDs". Advisory row `0001`: "page double-free", "prevents `err_urb` double-frees". Proposed: "avoids an invalid `kfree()` of a scatter-list page on controllers without scatter-gather support; in 6.18.65 `kfree()` warns once and does not free the page (`mm/slub.c:6816`)".
2. **`0002` is a stale read.** README: "fixes a cross-qube `sys-usb` Ring-0 `stub_priv` slab UAF". Proposed: "fixes a use-after-free read of one field (`priv->num_urbs`); with the Qubes kernel configuration and xHCI/EHCI/OHCI/UHCI the stale value is 0 or 1 and nothing else follows; no memory corruption shown".
3. **`0006` mechanism.** Advisory: "if that memory is itself a `gntdev` mapping, the page fault needs the same lock". That is not the mechanism. Proposed: "if the copy faults while another thread of the same process is inside `mmap()` or `munmap()` on the same gntdev file, that thread holds `mmap_lock` and waits for the lock the ioctl holds".
4. **`0008` and the "Why this is not a QSB" paragraph.** "default R4.3 PCI qubes are HVM" reads as if the path did not exist by default. Proposed: "for default HVM PCI qubes the PV PCI frontend is the qube's device-model stubdomain; the sequence needs control of that stubdomain and a real AER event".
5. **Claim wording.** Advisory 48 calls `0001`/`0003`/`0002` "MEDIUM-HIGH ... security bugs" and says they enable "DMA overwrite/exfiltration". The repository rule is to state only what was demonstrated or to give exact verification steps. Proposed: state the verifiable facts (the stub accepts the flag; in a source-bound model the controller is given bus address 0) and mark the rows "no security impact demonstrated", or add exact steps with expected output for `0001` as was done for `0009`.

Also: the line "No `claude-fable-5-2` review was run for this lane" can now point to this review.

## 8. Observations outside the 13 patches (not blocking, not tested as findings)

- usbip stub: no upper bound on a positive `transfer_buffer_length` beyond the allocator, and no limit on pending requests (see `0003`).
- `usbip_recv_iso()` returns `-ENOMEM` without raising an event. On the stub side the request is then neither submitted nor answered and the descriptors stay unread in the stream. Seen once in my allocation sweep, identical before and after the series.
- blkfront: after a failed `device_add_disk()`, and after a xenbus resume of a device in `BLKIF_STATE_ERROR`, the first-time setup can still reach `BUG_ON(info->gd != NULL)`. The lane lists both as not patched. They need an allocation failure or a resume inside the frontend qube, not just backend writes.
- pciback: the interrupt handler writes `pdev->evtchn_irq` without `aer_lock` when an event arrives before `xen_pcibk_do_attach()` stored the number. It writes the value `do_attach` is about to write. Harmless, but it is an exception to the comment that says both fields are used under the lock.

## 9. Side effect of this review, and limits

**Side effect.** For the `git am` check I used `git clone --shared` of the lane repository. Git does not write an object that already exists in the shared store; it refreshes that file's modification time instead. As a result **63 loose object files under `p2-linux/src/.git/objects/` now carry the timestamp 2026-12-06 00:03 UTC.** Their content is unchanged: the files are read-only, `git fsck --connectivity-only` passes, the working tree is clean, `HEAD` is still `80b953ee4c9a`, and the lane's `SHA256SUMS.txt` still verifies. I did not try to set the old timestamps back, because I do not know them. A full copy instead of a shared clone would have avoided this. No other path in the lane directory changed (checked with `find -newermt`). The tracker's `.git` directory also shows a newer timestamp (00:34 UTC); I ran no git command in the tracker.

**Not verified by me.**

- No live reproduction, no hardware, no real AER event.
- Stack A from the upstream tarball and Stack B (pristine `v6.18.65`): I checked only the last step, the 13 patches on top of `21155a585d04`.
- The lane's fuzzing runs and the three extra tests of the Gemini review were not repeated.
- Per-commit builds: I built the tip only; the lane logs show `KBUILD_EXIT=0` for each of the 13 commits.
- Package freshness of the lab dom0: not checked, dom0 was not used.
- Mainline was checked today at `v7.4-rc5`: the code changed by `0001`-`0005` and `0007`-`0013` is still as in the base, `0006` is fixed there. I did not search mailing lists for pending fixes.

## 10. Files

- `review.md` (this file)
- `logs/README.txt`
- `logs/SHA256SUMS.txt`
- `logs/01-git-am-check.log`
- `logs/02-kbuild.log`
- `logs/02-kbuild.sh`
- `logs/03-upstream-checks.log`
- `logs/srcbound/logs/rerun-all.log`
- `logs/srcbound/logs/fable-extra-summary.log`
- `logs/srcbound/scripts/fable_extra.py`
- `logs/srcbound/tests/fable-usbip-legit/harness.c`
- `logs/srcbound/tests/fable-vhci-flows/harness.c`
- `logs/srcbound/tests/fable-blkfront-flows/harness.c`
- `logs/srcbound/tests/fable-gntdev-window/harness.c`
