# Saturation Lane S3b — 100% Line-by-Line Xen Kernel Driver Coverage Ledger

Date: 2026-12-04 · Lane: `/srv/qubes-lab/runs/saturation-20261204/lane-s3b/` · Findings: `findings.md`

## 1. Baselines, Provenance & `.config` Verification

| Item | Value | How verified |
|---|---|---|
| Baseline tree (`s3b-baseline`) | `1e27e10999c4844c9ee27591f4582dbffeb24203` (`lane-s3/src` `fix/security-hardening`) | Linux `6.18.65` + 18 Qubes `stable-6.18` patches + all 14 verified tracker patches (`11315`, `11328a..c`, `11329a..d`, `11331b..g`) + Lane S3 `K1`–`K3`; cloned with `git clone --shared` into `lane-s3b/src` (`lane-s3/` untouched) |
| Lane S3b fix branch (`fix/security-hardening`) | `33b081b2fc095f975c687174ab30041f3e82e2ee` (`s3b-baseline` + `KB1`..`KB7`) | 7 minimal commits exported to `patches/0001-*.patch` .. `0007-*.patch`; every commit builds cleanly with `-Wall -Wextra -Wno-unused-parameter -Werror` (`logs/kbuild-post-KB1-KB7.log`) |
| Official Qubes `.config` | `/boot/config-6.18.65-1.qubes.fc41.x86_64` + `qubes-linux-kernel` `stable-6.18` `config-base` / `config-qubes` | Verified every `CONFIG_XEN*` symbol; notably **`CONFIG_XEN_GNTDEV_DMABUF=y`** and **`CONFIG_XEN_GRANT_DMA_ALLOC=y`** are explicitly enabled in `config-qubes` and shipped in `xen-gntdev.ko`, while `# CONFIG_XEN_VIRTIO is not set` leaves `CONFIG_XEN_PRIVCMD_EVENTFD` unset |
| Upstream Linux comparison | `v7.4-rc5-288-g007722b8211` (`lane-s3/mainline`) | Checked every newly found issue (`S3b-01` .. `S3b-07`) against mainline `HEAD`; all 7 are still unpatched in `v7.4-rc5` |
| Total Xen lines read line-by-line | **26,707 lines** across **33 files** (`26,820` post-fix) | Every assigned `"D"` and `"T"` Xen driver file in Lane S3 upgraded to **`L`** (100% line-by-line read), including companion `.h` headers and `drivers/xen/grant-table.c` |

Review depth legend: **L** = read 100% line by line in `s3b-baseline` (zero `"D"` or `"T"` entries remain for any Xen driver file).

## 2. Qubes 6.18.65 `.config` Summary for Audited Xen Subsystems

| Kconfig Symbol | Value in `config-6.18.65-1.qubes.fc41.x86_64` | Shipped Artifact / Notes |
|---|---|---|
| `CONFIG_XEN` / `CONFIG_XEN_DOM0` / `CONFIG_XEN_BACKEND` | `y` / `y` / `y` | Built into `vmlinux` (`grant-table.o`, `events/`, `xenbus/`) |
| `CONFIG_XEN_PV` / `CONFIG_XEN_PVHVM` / `CONFIG_XEN_PVH` / `CONFIG_XEN_AUTO_XLATE` | `y` / `y` / `y` / `y` | PV (`dom0`), PVH (`sys-net-dm`/`sys-usb-dm` stubdomains & PVH qubes), and HVM paths are all compiled in |
| `CONFIG_XEN_UNPOPULATED_ALLOC` | `y` | Used by `privcmd`, `gntdev`, `xenbus_client` HVM/PVH grant/foreign page mappings |
| `CONFIG_XEN_BLKDEV_BACKEND` | `m` | `xen-blkback.ko` (`blkback.o` + `xenbus.o`) |
| `CONFIG_XEN_NETDEV_BACKEND` | `m` | `xen-netback.ko` (`netback.o` + `rx.o` + `interface.o` + `xenbus.o` + `hash.o`), active in `sys-net`, `sys-firewall`, `sys-whonix` |
| `CONFIG_XEN_SCSI_BACKEND` | `m` | `xen-scsiback.ko` (shipped in `kernel-modules`, not instantiated by default Qubes toolstack) |
| `CONFIG_XEN_DEV_EVTCHN` | `m` | `xen-evtchn.ko` (`/dev/xen/evtchn`) |
| `CONFIG_XEN_PRIVCMD` | `m` | `xen-privcmd.ko` (`privcmd.o` + `privcmd-buf.o`: `/dev/xen/privcmd`, `/proc/xen/privcmd`, `/dev/xen/hypercall`) |
| `CONFIG_XEN_PRIVCMD_EVENTFD` | *not set* | Depends on `CONFIG_XEN_VIRTIO` (`# CONFIG_XEN_VIRTIO is not set` in `config-qubes`); `privcmd.c:898-1500` is compiled out |
| `CONFIG_XEN_GRANT_DEV_ALLOC` | `m` | `xen-gntalloc.ko` (`/dev/xen/gntalloc`, used across Qubes VMs/dom0 by `libvchan` / `qrexec` / `qubes-gui`) |
| `CONFIG_XEN_GNTDEV` | `m` | `xen-gntdev.ko` (`/dev/xen/gntdev`) |
| **`CONFIG_XEN_GNTDEV_DMABUF`** | **`y`** | **Enabled in `config-qubes`!** Compiles `gntdev-dmabuf.o` directly into `xen-gntdev.ko` (`EXP_FROM_REFS` is PVH/HVM-only; `IMP_TO_REFS` runs on both PV and PVH/HVM) |
| `CONFIG_XEN_GRANT_DMA_ALLOC` | `y` | Enabled in `config-qubes`; compiles `gnttab_dma_{alloc,free}_pages()` in `grant-table.c` and DMA backing in `gntdev.c` |
| `CONFIG_XEN_XENBUS_FRONTEND` | `y` | Built into `vmlinux` (`xenbus_probe_frontend.o`) |
| `CONFIG_PANIC_ON_OOPS` | `y` | Kernel oops (`BUG_ON`, `#DE`, bad pointer deref) panics the affected domain |

## 3. Line-by-Line Audit Ledger (All Xen Kernel Driver Files)

*Note on tree paths:* Linux places `xen-blkback` at `drivers/block/xen-blkback/` and `xen-netback` at `drivers/net/xen-netback/` (listed in shorthand as `drivers/xen/xen-{blk,net}back/` in the task brief). Exact tree paths and line counts are recorded below.

| File Path (in `src/`) | Prev Depth (Lane S3) | New Depth | Lines (`s3b-baseline` → patched) | Qubes `.config` | Line-by-Line Audit Result |
|---|---|---:|---:|---|---|
| `drivers/block/xen-blkback/blkback.c` | T | **L** | 1,575 → 1,575 | `CONFIG_XEN_BLKDEV_BACKEND=m` | Clean (`dispatch_rw_block_io`, `xen_blkbk_parse_indirect`, `xen_blkbk_map/unmap` batching, persistent grant rbtree/LRU purge, barrier drain `smp_mb()` all verified line-by-line) |
| `drivers/block/xen-blkback/xenbus.c` | T/D | **L** | 1,206 → 1,207 | `CONFIG_XEN_BLKDEV_BACKEND=m` | **`S3b-07`** (`KB7`: premature `ring->active = true` caused guest-triggerable `WARN_ON` on failed `connect_ring()`; partial `kthread_run` failure left dangling `ring->xenblkd` pointer). `11315` `dev` refcounting & `rings_lock` verified clean |
| `drivers/block/xen-blkback/common.h` | T/D | **L** | 399 → 399 | `CONFIG_XEN_BLKDEV_BACKEND=m` | Clean (32/64/native ABI request layouts, `MAX_INDIRECT_SEGMENTS=256`, `MAX_INDIRECT_PAGES=8` verified against `blkif.h`) |
| `drivers/net/xen-netback/netback.c` | T/D | **L** | 1,806 → 1,818 | `CONFIG_XEN_NETDEV_BACKEND=m` | **`S3b-01`** (`KB1`: `xenvif_ctrl_action()` lacked `RING_REQUEST_PROD_OVERFLOW` check and bounded loop/disconnect exit in `SCHED_FIFO` IRQ thread). TX slot counting, `frag_list` coalescing, zerocopy callbacks, and `11328a` mcast locking verified clean |
| `drivers/net/xen-netback/rx.c` | D | **L** | 700 → 700 | `CONFIG_XEN_NETDEV_BACKEND=m` | Clean (`11328b` per-SKB `xdp_headroom` snapshot, slot availability calculation, grant-copy batching, stall/carrier state machine, expired SKB drop verified line-by-line) |
| `drivers/net/xen-netback/interface.c` | D | **L** | 857 → 868 | `CONFIG_XEN_NETDEV_BACKEND=m` | **`S3b-01`** (`KB1`: `xenvif_disconnect_ctrl()` quiesce before unbind) + **`S3b-02`** (`KB2`: `xenvif_select_queue()` synchronized under `vif->hash.lock`). Queue setup/teardown and RCU stats verified clean |
| `drivers/net/xen-netback/xenbus.c` | T/D | **L** | 1,197 → 1,198 | `CONFIG_XEN_NETDEV_BACKEND=m` | **`S3b-02`** (`KB2`: `connect()` now allocates `vif->queues` and sets `num_queues` before `connect_ctrl_ring()`, avoiding `ctrl_irq` leak on `vzalloc` failure). XSA-526/531 teardown order verified clean |
| `drivers/net/xen-netback/hash.c` | D | **L** | 482 → 523 | `CONFIG_XEN_NETDEV_BACKEND=m` | **`S3b-02`** (`KB2`: `xenvif_set_hash_mapping()` called `virt_to_gfn()` on `kvzalloc`/`vmalloc`-backed `netdev_priv` and wrote unvalidated queue IDs into `vif->hash.mapping`; `xenvif_set_hash_mapping_size()` updated `size` before `memset`). `11328c` key/cache fixes verified clean |
| `drivers/net/xen-netback/common.h` | D | **L** | 444 → 446 | `CONFIG_XEN_NETDEV_BACKEND=m` | Updated for `KB1`/`KB2` (`ctrl_disconnecting`, `hash.lock`); all struct/CB sizes (`BUILD_BUG_ON` against `skb->cb`) verified clean |
| `drivers/xen/xen-scsiback.c` | D | **L** | 1,930 → 1,930 | `CONFIG_XEN_SCSI_BACKEND=m` | Clean on guest memory safety (`11331g` indirect SG validation, `READ_ONCE` single-fetch, IRQ drain, tag/v2p kref ordering verified); 3 non-security/root-only informational notes recorded in `findings.md` |
| `drivers/xen/evtchn.c` | D | **L** | 740 → 740 | `CONFIG_XEN_DEV_EVTCHN=m` | Clean with `11331d` applied (`restrict_domid` enforcement, ring resize power-of-two wrap copy, `bind_mutex`/`ring_cons_mutex`/`ring_prod_lock` hierarchy verified); 1 root-only shared-static `disable_irq` note recorded in `findings.md` |
| `drivers/xen/privcmd.c` | D | **L** | 1,785 → 1,799 | `CONFIG_XEN_PRIVCMD=m` (`EVENTFD=n`) | **`S3b-03`** (`KB3`: whole-VMA `mremap` bypassed XSA-487 `.may_split`, causing UAF/double-free in `privcmd_close()`; `privcmd_ioctl_mmap()` lacked `privcmd_vm_ops` check, tripping `BUG_ON` in `xen_remap_pfn()` on PV). `11331e` `mmap_resource` & `dm_op` pinning verified clean; lines `898–1500` (`CONFIG_XEN_PRIVCMD_EVENTFD`) also read line-by-line and confirmed compiled out in Qubes |
| `drivers/xen/privcmd-buf.c` | D | **L** | 192 → 192 | `CONFIG_XEN_PRIVCMD=m` | Clean (`file_priv->lock`, `vma_priv->users` refcounting across VMA split/close, `VM_IO | VM_DONTEXPAND`, partial `alloc_page` rollback verified line-by-line) |
| `drivers/xen/privcmd.h` | — | **L** | 6 → 6 | `CONFIG_XEN_PRIVCMD=m` | Clean (extern declarations only) |
| `drivers/xen/gntalloc.c` | D | **L** | 616 → 622 | `CONFIG_XEN_GRANT_DEV_ALLOC=m` | **`S3b-05`** (`KB5`: `add_grefs()` error path leaked `gref->page` when `gnttab_grant_foreign_access()` failed and subtracted `op->count + 1` from `gref_size`, underflowing `gref_size` and wedging `/dev/xen/gntalloc` with `-ENOSPC`). `11331b` per-VMA `grefs[]` verified clean |
| `drivers/xen/gntdev.c` | T/D | **L** | 1,386 → 1,386 | `CONFIG_XEN_GNTDEV=m` | Clean on memory safety (`11331c` `get_unmapped_area` pre-flight `mremap` rejection, `.may_split`/`.mremap`, `reapable_maps` VMA index pinning, per-offset `unmap_data[]`, `grant_copy` user page pinning verified; upstream `6.18.66` local `priv->lock` `copy_to_user` deadlock already tracked in `S3-06`) |
| `drivers/xen/gntdev-dmabuf.c` | T/D | **L** | 841 → 860 | `CONFIG_XEN_GNTDEV=m`, **`CONFIG_XEN_GNTDEV_DMABUF=y`** | **`S3b-04`** (`KB4`: `dmabuf_imp_to_refs()` only checked `sgt->sgl->offset` and `dmabuf->size`, overflowing `gfns[count]` on multi-segment sub-page SG tables or granting RW access to `GFN 0` on short DMA tables; widened `<< PAGE_SHIFT` shifts to `size_t`). `11331c` + `6f165abe2b` verified clean |
| `drivers/xen/gntdev-dmabuf.h` | T/D | **L** | 33 → 33 | `CONFIG_XEN_GNTDEV_DMABUF=y` | Clean |
| `drivers/xen/gntdev-common.h` | T/D | **L** | 108 → 108 | `CONFIG_XEN_GNTDEV=m` | Clean (`11331c` struct layout verified) |
| `drivers/xen/grant-table.c` | D | **L** | 1,699 → 1,699 | `CONFIG_XEN=y` (`obj-y`) | Clean (v1/v2 grant ops, free bitmap/seq allocator, deferred foreign-access timer, `gnttab_page_cache`, `gnttab_map/unmap_refs_async`, `gnttab_dma_{alloc,free}_pages` verified; `6.18.66` partial-failure tweak already noted in `S3-06`) |
| `drivers/xen/events/events_base.c` | T/D | **L** | 2,413 → 2,413 | `CONFIG_XEN=y` (`obj-y`) | Clean (`11315` `interdomain` device pinning across `delayed_free_irq`/`rebind_evtchn_irq` and `11331d` `kfree_rcu`/`eoi_list_lock`/`evtchn_make_refcounted` verified across all 2,413 lines) |
| `drivers/xen/events/events_fifo.c` | D | **L** | 440 → 440 | `CONFIG_XEN=y` (`obj-y`) | Clean (FIFO control block, `BM()`/`EVTCHN_FIFO_BIT()` 64-bit alignment, `sync_try_cmpxchg` `clear_masked_cond`/`clear_linked`, resume handling verified) |
| `drivers/xen/events/events_2l.c` | D | **L** | 384 → 384 | `CONFIG_XEN=y` (`obj-y`) | Clean (2-level pending/mask bitmaps, round-robin `start_word_idx`/`start_bit_idx` scan, HVM unmask fallback verified) |
| `drivers/xen/events/events_internal.h` | D | **L** | 110 → 110 | `CONFIG_XEN=y` (`obj-y`) | Clean |
| `drivers/xen/xenbus/xenbus_client.c` | T/D | **L** | 974 → 974 | `CONFIG_XEN=y` (`obj-y`) | Clean (`__xenbus_switch_state` vanished-device guard, `xenbus_setup_ring` `is_vmalloc_addr` handling, `xenbus_map_ring_{pv,hvm}` / `xenbus_unmap_ring_{pv,hvm}` leak guards on failed unmap verified) |
| `drivers/xen/xenbus/xenbus_comms.c` | D | **L** | 483 → 483 | `CONFIG_XEN=y` (`obj-y`) | Clean (`check_indexes`, `XENSTORE_PAYLOAD_MAX` cap, NUL-termination `state.body[state.msg.len] = '\0'`, `xs_response_mutex` save/restore serialization verified) |
| `drivers/xen/xenbus/xenbus_dev_frontend.c` | D | **L** | 724 → 730 | `CONFIG_XEN=y` (`obj-y`) | **`S3b-06`** (`KB6`: `XS_TRANSACTION_END` with `tx_id == 0` or pipelined duplicate `XS_TRANSACTION_END` hit `WARN_ON(!trans)` and `goto out` in `xenbus_dev_queue_reply()`, leaking `req->body`, `req`, and pinning `xenbus_file_priv`). Partial-write framing and watch `memchr` checks verified clean |
| `drivers/xen/xenbus/xenbus_dev_backend.c` | D | **L** | 134 → 134 | `CONFIG_XEN_BACKEND=y` | Clean (`CAP_SYS_ADMIN` gated on `open`, `ioctl`, and `mmap`; `size <= PAGE_SIZE` & `vm_pgoff == 0` verified) |
| `drivers/xen/xenbus/xenbus_probe.c` | T/D | **L** | 1,128 → 1,128 | `CONFIG_XEN=y` (`obj-y`) | Clean (Qubes backports `82169dace4`/`e2dcf90655`/`b143433180`/`c76cbf348c`, `vanished` handling, `reclaim_sem` serialization verified) |
| `drivers/xen/xenbus/xenbus_probe_backend.c` | D | **L** | 316 → 316 | `CONFIG_XEN_BACKEND=y` | Clean (`backend_bus_id` bounds, `frontend_will_handle` pending watch coalescing, `reclaim_sem` trylock shrinker verified) |
| `drivers/xen/xenbus/xenbus_probe_frontend.c` | T/D | **L** | 520 → 520 | `CONFIG_XEN_XENBUS_FRONTEND=y` | Clean (`frontend_bus_id` length/slash validation, Qubes `xen_use_suspend` resume hook, kdump/kexec frontend reset verified) |
| `drivers/xen/xenbus/xenbus_xs.c` | D | **L** | 938 → 938 | `CONFIG_XEN=y` (`obj-y`) | Clean (`xs_state_users` suspend barrier, `xenwatch_mutex` self-deadlock check on `unregister_xenbus_watch`, `xenbus_scanf`/`xenbus_gather` `vsscanf` 0-match handling verified; trusted-xenstored `split()` note as in Lane S3) |
| `drivers/xen/xenbus/xenbus.h` | D | **L** | 141 → 141 | `CONFIG_XEN=y` (`obj-y`) | Clean |

## 4. Remaining Scope Notes

- Every Xen driver file in Lane S3's ledger (items 1–5 plus companion headers and `grant-table.c`, 33 files / 26,707 lines) is now at **`L`** (100% line-by-line read).
- Non-Xen entries in Lane S3's ledger (`drivers/usb/usbip/*` and `v4l2loopback`) were outside Lane S3b's Xen driver assignment.
- Consistent with workspace rules for this lane, dom0 and live lab VMs were not touched; all verification is strict `-Werror` Kbuild + source-bound ASan/UBSan/LSan unit testing (`PRE FAIL -> POST PASS`).
