# EXP-U69 Covered-Clean Ledger and Per-Site Invariant Audit (Linux 6.18.68 and 7.3.9)

Audit date: 2026-12-17 UTC.
Target kernels: Linux `v6.18.68` (`a3c82e3f4eda6662daba4bc5b67b4078cc76aa60`, Qubes `qubes-linux-kernel` `origin/stable-6.18` `bca48be27d32`, 6.18.68-1) and Linux `v7.3.9` (`d88db0afbbce4f1e9d73fcd16ec4ed872b6a5bc5`, Qubes `qubes-linux-kernel` `origin/main` `869282ab7274`, 7.3.9-1), plus Qubes out-of-tree patches (`0003`, `0013`, `xen-events-Add-wakeup-support-to-xen-pirq.patch`, `xen-pciback-pm-suspend.patch`, and the four `xenbus` backend-crash backports on `stable-6.18`).
Cross-checked against upstream `linux-next` (`qubes-dev` `3d13cb0c61f3`, based on `v7.4-rc6+`).
Evidence tier: static line-by-line source audit + Qubes Kconfig inspection + read-only `xen-netback.ko` disassembly on `perf3bm` (`6.18.66-2.qubes.fc41.x86_64`). No hostile-frontend crash harness was created or executed.

## 1. The Four XSA-544 to XSA-547 Invariants

### XSA-544 (CVE-2026-145923, CVE-2026-145927 — `xen/events` and `xen/blkback`)
Commits: `32f2d674c0` / `5c1bc78775` (`events_base.c`) and `2f5d0c6f88` / `17982623c0` (`xen-blkback/xenbus.c`).
Invariant: Every `struct xenbus_device` or backend/ring/queue structure referenced by an event-channel IRQ handler (including delayed lateeoi and `delayed_free_irq`), a xenbus watch callback, a workqueue item, a timer, a kthread, or an asynchronous I/O/zerocopy completion callback must remain allocated and valid until every asynchronous user has completely finished, including after abrupt `XenbusStateUnknown` unregistration, disconnect, or hot-unplug. Holding a reference (`get_device`/`kref`/atomic counter) only protects the object if the reference is dropped *after* the last access (including any `wake_up()` on an embedded waitqueue) and after every concurrent callback or work item has been quiesced.

### XSA-545 (CVE-2026-145924 — `xen/pciback`)
Commits: `9c77dbde5e` (6.18.68) / `6e96eea17a` (7.3.9) (`conf_space.c`).
Invariant: Every frontend-controlled offset, length, index, count, or ring producer/consumer index arriving over shared rings, xenstore, or ioctl interfaces must be validated as unsigned (or explicitly non-negative) against the exact bound of the backing object (`dev->cfg_size`, ring size, allocated array length, or page size) without signedness wraparound, integer overflow, or TOCTOU double-fetch before dereferencing or forwarding to lower kernel subsystems.

### XSA-546 (CVE-2026-145925 — `xen-netback` multicast list)
Commits: `9d9c2bcfca` (6.18.68) / `5b8278bd00` (7.3.9) (`common.h`, `interface.c`, `netback.c`).
Invariant: Any mutable state shared across multiple queues or rings (lists, counters, bitfields, caches, or completion/drain flags) must be serialized by the same lock (or proper atomic/RCU protocol) across all per-queue NAPI polls, kthreads, IRQ threads, and xenwatch callbacks. Single-queue assumptions are invalid whenever a driver supports multi-queue operation.

### XSA-547 (CVE-2026-145926 — `xen-netback` hash configuration vs control ring)
Commits: `b3ac1cb3df` (6.18.68) / `3aa9fd6ae6` (7.3.9) (`hash.c`, `interface.c`).
Invariant: Feature and control-ring configuration state must not outlive the control ring or connection that established it, and teardown must stop control/event producers and synchronize active readers (`synchronize_net()`, IRQ unbind, work flush) *before* resetting configuration and freeing or re-initializing dependent caches or queues, across both normal disconnect and partial-connect error paths.

## 2. Delta Audit: Linux 6.18.68 to 7.3.9 (All In-Scope Files)

Every diff hunk between `v6.18.68` and `v7.3.9` across all 33+ in-scope files was inspected verbatim:
- Mechanical `kmalloc`/`kzalloc`/`kcalloc`/`kvmalloc_array` to `kmalloc_obj`/`kzalloc_obj`/`kzalloc_objs`/`kmalloc_flex` conversions across all files: clean (identical allocation sizes and zeroing semantics).
- `drivers/xen/events/events_base.c`: `system_wq` -> `system_percpu_wq` (`842df741a4e4`), drop `CONFIG_XEN_PVHVM` guard (`0d91b71af947`), add `<asm/cpuid/api.h>`. Clean.
- `drivers/xen/xenbus/*`: backend-crash `vanished` handling (`82169dace4`, `e2dcf90655`, `b143433180`, `c76cbf348c`, already backported to Qubes `stable-6.18`); `xenbus_dev_{freeze,restore,thaw}` PM rename (`e08dd1ee4983`, `c307b6dc9c4f`); `split_strings()` NUL-termination check (`cbbef43bdc08`, missing in 6.18.68, trusted xenstored only); `strcpy` -> `memcpy` (`a174910917a8`, `a73d4a055622`); reboot notifier unregister on init failure (`d330fb86a717`). Clean.
- `drivers/block/xen-blkback/*`: `kmalloc_obj` conversions only (identical functional code between 6.18.68 and 7.3.9).
- `drivers/net/xen-netback/*`: typo fix in comment + `kmalloc_obj` conversions only (identical functional code between 6.18.68 and 7.3.9).
- `drivers/xen/xen-pciback/*`: `xenbus_read_driver_state(pdev->xdev, ...)` signature update + `kmalloc_obj` conversions only (identical functional code between 6.18.68 and 7.3.9).
- `drivers/xen/xen-scsiback.c`: `.default_compl_type = TARGET_QUEUE_COMPL` (`89663fb2e538`, moves `scsiback_cmd_done()` into preemptible workqueue context, widening the `EXP-U69-03` window in 7.3.9) + `kmalloc_obj` conversions.
- `drivers/xen/gntalloc.c`: `limit` and `gref_size` changed to `unsigned int` (`51d111301a3a`), `op.count > limit_snapshot` pre-check (`2299822f3f46`) — note `S3b-05` (`add_grefs` error-path page leak and extra decrement) remains unfixed in both 6.18.68 and 7.3.9 (already tracked in Advisory 39 / `GX-misc`).
- `drivers/xen/privcmd.c`: `IS_ENABLED(CONFIG_XEN_AUTO_XLATE)` dropped (`4d3d4ee612e2`, safe on x86_64), `WQ_PERCPU` added to `irqfd_cleanup_wq` (`378f1dc3d647`), `kmalloc_obj` conversions.
- `drivers/xen/grant-table.c`: `CONFIG_HIBERNATE_CALLBACKS` guard (`3f100dd61ad4`), `min()` cleanup (`150215b89bcf`), `sizeof(*sframes)` (`5d519a058c17`), `kmalloc_obj` conversions.
- `drivers/xen/xen-front-pgdir-shbuf.c`: `kmalloc_obj` conversions only.

## 3. Per-File and Per-Function Verdicts (6.18.68 and 7.3.9)

Legend:
- `CLEAN` — verified against all four invariants on both 6.18.68 and 7.3.9.
- `PRIOR` — defect still present in stock 6.18.68/7.3.9 but already recorded in prior audit advisories/GX lanes (not duplicated).
- `FINDING (EXP-U69-NN)` — new sibling defect identified in this lane.

### 3.1 `drivers/xen/events/*` (`events_base.c`, `events_fifo.c`, `events_2l.c`, `events_internal.h`)

| File / Function | 6.18.68 / 7.3.9 Verdict | Notes / Guard Citations |
|---|---|---|
| `events_base.c`: `xen_irq_info_evtchn_setup`, `delayed_free_irq` | CLEAN (for XSA-544) | `get_device(&dev->dev)` taken at `events_base.c:370` (7.3.9) and dropped in `delayed_free_irq()` (`:323-328`) after `set_info_for_irq(irq, NULL)` and RCU grace period. Error path in `bind_evtchn_to_irq_chip()` (`:1218-1220`) calls `__unbind_from_irq()` -> `xen_free_irq()` -> `delayed_free_irq()`, balancing both `event_channels` and `put_device()`. |
| `events_base.c`: `rebind_evtchn_irq` | CLEAN (for current callers) | Calls `xen_irq_info_evtchn_setup(info, evtchn, NULL)` (`:1773`), which would overwrite `info->u.interdomain` without `put_device()` if called on a `xenbus_device`-bound IRQ; verified only `hvc_xen.c` and `xenbus_comms.c` call `rebind_evtchn_irq()`, both bound with `dev == NULL`. (Note: previously noted in Advisory 01.) |
| `events_base.c`: `lateeoi_list_add`, `lateeoi_list_del`, `xen_irq_lateeoi`, `xen_free_irq`, `evtchn_from_irq`, `irq_from_evtchn`, `cpu_from_evtchn`, `evtchn_make_refcounted` | PRIOR (`W2-4-05`, `W2-4-06`) | Already tracked in Advisory 28 (`11331d`). |
| `events_base.c`: `bind_interdomain_evtchn_to_irq_chip` | CLEAN (minor OOM leak) | If `bind_evtchn_to_irq_chip()` fails after `EVTCHNOP_bind_interdomain`, local port is not closed (OOM-only, no UAF). |
| `events_base.c`: `restore_pirqs` (`:1947-1983`) | **FINDING (`EXP-U69-08d`)** | Uses `list_for_each_entry()` (non-`_safe`) while calling `xen_free_irq(info)` -> `list_del(&info->list)` on `PHYSDEVOP_map_pirq` error during resume. |
| `events_base.c`: `xen_destroy_irq` (`:1151-1186`) | **FINDING (`EXP-U69-08e`)** | Calls `info_for_irq(irq)` before taking `irq_mapping_update_lock` and dereferences `info` without a NULL check. |
| `events_base.c`: `xen_evtchn_do_upcall`, `handle_irq_for_port`, `xen_pirq_chip` (+ Qubes wakeup patch), `xen_evtchn_cpu_{prepare,dead}` | CLEAN | `xen_evtchn_do_upcall()` holds `rcu_read_lock()` across `xen_evtchn_handle_events()`; `info->u.interdomain` stays pinned until `delayed_free_irq()` after RCU grace period. Qubes `0003` and `xen-events-Add-wakeup-support-to-xen-pirq.patch` add logging and IRQCHIP flags only. |
| `events_fifo.c`: all functions (`evtchn_fifo_setup`, `consume_one_event`, `clear_masked_cond`, `clear_linked`, `evtchn_fifo_resume`, `percpu_{init,deinit}`) | CLEAN | Bounds check `new_array_pages > MAX_EVENT_ARRAY_PAGES`, 64-bit aligned `BM()`/`EVTCHN_FIFO_BIT()`, `sync_try_cmpxchg` loops clean. |
| `events_2l.c`: all functions (`evtchn_2l_unmask`, `evtchn_2l_handle_events`, `evtchn_2l_resume`) | CLEAN | 2-level bitmaps bounded by `EVTCHN_2L_NR_CHANNELS`; `get_cpu()`/`put_cpu()` balanced. |

### 3.2 `drivers/xen/xenbus/*`

| File / Function | 6.18.68 / 7.3.9 Verdict | Notes / Guard Citations |
|---|---|---|
| `xenbus_probe.c`: `xenbus_dev_probe`, `xenbus_dev_remove`, `xenbus_otherend_changed`, `xenbus_dev_changed`, `xenbus_cleanup_devices`, `xenbus_probe_node`, `xenbus_dev_{freeze,restore,thaw}` | CLEAN | `xenbus_dev_remove()` removes sysfs group (`:346`), unregisters `otherend_watch` (`:348`), runs `drv->remove` under `reclaim_sem` (`:350-354`), `module_put` (`:356`), then `free_otherend_details` (`:358`). Note: drivers deferring teardown past `drv->remove()` must not read `dev->otherend` (already verified `xen-blkback` only uses `dev->nodename` and `dev->otherend_id` in `xen_blkif_free()`). Backend-crash `vanished` logic (Qubes backports on 6.18.68, upstream in 7.3.9) verified clean. |
| `xenbus_probe_backend.c`: `backend_bus_id`, `xenbus_probe_backend`, `frontend_will_handle`, `frontend_changed`, `backend_reclaim_memory`, `backend_shrink_memory_count` | CLEAN | `backend_bus_id` bounds `snprintf` to `XEN_BUS_ID_SIZE`; `reclaim_memory` serialized via `reclaim_sem`. |
| `xenbus_client.c`: `xenbus_watch_path*`, `__xenbus_switch_state`, `xenbus_setup_ring`, `xenbus_teardown_ring`, `xenbus_map_ring_{pv,hvm}`, `xenbus_unmap_ring_{pv,hvm}`, `xenbus_read_driver_state` | CLEAN | `nr_grefs > XENBUS_MAX_RING_GRANTS` enforced; `xenbus_valloc_lock` protects `xenbus_valloc_pages`; leaked-grant guard prevents freeing active VM areas/pages. |
| `xenbus_xs.c`: `xs_watch_msg`, `register_xenbus_watch`, `unregister_xenbus_watch`, `xenwatch_thread`, `xs_suspend`/`xs_resume`, `split_strings` | CLEAN | `unregister_xenbus_watch()` removes from `watches`, unregisters in xenstored, synchronizes via `xenwatch_mutex` (except self-call from `xenwatch_thread`), and purges `watch_events` under `watch_events_lock`. `split_strings` validates NUL termination in 7.3.9 (xenstored is trusted in dom0). |
| `xenbus_comms.c`: `xb_write`, `xb_read`, `process_msg`, `process_writes`, `xb_init_comms` | CLEAN | Ring index validation via `check_indexes()`, `XENSTORE_PAYLOAD_MAX` check, `xs_response_mutex` serializes suspend/resume. |
| `xenbus_dev_backend.c`: `xenbus_backend_{open,ioctl,mmap}` | CLEAN | `CAP_SYS_ADMIN` enforced on all entry points; mmap bounded to `size <= PAGE_SIZE && vm_pgoff == 0`. |
| `xenbus_dev_frontend.c`: `xenbus_write_transaction`, `xenbus_dev_queue_reply`, `xenbus_file_{read,write,open,release}` | PRIOR (`S3b-06`) | `XS_TRANSACTION_END` `tx_id == 0` / pipelined duplicate `WARN_ON(!trans)` leak already tracked in Advisory 39 (`S3b-06`). |

### 3.3 `drivers/block/xen-blkback/*`

| File / Function | 6.18.68 / 7.3.9 Verdict | Notes / Guard Citations |
|---|---|---|
| `xen-blkback/xenbus.c`: `connect_ring`, `xen_blkif_disconnect`, `xen_blkif_free`, `xen_blkbk_remove`, `frontend_changed` | CLEAN (for XSA-544) / PRIOR (`S3b-07`) | XSA-544 `be->device_ref` (`get_device` in `connect_ring:1094`, `put_device` in `xen_blkif_disconnect:345`) is properly paired across normal disconnect, `connect_ring()` error cleanup (`frontend_changed:852`), and deferred `xen_blkif_free()` (which cannot race `xen_blkbk_remove()` because `xen_blkbk_remove()` drops the initial `blkif->refcnt` only at `:572` after its own `xen_blkif_disconnect()` returns). `xen_blkif_alloc()` holds `__module_get(THIS_MODULE)` until `xen_blkif_free()`. `ring->active = true` premature `WARN_ON` and partial `kthread_run()` `xenblkd` pointer bug are already tracked (`S3b-07`, Advisory 39 / `GX-blk`). Minor dom0-local race in `xen_blkbk_remove:557-564` (sysfs check before `unregister_xenbus_watch`). |
| `xen-blkback/xenbus.c`: `xen_blkif_map`, `read_per_ring_refs`, `backend_changed`, `xen_vbd_create`, `connect`, `show_*` sysfs | CLEAN | `rings_lock` protects `show_*` against `kfree(rings)` (XSA-528); `req_prod - rsp_prod > size` checked in `xen_blkif_map:260`. |
| `xen-blkback/blkback.c`: `xen_blk_drain_io` (`:1019-1041`), `xen_blkbk_unmap_and_respond_callback` (`:697-699`), `common.h:313-315` | **FINDING (`EXP-U69-07`)** | Per-`blkif` `drain` and `drain_complete` are shared across all rings without synchronization; concurrent `BLKIF_OP_WRITE_BARRIER` on ring B resets `blkif->drain = 0`, aborting ring A's drain early. |
| `xen-blkback/blkback.c`: `add_persistent_gnt` (`:177`), `purge_persistent_gnt` (`:400`), `xen_blkbk_map` (`:874`), `common.h:227-234` | **FINDING (`EXP-U69-07`)** | `blkif->vbd.overflow_max_grants` bitfield is written unlocked from per-ring `xenblkd` kthreads (cross-ring KCSAN data race). |
| `xen-blkback/blkback.c`: `xen_blkif_schedule`, `xen_blkbk_unmap_purged_grants`, `free_persistent_gnts`, `dispatch_rw_block_io`, `xen_blkbk_parse_indirect`, `dispatch_discard_io`, `xen_vbd_translate`, `blkif_get_x86_{32,64}_req`, `__do_block_io_op`, `make_response` | CLEAN | `xen_blkif_schedule` flushes `persistent_purge_work` at `:623` before exit; `xen_blkbk_parse_indirect` uses `READ_ONCE` on `first_sect`/`last_sect` and bounds `last_sect < 8 && last_sect >= first_sect`; `xen_vbd_translate` checks overflow `end < sector_number` and `end > vbd_sz(vbd)`; `blkif_get_x86_*_req` clamps `n` with `min()` after `READ_ONCE`. |

### 3.4 `drivers/net/xen-netback/*`

| File / Function | 6.18.68 / 7.3.9 Verdict | Notes / Guard Citations |
|---|---|---|
| `xen-netback/interface.c`: `xenvif_skb_zerocopy_complete` (`:59-68`), `xenvif_disconnect_queue` (`:672-702`); `xenbus.c`: `backend_disconnect` (`:250-280`); `netback.c`: `xenvif_zerocopy_callback` (`:1290-1323`), `xenvif_dealloc_kthread` (`:1600-1629`) | **FINDING (`EXP-U69-01`)** | `xenvif_skb_zerocopy_complete()` decrements `queue->inflight_packets` before calling `wake_up(&queue->dealloc_wq)`. In process-context socket freeing (`tcp_eat_recv_skb` / `skb_consume_udp` -> `skb_attempt_defer_free` -> `if (skb_zcopy(skb)) goto nodefer`), this runs outside `rcu_read_lock()` under Qubes `CONFIG_PREEMPT=y` + `CONFIG_PREEMPT_RCU=y`, allowing `xenvif_dealloc_kthread` to exit and `backend_disconnect()` to pass `synchronize_net()` and `vfree(vif->queues)` before `wake_up(&queue->dealloc_wq)` accesses `queue->dealloc_wq.lock`. |
| `xen-netback/netback.c`: `xenvif_tx_submit` (`:1252-1267`) | **FINDING (`EXP-U69-04`)** | On a `XEN_NETIF_EXTRA_TYPE_GSO` (`TCPV4`/`TCPV6`) frame carrying `IPPROTO_UDP`, `skb_checksum_setup_ip()` succeeds with an 8-byte UDP header and sets `transport_header`; line 1263 then calls `skb_tcp_all_headers()` reading `tcp_hdr(skb)->doff` 4 bytes past the UDP header (into `skb_shared_info` at `data_len == 62`) and underflows `skb->len - hdrlen`. Also line 1258 omits `xenvif_skb_zerocopy_prepare()` before `kfree_skb()`. |
| `xen-netback/rx.c`: `xenvif_have_rx_work` (`:537-545`), `xenvif_kthread_guest_rx` (`:626-680`) | **FINDING (`EXP-U69-05`)** | When `vif->disabled` becomes true on a multi-queue vif, only queue 0 breaks out at `:647-650`; queues `1..N-1` never sleep (`xenvif_have_rx_work()` returns true because of `queue->vif->disabled`) and spin at 100% CPU until disconnect. |
| `xen-netback/netback.c`: `xenvif_mcast_add`, `xenvif_mcast_del`, `xenvif_mcast_match`, `xenvif_mcast_addr_list_free` | CLEAN (for XSA-546) | XSA-546 `fe_mcast_lock` serializes all per-queue NAPI `MCAST_ADD`/`MCAST_DEL` updates; `xenvif_mcast_match` walks under `rcu_read_lock()`; `xenvif_mcast_addr_list_free` runs only after `xenvif_disconnect_data()` + `synchronize_net()`. |
| `xen-netback/hash.c`: `xenvif_init_hash`, `xenvif_deinit_hash`, `xenvif_set_hash_*`, `xenvif_add_hash`, `xenvif_flush_hash`; `interface.c`: `xenvif_select_queue`, `xenvif_disconnect_ctrl` | CLEAN (for XSA-547) / PRIOR (`S3b-02`) | XSA-547 resets `alg`, `flags`, `key`, `size` after unbinding `ctrl_irq` and after `vif->num_queues = 0; synchronize_net()`. Read-only `objdump` of `perf3bm` `xen-netback.ko` confirms GCC keeps `vif->hash.size` in `%r12d` across `xenvif_set_skb_hash` (no `#DE` double-read in shipped binary, though missing `READ_ONCE` is a KCSAN data race). `S3b-02` (`virt_to_gfn` on vmalloc / mapping race) already tracked in Advisory 39. |
| `xen-netback/netback.c`: `xenvif_ctrl_action`, `xenvif_ctrl_irq_fn` | PRIOR (`S3b-01` / `GX-net`) | Unbounded `req_prod` control-ring spin already tracked in Advisory 39 and `GX-net`. |
| `xen-netback/rx.c`: `xenvif_rx_data_slot`, `xenvif_rx_next_chunk`, `xenbus.c:read_xenbus_frontend_xdp` | PRIOR (`M4-03`) | `xdp-headroom == 4096` infinite loop & `xenwatch` deadlock already tracked in Advisory 06 (`11328b`). |
| `xen-netback/interface.c`: `xenvif_connect_ctrl` (`:659-662`); `xenbus.c`: `set_backend_state` (`:355-360`), `connect` (`:761-852`) | **FINDING (`EXP-U69-08f`)** / PRIOR (`S3b-02`) | `xenvif_connect_ctrl()` `err_deinit` calls `unbind_from_irqhandler()` after failed `request_threaded_irq()` (`free_irq` WARN); `set_backend_state()` switches to `Connected` even when `connect()` failed and called `xenbus_dev_fatal()`. (`vzalloc` failure leaking `ctrl_irq` was already noted in `S3b-02`.) |
| `xen-netback/interface.c`: `xenvif_up`, `xenvif_down`, `xenvif_open`, `xenvif_close`, `xenvif_get_stats`, `xenvif_get_ethtool_stats`, `xenvif_tx_credit_callback` | CLEAN | `rtnl_lock()` serializes `carrier_{on,off}` and `{open,close}`; `xenvif_down()` disables IRQs and NAPI before `timer_delete_sync(&queue->credit_timeout)`; stats readers hold `rcu_read_lock()` paired with `synchronize_net()` (XSA-531). |

### 3.5 `drivers/xen/xen-pciback/*`

| File / Function | 6.18.68 / 7.3.9 Verdict | Notes / Guard Citations |
|---|---|---|
| `xen-pciback/pciback_ops.c`: `xen_pcibk_do_one_op` (`:321-395`), `xen_pcibk_enable_msix` (`:197-253`); `xenbus.c`: `xen_pcibk_remove_device` (`:273-300`), `xen_pcibk_reconfigure` (`:362-516`); `vpci.c`: `__xen_pcibk_{get,release}_pci_dev`; `passthrough.c`: `__xen_pcibk_{get,release}_pci_dev`; `pci_stub.c`: `pcistub_put_pci_dev` (`:279-337`), `pcistub_remove` (`:650-697`) | **FINDING (`EXP-U69-02`)** | `xen_pcibk_do_one_op()` grabs raw `struct pci_dev *` without taking a lock or reference and operates on `dev`, `dev_data`, and `dev_data->config_fields` while `xen_pcibk_remove_device()` / `pcistub_put_pci_dev()` / `pcistub_remove()` concurrently resets the device, deletes/frees dynamic `config_fields` (`conf_space.c:341-353`), frees `dev_data` (`pci_stub.c:153`), disables MSI/MSI-X (racing `xen_pirq_from_irq` -> `BUG_ON(info == NULL)`), and releases the device for reuse without flushing `pdev->op_work`. |
| `xen-pciback/conf_space.c`: `valid_request`, `xen_pcibk_config_read`, `xen_pcibk_config_write`, `merge_value`, `xen_pcibk_get_interrupt_type` | CLEAN (for XSA-545) | XSA-545 validates unsigned `offset`, `size in {1,2,4}`, `offset % size == 0`, and `offset < dev->cfg_size` (since `dev->cfg_size` is 256 or 4096, `offset + size <= dev->cfg_size` holds). `merge_value` shift distance is at most 24 bits. |
| `xen-pciback/conf_space_header.c`: `command_{init,read,write}`, `bar_{init,read,write,reset,release}`, `rom_write`, `bist_write` | CLEAN | `allow_interrupt_control` check at `:107` guards `dev_data` and calls `pci_intx()`; BAR/ROM writes only allow sizing probes (`~0`) or restoring saved `bar->val`. |
| `xen-pciback/conf_space_capability.c`: `vpd_address_write`, `pm_ctrl_{init,write}`, `msi_msix_flags_write` (`allow_interrupt_control`) | CLEAN | `msi_msix_flags_write` restricts non-permissive writes under `allow_interrupt_control` (enabled by Qubes `qubes-vmm-xen` patch `0617` for HVM stubdoms) to `PCI_MSI_FLAGS_ENABLE` / `PCI_MSIX_FLAGS_ENABLE | MASKALL` with exclusiveness check via `xen_pcibk_get_interrupt_type()`. |
| `xen-pciback/pci_stub.c`: `pcistub_device_release` (`:112-164`) | **FINDING (`EXP-U69-08a`)** | Calls `kfree(dev_data); pci_set_drvdata(dev, NULL);` at `:153-154` *before* `xen_pcibk_config_free_dyn_fields(dev)` and `xen_pcibk_config_free_dev(dev)` (`:157-158`), causing both cleanup functions to early-return on `!dev_data` and leak every config-field allocation on unbind. |
| `xen-pciback/pci_stub.c`: `quirks_show` (`:1369-1411`), `conf_space_quirks.c` | **FINDING (`EXP-U69-08b`)** | `quirks_show` locks `device_ids_lock` while `pcistub_remove` locks `pcistub_devices_lock` and `pcistub_init_device` takes no lock around `xen_pcibk_quirks`. |
| `xen-pciback/xenbus.c`: `xen_pcibk_disconnect`; `pci_stub.c`: `common_process`, `init_waitqueue_head(&xen_pcibk_aer_wait_queue)`; Qubes `xen-pciback-pm-suspend.patch` | PRIOR (`M4-02`, `S3-05`, `P2-0007`, `P2-0008`) | `xen_pcibk_disconnect` IRQ/work order (`M4-02`, Advisory 31), AER disconnect UAF & waitqueue re-init (`0007`/`0008`, Advisory 48), and `xen_pcibk_suspend_noirq` NULL `dev_data` (`S3-05`, Advisory 39) are already tracked. |

### 3.6 `drivers/xen/xen-scsiback.c`

| File / Function | 6.18.68 / 7.3.9 Verdict | Notes / Guard Citations |
|---|---|---|
| `xen-scsiback.c`: `scsiback_put` (`:200-204`), `scsiback_cmd_done` (`:396-419`), `scsiback_disconnect` (`:604-612`), `scsiback_remove` (`:1268-1281`) | **FINDING (`EXP-U69-03`)** / PRIOR (`M4-05`) | `scsiback_put()` decrements `nr_unreplied_reqs` before calling `wake_up(&info->waiting_to_free)`, allowing `scsiback_remove()` to `kfree(info)` before `wake_up()` touches `info->waiting_to_free.lock` (unfixed even after `linux-next` `b1af36cb2350`; widened in 7.3.9 by `TARGET_QUEUE_COMPL`). Earlier `M4-05` issues (indirect SG validation, `disable_irq` order) are already tracked in Advisory 31 (`11331g`). |
| `xen-scsiback.c`: `scsiback_init_sring` (`:859-896`) | **FINDING (`EXP-U69-08f`)** | Calls `unbind_from_irqhandler(info->irq, info)` at `:890` after failed `request_threaded_irq()`. |
| `xen-scsiback.c`: `scsiback_add_translation_entry`, `scsiback_del_translation_entry`, `scsiback_release_translation_entry`, `scsiback_make_tpg`, `scsiback_drop_tpg` | CLEAN | `v2p_entry` uses `kref` under `v2p_lock`; `tv_tpg_fe_count` prevents dropping active nexus under `tv_tpg_mutex`. |

### 3.7 `drivers/xen/{gntdev.c, gntdev-dmabuf.c, gntalloc.c, evtchn.c, privcmd.c, privcmd-buf.c, grant-table.c, xen-front-pgdir-shbuf.c}`

| File / Function | 6.18.68 / 7.3.9 Verdict | Notes / Guard Citations |
|---|---|---|
| `privcmd.c`: `alloc_ioreq` (`:1239-1308`), `ioeventfd_interrupt` (`:1181-1221`), `privcmd_ioeventfd_assign` (`:1357-1413`) (`CONFIG_XEN_PRIVCMD_EVENTFD`) | **FINDING (`EXP-U69-06`)** | Disabled in Qubes default config (`# CONFIG_XEN_VIRTIO is not set`); coordinated with `EXP-U70` (`qubes-dev`). `alloc_ioreq()` uses `find_vma()` without checking `vm_start <= addr`, `vm_ops == &privcmd_vm_ops`, or `pages != NULL`, maps only `pages[0]` (128 `struct ioreq` entries) while allowing up to 4096 `vcpus` (124 KiB OOB in `ioeventfd_interrupt`), and does not pin `pages[0]` against `munmap()` UAF. |
| `privcmd.c`: `privcmd_ioctl_mmap_resource`, `privcmd_vm_ops` (`.mremap`/`.open`), `privcmd_ioctl_mmap` | PRIOR (`W2-4-07`, `S3b-03`, `GX-privcmd`) | Already tracked in Advisory 28, Advisory 39, `04-opus-review-s3b`, and `GX-privcmd`. Note `W2-4-08` (`irqfd_deactivate` double-free) is fixed upstream in 6.18.68 and 7.3.9 (`72a900c666ad`). |
| `privcmd-buf.c`: all functions | CLEAN | Refcounted `vma_priv->users` under `file_priv->lock`, `VM_IO | VM_DONTEXPAND`. |
| `gntdev.c`: `gntdev_ioctl_map_grant_ref`, `gntdev_mmap`, `gntdev_vma_find_normal_page`, `unmap_grant_pages`, `gntdev_ioctl_notify`, `gntdev_ioctl_grant_copy` | PRIOR (`W2-4-02`, `W2-4-03`, `S3-06`) | `S3-06` lock-order deadlock is fixed in 6.18.68 & 7.3.9 (`7620a997e485`); `W2-4-02` (`mremap` stale `pages_vm_start`) and `W2-4-03` (`unmap_data` reuse / notify race) are already tracked in Advisory 28 (`11331c`). `gntdev_ioctl_grant_copy` checked clean (`pin_user_pages_fast`, page boundary split, `batch_lock`). |
| `gntdev-dmabuf.c`: `dmabuf_exp_*`, `dmabuf_imp_*` | PRIOR (`W2-4-04`, `S3b-04`) | `6f165abe2b40` (`exp_wait_released` ref leak) is present in 6.18.68 & 7.3.9; `W2-4-04` and `S3b-04` (SG alignment/count overflow) are already tracked in Advisories 28 & 39. New `qubes-dev` commits are owned by `EXP-U70`. |
| `gntalloc.c`: `add_grefs`, `__del_gref`, `gntalloc_vma_close`, `gntalloc_mmap` | PRIOR (`W2-4-01`, `S3b-05`, `GX-misc`) | `limit`/`gref_size` unsigned & pre-check landed in 7.3.9; `W2-4-01` (wrong list in `gntalloc_vma_close`) and `S3b-05` (`add_grefs` undo leak/underflow) already tracked in Advisories 28 & 39 and `GX-misc`. |
| `evtchn.c`: `evtchn_bind_to_user`, `evtchn_ioctl`, `evtchn_read`, `evtchn_write`, `evtchn_resize_ring` | PRIOR (`W2-4-05`) | `IOCTL_EVTCHN_BIND_STATIC` clobber already tracked in Advisory 28 (`11331d`). Ring resize & `restrict_domid` verified clean. |
| `grant-table.c`: `get_free_entries*`, `gnttab_end_foreign_access`, `gnttab_handle_deferred`, `gnttab_map/unmap_refs*`, `gnttab_page_cache_*`, `gnttab_dma_{alloc,free}_pages` | CLEAN | `gnttab_unmap_refs_sync` on-stack work annotation (`704f812cdab8`) is present in 6.18.68 & 7.3.9; `qubes-dev` tail-run fixes (`e0733d3e9cde`, `7fbf96a46f3f`) noted in `linux-next`. |
| `xen-front-pgdir-shbuf.c`: `alloc_storage` (`:477-488`), `xen_front_pgdir_shbuf_alloc` (`:517-547`), `xen_front_pgdir_shbuf_free` (`:131-143`) | **FINDING (`EXP-U69-08c`)** | `alloc_storage()` zero-initializes `buf->grefs` (`0 != INVALID_GRANT_REF`); on OOM in `alloc_storage()` or `grant_references()`, `xen_front_pgdir_shbuf_free()` calls `gnttab_end_foreign_access(0, NULL)` `num_grefs` times (sibling of Advisory 48 `0011`/`0012`). |

## Resume of 17 Dec 2026 (Claude Opus 5.5): checks that held, with the guard that holds them

Kernels read: Linux 6.18.68 with the qubes-linux-kernel stable-6.18 patches (bca48be27d32) and Linux 7.3.9. The shipped VM kernel on the bare-metal host, 6.18.66-2, is 6.18.66 plus the XSA-544 and XSA-546 patches (qubes-linux-kernel 733174787f5f). Every function named below is byte-identical in 6.18.68 and 7.3.9 unless the line says otherwise.

### xen-netback: zerocopy completions that the teardown already waits for

- **Local delivery in the net qube.** `ip_local_deliver_finish()` (6.18.68 net/ipv4/ip_input.c:235, 7.3.9 :237) and `ip6_input_finish()` call `skb_orphan_frags_rx()` before any socket sees the packet. The copy runs `xenvif_zerocopy_callback()` in the receive softirq. A softirq is an RCU read-side critical section, and `xenvif_disconnect_queue()` calls `netif_napi_del()`, which calls `synchronize_net()`, after stopping the dealloc thread and before `vfree(vif->queues)`. So these completions finish before the queue memory goes away. Live check on the shipped 6.18.66-2 VM kernel (bare metal, perf2bm): 20,000 of 20,000 completions ran in softirq (`ip_local_deliver_finish` -> `skb_copy_ubufs` -> `xenvif_zerocopy_callback`).
- **Traffic to another qube with the default firewall.** The `qubes` table drops it in the forward hook, in softirq. Live: 20,000 of 20,000 completions in softirq.
- **Forwarding to the net qube's uplink.** In sys-firewall the uplink is netfront with untrusted-backend bouncing, so `bounce_skb()` copies and the original skb is freed in `xennet_start_xmit()` with bottom halves disabled. In sys-net the NIC's transmit completion runs in NAPI. Both are RCU read-side contexts (source reading; not traced live).
- **Taps and tun.** `deliver_skb()` and `dev_queue_xmit_nit()` orphan for packet sockets; `tun_net_xmit()` orphans with bottom halves disabled.

The one context these guards don't cover is a completion from a task: the receiving vif's RX kthread (`xenvif_rx_copy_flush()` -> `__skb_queue_purge()`), reached when the net qube forwards a qube's packets to another qube (the documented inter-qube rule, or bridging). That is finding-01.

### xen-pciback: why finding-02 is not a use-after-free on the default path

- `xen_pcibk_do_one_op()` uses the `pci_dev` returned by `xen_pcibk_get_pci_dev()` after the backend's list lock is dropped, while `xen_pcibk_remove_device()` (reconfigure) can run `pcistub_put_pci_dev()` on it. The `pci_dev` and its `xen_pcibk_dev_data` stay allocated while the device is bound to pciback: `pcistub_put_pci_dev()` resets the device, restores its saved state and frees only the dynamic config fields that an administrator added through the `quirks` sysfs file (`xen_pcibk_config_free_dyn_fields()` frees only fields with a `clean` hook). `dev_data` is freed only by `pcistub_device_release()`, after `pcistub_remove()` (dom0 unbinding the device from pciback, which prints a warning when the device is still in use).
- Full teardown is ordered: `xen_pcibk_disconnect()` unbinds the event channel, then `flush_work(&pdev->op_work)`, then unmaps the shared page, all under `pdev->dev_lock`.

### Other items read in this resume

- **xen-scsiback `scsiback_put()` / `scsiback_disconnect()` / `scsiback_remove()`**: same as 6.18.68 in 7.3.9. The decrement-then-wake pattern is there (finding-03); the module is built in Qubes kernels but no PV SCSI device is configured by Qubes.
- **xen-blkback barrier drain**: `xen_blk_drain_io()` publishes `blkif->drain` before reading `ring->inflight` (smp_mb) and waits on the per-blkif completion; the per-blkif `drain` flag shared by all rings is finding-07 (ordering of the guest's own requests only).
- **xen-netback GSO type** (finding-04): `xenvif_set_skb_gso()` accepts only TCPv4 and TCPv6; a TCP GSO type on a UDP packet makes `skb_tcp_all_headers()` read inside the frontend's own copied header, and the UDP GSO code rejects the packet later. No access outside the skb was found.
- **XSA-546 and XSA-547 fixes** are in 6.18.68 and 7.3.9 (`fe_mcast_lock` in `xenvif_mcast_add()`/`xenvif_mcast_del()`, hash reset in `xenvif_deinit_hash()` after the control IRQ is unbound); 6.18.66-2 carries XSA-546 as a Qubes patch and not XSA-547, as maintainers said on qubes-linux-kernel#1427.
