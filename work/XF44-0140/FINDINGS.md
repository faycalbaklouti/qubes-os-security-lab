# Findings: X44-0140 (`xen/common/ioreq.c:1-1452`, tree `r44`)

## LEAD X44-0140-01 | xen/common/ioreq.c:476 | ioreq_server_alloc_pages() calls ioreq_server_free_mfn() on guest-GFN page after -EPERM, freeing RAM page while mapped R/W in EPT/IOMMU

- **Path from attacker to line:**
  1. Attacker (compromised PV64 Linux stubdomain holding `XSM_DM_PRIV` over its paired HVM qube `d`) creates an ioreq server via `HYPERVISOR_dm_op(XEN_DMOP_create_ioreq_server)` -> `dm_op()` (`xen/arch/x86/hvm/dm.c:355-365, 621`) -> `ioreq_server_dm_op()` (`xen/common/ioreq.c:1356`) -> `ioreq_server_create()` (`xen/common/ioreq.c:643-700`).
  2. Attacker maps a legacy guest GFN (`p2m_ram_rw` page owned by `d`) onto `s->ioreq` via `HYPERVISOR_dm_op(XEN_DMOP_get_ioreq_server_info)` with `flags = 0` -> `ioreq_server_dm_op()` (`1373`) -> `ioreq_server_get_info()` (`766`) -> `arch_ioreq_server_map_pages()` (`xen/arch/x86/hvm/ioreq.c:209`) -> `hvm_map_ioreq_gfn()` (`xen/arch/x86/hvm/ioreq.c:160-166`) -> `prepare_ring_for_helper()` (`xen/common/memory.c:2124-2154`). Now `s->ioreq.gfn != INVALID_GFN`, `s->ioreq.page != NULL` (`count_info == PGC_allocated | 2`, `type_info == PGT_writable_page | 1`), and the GFN remains mapped R/W in `d`'s EPT/P2M (and IOMMU if passthrough is active).
  3. Attacker calls `HYPERVISOR_memory_op(XENMEM_acquire_resource)` with `type = XENMEM_resource_ioreq_server`, `domid = d`, `id = id`, `frame = 1`, `nr_frames = 1` -> `acquire_resource()` (`xen/common/memory.c:1411, 1433, 1437, 1480`) -> `_acquire_resource()` (`1389`) -> `acquire_ioreq_server()` (`1335`) -> `ioreq_server_get_frame()` (`xen/common/ioreq.c:811`) -> `ioreq_server_alloc_pages()` (`467-480`) -> `ioreq_server_alloc_mfn(s, false)` (`261-277`, returns `-EPERM`) -> `ioreq_server_free_mfn(s, false)` (`477`, `309-324`).

- **What the attacker controls and what goes wrong:**
  The stubdomain controls the hypercall sequence (calling `XEN_DMOP_get_ioreq_server_info` without `XEN_DMOP_no_gfns`, then `XENMEM_acquire_resource`). In `ioreq_server_alloc_mfn()` (`xen/common/ioreq.c:266-277`), an already-mapped GFN page returns `-EPERM`:
  ```c
      if ( iorp->page )
      {
          if ( !gfn_eq(iorp->gfn, INVALID_GFN) )
              return -EPERM;

          return 0;
      }
  ```
  In `ioreq_server_alloc_pages()` (`xen/common/ioreq.c:467-480`), any non-zero `rc` unconditionally calls `ioreq_server_free_mfn(s, false)`:
  ```c
  static int ioreq_server_alloc_pages(struct ioreq_server *s)
  {
      int rc;

      rc = ioreq_server_alloc_mfn(s, false);

      if ( !rc && (s->bufioreq_handling != HVM_IOREQSRV_BUFIOREQ_OFF) )
          rc = ioreq_server_alloc_mfn(s, true);

      if ( rc )
          ioreq_server_free_mfn(s, false);

      return rc;
  }
  ```
  `ioreq_server_free_mfn()` (`xen/common/ioreq.c:309-324`) does not check `gfn_eq(iorp->gfn, INVALID_GFN)` (unlike `hvm_unmap_ioreq_gfn()` at `xen/arch/x86/hvm/ioreq.c:128`):
  ```c
  static void ioreq_server_free_mfn(struct ioreq_server *s, bool buf)
  {
      struct ioreq_page *iorp = buf ? &s->bufioreq : &s->ioreq;
      struct page_info *page = iorp->page;

      if ( !page )
          return;

      iorp->page = NULL;

      unmap_domain_page_global(iorp->va);
      iorp->va = NULL;

      put_page_alloc_ref(page);
      put_page_and_type(page);
  }
  ```
  Because `page` was mapped from `d`'s guest RAM by `prepare_ring_for_helper()`, its `count_info` is `PGC_allocated | 2` (1 from `d`'s physmap allocation, 1 from `prepare_ring_for_helper()`). `put_page_alloc_ref(page)` clears `_PGC_allocated` (passing `BUG_ON(count <= 1)` because count is 2) and decrements count to 1; `put_page_and_type(page)` drops type count to 0 and refcount to 0, invoking `free_domheap_pages(page, 0)` and returning the physical MFN to Xen's global free pool while `s->ioreq.gfn` remains mapped `p2m_ram_rw` in `d`'s EPT/P2M and IOMMU. Destroying the server then cleanly recycles the GFN slot (`destroy_ring_for_helper` is a no-op when `*va == NULL`), leaving a live R/W EPT/IOMMU mapping to a freed physical frame that Xen can reallocate to Xen heap, dom0, or another qube. Alternatively, calling `XEN_DMOP_set_ioreq_server_state(enabled=1)` after the `-EPERM` hits `hvm_remove_ioreq_gfn()` (`xen/arch/x86/hvm/ioreq.c:182-184`) with `iorp->gfn != INVALID_GFN` and `iorp->page == NULL`/`iorp->va == NULL`, crashing Xen immediately at `clear_page(NULL)`. If `s` was already enabled when `acquire_resource` was called, `ioreq_server_free_mfn()` also clears `s->ioreq.va = NULL` without `domain_pause(d)`.

- **Preconditions under Qubes defaults:**
  Any HVM qube with a PV64 Linux stubdomain (`sys-net`, `sys-usb`, or any HVM AppVM). `CONFIG_IOREQ_SERVER=y`, `CONFIG_HVM=y`, `CONFIG_PV=y`, `# CONFIG_XSM is not set` (dummy policy grants `XSM_DM_PRIV` when `current->domain->target == d`), `arch_acquire_resource_check(currd)` returns `true` for PV64 stubdomains (`xen/arch/x86/mm/p2m-basic.c:224`). `libxl` pre-populates the target's `ioreq_gfn` pool (`HVM_PARAM_NR_IOREQ_SERVER_PAGES` + legacy PFNs), and QEMU uses at most 1 of 8 server slots. No unknowns remain.

- **Decisive observation for a lab test:**
  From a non-control PV64 stubdomain paired with an HVM target `d`, observe `d->tot_pages` and the P2M type of the returned `ioreq_gfn` before and after `XEN_DMOP_create_ioreq_server` -> `XEN_DMOP_get_ioreq_server_info(flags=0)` -> `XENMEM_acquire_resource(XENMEM_resource_ioreq_server, frame=1, nr_frames=1)`: `acquire_resource` returns `-EPERM`, `d->tot_pages` drops by 1 (the underlying MFN is freed to Xen's allocator), while `ioreq_gfn` still reports `HVMMEM_ram_rw` in `d`'s P2M.

- **Duplicate search:**
  - `git log -L 467,480:xen/common/ioreq.c` and `309,324:xen/common/ioreq.c` on newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`): last touched by `ed52180b22` (2021 rename); **NOT fixed** in `dev-qubes` HEAD or any Xen branch.
  - `xsa-history.tsv`: `XSA-276` (`f6b6ae78679b`) added `put_page_alloc_ref()` to `ioreq_server_free_mfn()` without checking `iorp->gfn == INVALID_GFN`, introducing this exact UAF path. No XSA fixes it.
  - Tracker grep (`/srv/qubes-lab/tracker`): **ALREADY KNOWN** in tracker as `EXP-U19-01` / `XEN-KITS-ioreq` (`proofs/xenproject__xen__ioreq-alloc-pages-free-gfn/README.md`, live-verified in nested Xen on 2026-12-13, still unfixed upstream).

- **r43 tree comparison:**
  `r43` (`Xen 4.19.6-9`) has the byte-identical `xen/common/ioreq.c` (0 lines changed), so `r43` is equally vulnerable.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/ioreq.c:ioreq_server_alloc_pages` and `similar r44:xen/common/ioreq.c:ioreq_server_free_mfn`: checked top hits `xen/arch/x86/hvm/ioreq.c:arch_ioreq_server_map_pages` (`205-218`), `hvm_unmap_ioreq_gfn` (`124-136`), `hvm_map_ioreq_gfn` (`138-172`), `xen/common/memory.c:acquire_ioreq_server` (`1314-1347`). Verified the symmetric reverse path (`acquire_resource` followed by `get_ioreq_server_info`) is NOT vulnerable because `hvm_unmap_ioreq_gfn()` checks `if ( gfn_eq(iorp->gfn, INVALID_GFN) ) return;` at line `128`.
  - `xenidx.py query --tree r44 "error cleanup frees a page mapped from guest GFN with put_page_alloc_ref"`: checked `xen/include/xen/mm.h:put_page_alloc_ref`, `xen/common/memory.c:guest_remove_page`, `xen/arch/x86/mm.c:cleanup_page_mappings`, `xen/arch/x86/hvm/emulate.c:hvmemul_release_page`; no other ioreq-like double-ownership bug found in those hits.

- **Confidence:** `high` — every step is deterministic, verified line-by-line across `memory.c`, `ioreq.c`, `x86/hvm/ioreq.c`, `page_alloc.c`, and `mm.h`, and independently corroborates prior live verification (`EXP-U19-01`).

---

## LEAD X44-0140-02 | xen/common/ioreq.c:764 | ioreq_server_get_info() maps and rolls back s->ioreq.va without checking s->enabled or pausing target, causing live NULL deref in wait_for_io()/ioreq_send() and page UAF (survives fefe9682f9)

- **Path from attacker to line:**
  1. Compromised PV64 stubdomain creates server `s` with `handle_bufioreq = HVM_IOREQSRV_BUFIOREQ_LEGACY (1)` (`XEN_DMOP_create_ioreq_server`), maps an I/O range (`XEN_DMOP_map_io_range_to_ioreq_server`), and enables `s` BEFORE mapping pages via `XEN_DMOP_set_ioreq_server_state(enabled=1)` -> `ioreq_server_set_state()` (`989-1021`) -> `ioreq_server_enable()` (`539-559`). `arch_ioreq_server_enable()` is a no-op (`gfn == INVALID_GFN`), and `s->enabled` becomes `true` with `s->ioreq.va == NULL`.
  2. **(A) New concurrent rollback race (survives upstream `fefe9682f9`):** Stubdomain first consumes all but 1 GFN from `d->arch.hvm.ioreq_gfn.{mask,legacy_mask}` using up to 5 sibling ioreq servers (within `MAX_NR_IOREQ_SERVERS = 8`). While a running target HVM vCPU repeatedly accesses `s`'s mapped I/O range (entering `hvmemul_do_io()` -> `ioreq_server_select()` -> `ioreq_send()` at `ioreq.c:1249` and `hvm_do_resume()` -> `vcpu_ioreq_handle_completion()` at `ioreq.c:211` -> `wait_for_io()` at `ioreq.c:154` without holding `d->ioreq_server.lock`), the stubdomain loops `XEN_DMOP_get_ioreq_server_info(s, flags=0)` -> `ioreq_server_dm_op()` (`1373`) -> `ioreq_server_get_info()` (`764-769`) -> `arch_ioreq_server_map_pages(s)` (`xen/arch/x86/hvm/ioreq.c:205-218`):
     - `hvm_map_ioreq_gfn(s, false)` (`160-166`) succeeds with the 1 remaining GFN and writes `s->ioreq.va = va` (`prepare_ring_for_helper`, `xen/common/memory.c:2150`).
     - `hvm_map_ioreq_gfn(s, true)` (`212`) fails with `-ENOMEM` (0 GFNs left).
     - `hvm_unmap_ioreq_gfn(s, false)` (`215`, `124-136`) calls `destroy_ring_for_helper(&s->ioreq.va, s->ioreq.page)` (`xen/common/memory.c:2062-2064`), which calls `unmap_domain_page_global(va)`, `put_page_and_type(page)`, sets `s->ioreq.va = NULL`, and returns the GFN to `ioreq_gfn.mask` — all **without `domain_pause(d)`**.
  3. **(B) Sibling unlocked `get_frame` / `alloc_mfn` race:** Calling `XENMEM_acquire_resource` -> `ioreq_server_get_frame()` (`811`) while `s->enabled == true` likewise omits `domain_pause(d)` and publishes `iorp->va = __map_domain_page_global(page)` at `ioreq.c:294` before `clear_page(iorp->va)` at `ioreq.c:299`, and unmaps `s->ioreq.va` live on `bufioreq` allocation failure (`477`).
  4. **(C) Legacy GFN P2M re-insertion UAF (`#11325`):** If `get_info()` succeeds while `s->enabled == true`, `hvm_remove_ioreq_gfn()` never ran, so `s->ioreq.gfn` stays in `d`'s P2M; `XENMEM_decrease_reservation(ioreq_gfn)` drops `PGC_allocated`, and `destroy`/`disable` calls `hvm_add_ioreq_gfn()` which re-inserts the unallocated MFN back into `d`'s P2M as `p2m_ram_rw`.

- **What the attacker controls and what goes wrong:**
  `ioreq_server_enable()` (`xen/common/ioreq.c:539-559`) sets `s->enabled = true` without requiring mapped pages, and `ioreq_server_get_info()` (`xen/common/ioreq.c:764-769`) maps/unmaps pages without checking `s->enabled` or calling `domain_pause(d)`:
  ```c
      if ( ioreq_gfn || bufioreq_gfn )
      {
          rc = arch_ioreq_server_map_pages(s);
          if ( rc )
              goto out;
      }
  ```
  And in `ioreq_server_alloc_mfn()` (`xen/common/ioreq.c:294-299`):
  ```c
      iorp->va = __map_domain_page_global(page);
      if ( !iorp->va )
          goto fail;

      iorp->page = page;
      clear_page(iorp->va);
  ```
  On the concurrent rollback path (A), because the target HVM still has R/W EPT access to the 1 remaining `ioreq_gfn`, the stubdomain/HVM can pre-populate `state = STATE_IOREQ_NONE` and `vp_eport = sv->ioreq_evtchn` in that guest page before looping `get_info()`. While `s->ioreq.va` flashes non-NULL and immediately returns to `NULL` on another CPU:
  - **NULL deref in `vcpu_ioreq_handle_completion()` -> `get_ioreq()` -> `wait_for_io()` (`ioreq.c:220, 157`)**: If `ioreq_send()` runs during the non-NULL window, it succeeds and sets `sv->pending = true`; `hvm_unmap_ioreq_gfn()` then sets `s->ioreq.va = NULL`; when the target vCPU runs `vcpu_ioreq_handle_completion()`, `get_ioreq(s, v)` returns `NULL + v->vcpu_id * 32` and `wait_for_io()` crashes Xen Ring 0 at `p->state` (`157`). **Note: upstream commit `fefe9682f9` does NOT touch `vcpu_ioreq_handle_completion()` or `ioreq_server_get_info()`, so this Ring 0 crash survives `fefe9682f9`!**
  - **Double-fetch NULL deref in `ioreq_send()` (even with `fefe9682f9`)**: `fefe9682f9` checks `if (!s->ioreq.va)` once, then `get_ioreq()` reads `s->ioreq.va` a second time; clearing `s->ioreq.va = NULL` between the two reads still crashes Xen at `ioreq.c:1277`.
  - **Write-after-`put_page_and_type` / live `vunmap` UAF**: `hvm_unmap_ioreq_gfn()` calls `unmap_domain_page_global(va)` (which executes `vunmap()` on debug builds or MFNs above directmap, `xen/arch/x86/domain_page.c:304-322`) and `put_page_and_type(page)` while `ioreq_send()` still holds `p = va + offset` and writes `*p = *proto_p` / `p->state = STATE_IOREQ_READY`.

- **Preconditions under Qubes defaults:**
  Any HVM qube with a PV64 stubdomain (`sys-net`, `sys-usb`, HVM AppVM) on a multi-pCPU host (all modern Qubes systems). Requires `>= 2` concurrent CPUs for race (A); race (C) is single-threaded. `CONFIG_DEBUG` is off, so `ASSERT(p != NULL)` in `get_ioreq()` is compiled out. Not established in this source-only review: exact race hit rate per second on live hardware (depends on scheduling between target HVM vCPU and stubdom vCPU, though the stubdom can recycle the single free GFN indefinitely without side effects).

- **Decisive observation for a lab test:**
  With a stubdomain exhausting all but 1 `ioreq_gfn` slot, enabling a `handle_bufioreq = 1` server before calling `get_info()`, pre-filling `vp_eport` in the remaining GFN page, and racing `XEN_DMOP_get_ioreq_server_info(flags=0)` on one CPU against repeated I/O exits from the target HVM on another CPU: observe a Xen Ring 0 page fault at `NULL + vcpu_id*32` inside `wait_for_io()` (`ioreq.c:157`) or `ioreq_send()` (`ioreq.c:1277`) — even on a hypervisor with upstream `fefe9682f9` applied. For path (C), observe the `#11325` freed-page P2M re-insertion.

- **Duplicate search:**
  - `git log -L 744,789:xen/common/ioreq.c` and `539,559:xen/common/ioreq.c` on newest `/srv/qubes-lab/repos/xen` (`dev-qubes`): unchanged since `c9aca2a1f6` (spinlock rename) / `ed52180b22` (2021 rename). **NOT fixed** in `dev-qubes` or Xen `staging` (upstream `fefe9682f9` explicitly left `ioreq_server_enable()` and `ioreq_server_get_info()` untouched).
  - `xsa-history.tsv`: `XSA-222` (`a0cce6048d01`) only checked `p2m_remove_page()` inside `hvm_remove_ioreq_gfn()` and did not prevent enabling before mapping.
  - Tracker grep (`/srv/qubes-lab/tracker`): Path (C) (`#11325` P2M re-insertion) is already tracked as `QubesOS/qubes-issues#11325`. **Path (A) (concurrent `hvm_unmap_ioreq_gfn` rollback clearing `s->ioreq.va = NULL` and calling `put_page_and_type` under running target vCPUs -> `wait_for_io()` / `ioreq_send()` NULL deref and UAF surviving `fefe9682f9`) and Path (B) (`ioreq_server_alloc_mfn` publishing `iorp->va` before `clear_page`) are NEW and absent from `/srv/qubes-lab/tracker`.**

- **r43 tree comparison:**
  `r43` (`Xen 4.19.6-9`) has identical `xen/common/ioreq.c` and identical `arch_ioreq_server_map_pages()` / `hvm_unmap_ioreq_gfn()` in `xen/arch/x86/hvm/ioreq.c`, so `r43` is equally vulnerable.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/ioreq.c:ioreq_server_get_info` and `similar r44:xen/common/ioreq.c:ioreq_server_enable`: checked `ioreq_server_get_frame` (`791-840`, shares the missing `s->enabled` / `domain_pause(d)` check -> covered in Path B above), `arch_ioreq_server_enable`/`disable`, `ioreq_server_set_state` (properly calls `domain_pause(d)`).
  - `xenidx.py query --tree r44 "enable server or register handler before backing shared page is mapped causing NULL dereference"`: checked `xen/arch/x86/mm.c:subpage_mmio_map_page` (`5144-5167`, maps locally then publishes `entry->mapped` under `subpage_ro_lock` cleanly), `xen/arch/x86/hvm/viridian/viridian.c:enable_hypercall_page` (`272-304`, uses transient `__map_domain_page` cleanly), `xen/common/memory.c:prepare_ring_for_helper` (`2124-2154`, sets `*_va` before `*_page` without pause/barrier — callers must pause target domain).

- **Confidence:** `high` — every line of both the concurrent rollback path (A) and `#11325` path (C) is verified directly in source, and the bypass of upstream `fefe9682f9` (`vcpu_ioreq_handle_completion` calling `get_ioreq()` without a NULL check, plus `ioreq_send()` double-fetching `s->ioreq.va`) is unambiguous.

---

## LEAD X44-0140-03 | xen/common/ioreq.c:1275 | Unchecked NULL s->ioreq.va dereference in ioreq_send()/get_ioreq() via unmapped enabled server or ioreq_server_map_mem_type() on disabled server

- **Path from attacker to line:**
  - **Path 1 (enabled unmapped server):** Compromised PV64 stubdomain calls `XEN_DMOP_create_ioreq_server` (`ioreq_server_create`, `643`), optionally maps an I/O range (`ioreq_server_map_io_range`, `842`), and calls `XEN_DMOP_set_ioreq_server_state(enabled=1)` (`ioreq_server_set_state`, `989` -> `ioreq_server_enable`, `539`) without calling `get_ioreq_server_info` or `XENMEM_acquire_resource`. Any target HVM access to the mapped range (`hvmemul_do_io()` at `xen/arch/x86/hvm/emulate.c:382, 440`) OR any mapcache invalidation (`ioreq_signal_mapcache_invalidate()` at `ioreq.c:57` -> `ioreq_broadcast()` at `1325`) calls `ioreq_send(s, ...)` (`1249`) -> `get_ioreq(s, curr)` (`1275`, `96-104`) -> dereferences `p->state` at `ioreq.c:1277`.
  - **Path 2 (disabled unmapped server via `ioreq_server_map_mem_type`):** Stubdomain calls `XEN_DMOP_create_ioreq_server`, then `XEN_DMOP_map_mem_type_to_ioreq_server(id, HVMMEM_ioreq_server, XEN_DMOP_IOREQ_MEM_ACCESS_WRITE)` (`dm.c:410` -> `ioreq_server_map_mem_type()` at `ioreq.c:954-987` -> `p2m_set_ioreq_server()` at `xen/arch/x86/mm/p2m.c:174-222`), then `XEN_DMOP_set_mem_type(..., HVMMEM_ioreq_server)` (`dm.c:253, 275`) on a guest RAM page — **without ever enabling `s` or mapping pages**. When the target HVM writes to that GFN, `hvmemul_do_io()` (`xen/arch/x86/hvm/emulate.c:355-378, 440`) retrieves `s = p2m_get_ioreq_server(currd, &flags)` and calls `ioreq_send(s, &p, 0)` -> `get_ioreq(s, curr)` (`1275`) -> dereferences `p->state` at `ioreq.c:1277`.

- **What the attacker controls and what goes wrong:**
  The stubdomain omits both `XEN_DMOP_get_ioreq_server_info` and `XENMEM_acquire_resource`, leaving `s->ioreq.va == NULL`. Neither `ioreq_server_enable()` (`539-559`) nor `ioreq_server_map_mem_type()` (`954-987`) checks `s->ioreq.va != NULL` (nor does `ioreq_server_map_mem_type()` check `s->enabled`). In `get_ioreq()` (`xen/common/ioreq.c:96-104`):
  ```c
  static ioreq_t *get_ioreq(struct ioreq_server *s, struct vcpu *v)
  {
      shared_iopage_t *p = s->ioreq.va;

      ASSERT((v == current) || !vcpu_runnable(v));
      ASSERT(p != NULL);

      return &p->vcpu_ioreq[v->vcpu_id];
  }
  ```
  And in `ioreq_send()` (`xen/common/ioreq.c:1274-1282`):
  ```c
              evtchn_port_t port = sv->ioreq_evtchn;
              ioreq_t *p = get_ioreq(s, curr);

              if ( unlikely(p->state != STATE_IOREQ_NONE) )
  ```
  Because `# CONFIG_DEBUG is not set` in Qubes `xen/.config`, `ASSERT(p != NULL)` is compiled out. `get_ioreq()` returns `(ioreq_t *)(0 + curr->vcpu_id * 32)`, and `p->state` at line `1277` immediately triggers a fatal Ring 0 NULL pointer dereference in Xen, panicking the host. (Contrast with `ioreq_send_buffered()` at line `1174` and `ioreq_server_update_evtchn()` at line `353`, which both explicitly check `va != NULL`.)

- **Preconditions under Qubes defaults:**
  Any HVM qube with a PV64 stubdomain (`sys-net`, `sys-usb`, HVM AppVM). `CONFIG_IOREQ_SERVER=y`, `CONFIG_HVM=y`, `# CONFIG_DEBUG is not set`, `# CONFIG_XSM is not set` (`XSM_DM_PRIV` granted to stubdomain). For Path 2, HAP/EPT must be enabled (`dm.c:406`, always true on Qubes x86_64 since `# CONFIG_SHADOW_PAGING is not set`).

- **Decisive observation for a lab test:**
  From a PV64 stubdomain, create an ioreq server without calling `get_ioreq_server_info` or `XENMEM_acquire_resource`, then either (1) map an I/O port/MMIO range, enable the server, and let the target HVM touch that range (or trigger `decrease_reservation` -> `mapcache_invalidate`), or (2) call `XEN_DMOP_map_mem_type_to_ioreq_server(..., WRITE)` + `XEN_DMOP_set_mem_type(..., HVMMEM_ioreq_server)` and let the target HVM write that GFN. Observe an immediate Xen hypervisor fatal page fault at address `0x1e + vcpu_id * 0x20` inside `ioreq_send()`.

- **Duplicate search:**
  - `git log -L 96,104:xen/common/ioreq.c` and `954,987:xen/common/ioreq.c` on newest `/srv/qubes-lab/repos/xen` (`dev-qubes`): **NOT fixed** in `r44` (`4.22.0-1`), `r43` (`4.19.6-9`), or `dev-qubes` HEAD.
  - `xsa-history.tsv`: no XSA covers this.
  - Tracker grep (`/srv/qubes-lab/tracker`): **ALREADY KNOWN** as tracker item `11327-07` (`M5-03`/`W22-03`) and fixed in upstream Xen `staging` commit `fefe9682f9` (`"ioreq: avoid insufficiently set up servers"`, 2026-12-10, backported to `stable-4.22` `00e7dfe520`, **ABSENT** from `r44`, `r43`, and `dev-qubes`; not backported to `stable-4.19`).

- **r43 tree comparison:**
  `r43` (`Xen 4.19.6-9`) has identical `xen/common/ioreq.c` and `xen/arch/x86/hvm/emulate.c` (`hvmemul_do_io` lacks `!s->enabled`), so `r43` is equally vulnerable (and `fefe9682f9` was not backported to `stable-4.19`).

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/ioreq.c:ioreq_server_map_mem_type`: checked `xen/arch/x86/hvm/ioreq.c:arch_ioreq_server_map_mem_type` (`245-250`), `arch_ioreq_server_map_mem_type_completed` (`252-258`), `xen/arch/x86/mm/p2m.c:p2m_set_ioreq_server` (`174-222`), `xen/arch/x86/hvm/dm.c:set_mem_type` (`218-300`). None checks `s->enabled` or `s->ioreq.va != NULL`.
  - `xenidx.py query --tree r44 "enable server or register handler before backing shared page is mapped causing NULL dereference"`: checked `ioreq_send_buffered` (`1174`, safely checks `if (!pg) return IOREQ_STATUS_UNHANDLED;`), `ioreq_server_update_evtchn` (`353`, safely checks `if (s->ioreq.va != NULL)`), `subpage_mmio_map_page` (safe).

- **Confidence:** `high` — deterministic single-threaded host crash verified directly in source and corroborated by upstream commit `fefe9682f9` (still absent in Qubes `r44` and `r43`).

---

## LEAD X44-0140-04 | xen/common/ioreq.c:598 | ioreq_server_init() leaks s->emulator domain reference when ioreq_server_alloc_rangesets() fails

- **Path from attacker to line:**
  Compromised PV64 stubdomain calls `HYPERVISOR_dm_op(XEN_DMOP_create_ioreq_server)` -> `dm_op()` (`xen/arch/x86/hvm/dm.c:621`) -> `ioreq_server_dm_op()` (`xen/common/ioreq.c:1356`) -> `ioreq_server_create()` (`679`) -> `ioreq_server_init()` (`576-619`).

- **What the attacker controls and what goes wrong:**
  `ioreq_server_init()` takes a domain reference on `current->domain` (`s->emulator`) at line `586` before calling `ioreq_server_alloc_rangesets(s, id)` at line `596`, and returns `rc` directly at line `598` on error without releasing that reference:
  ```c
      s->target = d;

      get_knownalive_domain(currd);
      s->emulator = currd;
  ...
      rc = ioreq_server_alloc_rangesets(s, id);
      if ( rc )
          return rc;
  ```
  Caller `ioreq_server_create()` (`680-699`) clears the slot, unlocks, unpauses `d`, and calls `xfree(s)` without calling `put_domain(currd)`. (By contrast, failure in `ioreq_server_add_vcpu()` jumps to `fail_add:` at line `617`, which calls `put_domain(s->emulator)`.) When `ioreq_server_alloc_rangesets()` fails (Xen heap OOM in `xasprintf` or `rangeset_new`), `currd` permanently leaks one domain reference, preventing the emulator domain from ever being destroyed and reclaimed (zombie domain).

- **Preconditions under Qubes defaults:**
  HVM qube with a PV64 stubdomain, PLUS host Xen heap OOM during `xasprintf()` or `rangeset_new()` inside `ioreq_server_alloc_rangesets()`. Under normal memory availability, an unprivileged stubdomain cannot force Xen heap OOM at will, so security impact is low.

- **Decisive observation for a lab test:**
  Inject an allocation failure in `ioreq_server_alloc_rangesets()` (or exhaust Xen heap) during `XEN_DMOP_create_ioreq_server` and inspect `currd->refcnt` before and after the failed hypercall: `currd->refcnt` increments by 1 and never returns to its baseline, leaving `currd` as a zombie domain on teardown.

- **Duplicate search:**
  - `git log -L 576,619:xen/common/ioreq.c` on newest `/srv/qubes-lab/repos/xen` (`dev-qubes`): **ALREADY FIXED UPSTREAM** by commit `383aa8f617fba683749450d4f716a1384e58a253` (`xen/ioreq: drop the emulator reference when range set allocation fails`, 2026-10-01), which changes line `598` to `goto fail_rangesets;` before `put_domain(s->emulator);`. Still **present** in Qubes `r44` (`Xen 4.22.0-1`) and `r43` (`Xen 4.19.6-9`).
  - `xsa-history.tsv`: no XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): not previously recorded in `/srv/qubes-lab/tracker`.

- **r43 tree comparison:**
  `r43` (`Xen 4.19.6-9`) has the identical unfixed `ioreq_server_init()`.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/ioreq.c:ioreq_server_init`: checked `ioreq_server_create` (`643-700`, unwinds `s` properly), `ioreq_server_add_vcpu` (`361-411`, unwinds evtchns and `sv` properly), `ioreq_server_add_vcpu_all` (`1023-1056`, unwinds reverse-order loop properly).
  - `xenidx.py query --tree r44 "domain reference get_knownalive_domain leaked on allocation failure error path"`: checked `xen/include/xen/sched.h:get_knownalive_domain`, `xen/common/domain.c:knownalive_domain_from_domid`, `rcu_lock_live_remote_domain_by_id`; no other `get_knownalive_domain` call exists in `xen/common/ioreq.c`.

- **Confidence:** `high` — confirmed verbatim by upstream fix commit `383aa8f617`, though low practical security priority due to the OOM precondition.

---

## LEAD X44-0140-05 | xen/common/ioreq.c:79 | Missing array_index_nospec() on stubdomain-controlled server id in get_ioreq_server() and range type in map/unmap_io_range()

- **Path from attacker to line:**
  1. Compromised PV64 stubdomain invokes any server-addressed `HYPERVISOR_dm_op` (`XEN_DMOP_destroy_ioreq_server`, `get_ioreq_server_info`, `map_io_range_to_ioreq_server`, `unmap_io_range_from_ioreq_server`, `set_ioreq_server_state`, `map_mem_type_to_ioreq_server`) or `HYPERVISOR_memory_op(XENMEM_acquire_resource, XENMEM_resource_ioreq_server)` -> `dm_op()` (`xen/arch/x86/hvm/dm.c:410, 621`) or `acquire_ioreq_server()` (`xen/common/memory.c:1335`) -> `get_ioreq_server(d, id)` (`xen/common/ioreq.c:73-80`).
  2. For `XEN_DMOP_map_io_range_to_ioreq_server` / `XEN_DMOP_unmap_io_range_from_ioreq_server`, control also reaches `s->range[type]` at `ioreq.c:870` and `ioreq.c:922`.

- **What the attacker controls and what goes wrong:**
  The stubdomain directly controls `id` (`ioservid_t`, `uint16_t` `0..65535`) and `type` (`uint32_t`). In `get_ioreq_server()` (`xen/common/ioreq.c:73-80`):
  ```c
  static struct ioreq_server *get_ioreq_server(const struct domain *d,
                                               unsigned int id)
  {
      if ( id >= MAX_NR_IOREQ_SERVERS )
          return NULL;

      return GET_IOREQ_SERVER(d, id);
  }
  ```
  Without `array_index_nospec(id, MAX_NR_IOREQ_SERVERS)`, branch misprediction on `id >= 8` speculatively loads an out-of-bounds pointer `s` up to `+512 KiB` (`65535 * 8` bytes) past `d->ioreq_server.server[0]` in Xen's heap, and every caller immediately speculatively dereferences `s->emulator` (`ioreq.c:716, 761, 808, 862, 914, 975, 1004`), forming a two-level Spectre v1 pointer-chase gadget. Similarly, in `ioreq_server_map_io_range()` (`865-876`) and `ioreq_server_unmap_io_range()` (`917-928`):
  ```c
      switch ( type )
      {
      case XEN_DMOP_IO_RANGE_PORT:
      case XEN_DMOP_IO_RANGE_MEMORY:
      case XEN_DMOP_IO_RANGE_PCI:
          r = s->range[type];
          break;
  ```
  `type` indexes `s->range[type]` without `array_index_nospec(type, NR_IO_RANGE_TYPES)` before `rangeset_overlaps_range(r, ...)` / `rangeset_contains_range(r, ...)` dereference `r->lock` and `r->range_list`. Xen already applies `array_index_nospec()` to guest-controlled fields in the same hypercall dispatcher (`xen/arch/x86/hvm/dm.c:382, 671`).

- **Preconditions under Qubes defaults:**
  Any HVM qube with a PV64 stubdomain (`sys-net`, `sys-usb`, HVM AppVM) on an x86 CPU susceptible to Spectre v1 bounds-check bypass. Not established in this source-only review: exact compiled codegen of the `switch (type)` branch and practical cache side-channel extraction bandwidth on target CPUs.

- **Decisive observation for a lab test:**
  Inspect disassembly of `xen-syms` for `ioreq_server_get_info`, `ioreq_server_map_io_range`, `ioreq_server_unmap_io_range`, and `ioreq_server_get_frame` to confirm absence of `sbb`/`and` (`array_index_mask_nospec`) or `lfence` between the `cmp $7, id` / `cmp $2, type` bounds check and the indexed load `d->ioreq_server.server[id]` / `s->range[type]` plus dependent `s->emulator` / `r->lock` load.

- **Duplicate search:**
  - `git log -L 73,80:xen/common/ioreq.c` on newest `/srv/qubes-lab/repos/xen` (`dev-qubes`): unchanged since `e66afc2cc0` (2021); **NOT fixed** in `r44`, `r43`, or `dev-qubes` HEAD.
  - `xsa-history.tsv`: no XSA covers this site.
  - Tracker grep (`/srv/qubes-lab/tracker`): **ALREADY KNOWN** in tracker as `UARCH-01` (`/srv/qubes-lab/tracker/audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:26,68`).

- **r43 tree comparison:**
  `r43` (`Xen 4.19.6-9`) has the identical `get_ioreq_server()`, `ioreq_server_map_io_range()`, and `ioreq_server_unmap_io_range()`.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/ioreq.c:get_ioreq_server`: checked `set_ioreq_server` (`61-68`, internal id), `domain_has_ioreq_server` (`111-120`, fixed loop `7..0`), `ioreq_server_select` (`1100-1154`, `type` comes from `arch_ioreq_server_get_type_addr` rather than direct guest integer), `acquire_ioreq_server` (`xen/common/memory.c:1314-1347`, delegates to `ioreq_server_get_frame`).
  - `xenidx.py query --tree r44 "guest-controlled id array index bounds check without array_index_nospec"`: checked `xen/arch/x86/include/asm/nospec.h:array_index_mask_nospec`, `xen/common/memory.c:get_reserved_device_memory` (no guest array index).

- **Confidence:** `medium` — the missing `array_index_nospec()` on a direct stubdomain-controlled array index is definite and inconsistent with `dm.c:382,671`, while real-world exploitability depends on CPU microarchitecture and side-channel construction.
