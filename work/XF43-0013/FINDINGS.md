# Findings: Chunk X43-0013 (`xen/common/xenoprof.c:1-977`, tree `r43`)

Note on `scope.tsv` reachability: `scope.tsv` states `xenoprof_op (CONFIG_XENOPROF=y, r43 only): the dummy XSM allows the call (XSM_HOOK); xenoprof's own active and passive domain lists then gate each op`. Checking `r43` shows two corrections:
1. `xen/include/hypercall-defs.c:269` defines `xenoprof_op` only for `pv32` (`compat`) and `pv64` (`do`), with `-` for `hvm32` and `hvm64`. Under Qubes OS 4.3 (`# CONFIG_PV32 is not set`), HVM and PVH qubes cannot invoke `xenoprof_op` (`-ENOSYS`), and `compat_xenoprof_op` / `compat_oprof_op_get_buffer` are unreachable; only **PV64 domains** (Qubes PV64 device-model stub domains such as `sys-net-dm`, `sys-usb-dm`, and every HVM qube's stubdom, plus dom0) reach `do_xenoprof_op()`.
2. Xenoprof's active and passive lists do **not** gate all ops: `XENOPROF_init`, `XENOPROF_get_buffer`, and the `xenoprof_reset_buf()` call in `XENOPROF_enable_virq` execute for any unprivileged PV64 domain with no dom0 setup and no active/passive list membership.

---

## LEAD X43-0013-01 | xen/common/xenoprof.c:193 | Race between `share_xenoprof_page_with_guest()` and concurrent `put_page()`/`free_domheap_pages()` causes hypervisor NULL dereference and `d->xenpage_list` corruption

- **Path from attacker to line**:
  1. Compromised PV64 device-model stub domain (`<qube>-dm`, e.g. `sys-net-dm` or `sys-usb-dm`) invokes `__HYPERVISOR_xenoprof_op` (`xen/include/hypercall-defs.c:269`, `pv64 = do`) -> `do_xenoprof_op(XENOPROF_get_buffer, arg)` (`xen/common/xenoprof.c:724`).
  2. `NONPRIV_OP(XENOPROF_get_buffer)` (`xen/common/xenoprof.c:719-722,734`) allows any PV64 domain; `xsm_profile(XSM_HOOK, current->domain, op)` (`xen/common/xenoprof.c:740`, `xen/include/xsm/dummy.h:268-273`) returns `0`.
  3. `acquire_pmu_ownership(PMU_OWNER_XENOPROF)` (`xen/common/xenoprof.c:756`) succeeds -> `xenoprof_op_get_buffer(arg)` (`xen/common/xenoprof.c:761`).
  4. On first call, `alloc_xenoprof_struct(d, max_samples, 0)` (`xen/common/xenoprof.c:693`) allocates `npages` (up to 32) xenheap pages at `d->xenoprof->rawbuf`, `share_xenoprof_page_with_guest(d, virt_to_mfn(d->xenoprof->rawbuf), d->xenoprof->npages)` (`xen/common/xenoprof.c:700`) shares them with `d` (`PGC_xen_heap | PGC_allocated | 1`, added to `d->xenpage_list`), and line `710` returns their host physical address `__pa(d->xenoprof->rawbuf)` (`mfn0 << PAGE_SHIFT`) to `d`.
  5. `d` exposes `mfn0` via a grant entry to a peer domain on another pCPU (e.g., its target HVM qube or a dom0 backend); `get_paged_frame()` -> `check_get_page_from_gfn()` -> `get_page_from_gfn()` -> `get_page()` (`xen/common/grant_table.c:498-533`, `xen/common/memory.c:1921-1965`, `xen/arch/x86/include/asm/p2m.h:556-570`) has no `is_xen_heap_page()` rejection and increments `P0->count_info` from `1` to `2` (alternatively, a second vCPU on a multi-vCPU PV64 domain maps `mfn0`).
  6. While the peer holds the grant reference, `d` invokes `HYPERVISOR_memory_op(XENMEM_decrease_reservation, ...)` (`xen/common/memory.c:1408,1455`) -> `decrease_reservation()` (`xen/common/memory.c:510`) -> `guest_remove_page(d, mfn0)` (`xen/common/memory.c:315-456`). For PV64 (`!paging_mode_translate(d)` and `!is_domain_direct_mapped(d)`), `guest_remove_page()` has no `is_xen_heap_page()` check, calls `put_page_alloc_ref(P0)` (`xen/common/memory.c:436`, clearing `_PGC_allocated` and decrementing count `3 -> 2`), and `put_page(P0)` (`xen/common/memory.c:449`, decrementing count `2 -> 1`). `P0` remains linked in `d->xenpage_list` with `owner == d` and `count_info == PGC_xen_heap | 1`.
  7. On pCPU 1, the peer releases its grant (`GNTTABOP_unmap_grant_ref` -> `unmap_common_complete()`, `xen/common/grant_table.c:1640,1659`, or `GNTTABOP_copy` -> `release_grant_for_copy()`, `xen/common/grant_table.c:2856,2880`), calling `put_page(P0)` (`xen/arch/x86/mm.c:2520-2539`). Line `2529` atomically decrements `P0->count_info` from `PGC_xen_heap | 1` to `PGC_xen_heap | 0`, then calls `cleanup_page_mappings(P0)` (`xen/arch/x86/mm.c:2533,2465-2515`) and `free_domheap_page(P0)` -> `free_domheap_pages(P0, 0)` (`xen/common/page_alloc.c:2494-2514`).
  8. Concurrently on pCPU 2, `d` invokes `do_xenoprof_op(XENOPROF_get_buffer, arg)` -> `xenoprof_op_get_buffer()` -> `share_xenoprof_page_with_guest(d, mfn0, npages)` (`xen/common/xenoprof.c:184-206`).

- **What the attacker controls and what goes wrong**:
  `d` controls `max_samples` (choosing `npages = 1` or `npages >= 2`), when `_PGC_allocated` is dropped via `XENMEM_decrease_reservation`, when the peer unmaps the grant, and when `XENOPROF_get_buffer` re-enters `share_xenoprof_page_with_guest()`.

  Quoted code in `xen/common/xenoprof.c:184-206`:
  ```c
  static int
  share_xenoprof_page_with_guest(struct domain *d, mfn_t mfn, int npages)
  {
      int i;

      /* Check if previous page owner has released the page. */
      for ( i = 0; i < npages; i++ )
      {
          struct page_info *page = mfn_to_page(mfn_add(mfn, i));

          if ( (page->count_info & (PGC_allocated|PGC_count_mask)) != 0 )
          {
              printk(XENLOG_G_INFO "dom%d mfn %#lx page->count_info %#lx\n",
                     d->domain_id, mfn_x(mfn_add(mfn, i)), page->count_info);
              return -EBUSY;
          }
          page_set_owner(page, NULL);
      }

      for ( i = 0; i < npages; i++ )
          share_xen_page_with_guest(mfn_to_page(mfn_add(mfn, i)), d, SHARE_rw);

      return 0;
  }
  ```
  And in `xen/common/page_alloc.c:2494-2514`:
  ```c
  void free_domheap_pages(struct page_info *pg, unsigned int order)
  {
      struct domain *d = page_get_owner(pg);
      ...
      if ( unlikely(is_xen_heap_page(pg)) )
      {
          /* NB. May recursively lock from relinquish_memory(). */
          rspin_lock(&d->page_alloc_lock);

          for ( i = 0; i < (1 << order); i++ )
              arch_free_heap_page(d, &pg[i]);

          d->xenheap_pages -= 1 << order;
          drop_dom_ref = (d->xenheap_pages == 0);

          rspin_unlock(&d->page_alloc_lock);
      }
  ```
  `share_xenoprof_page_with_guest()` reads `page->count_info` at line `193` without taking `d->page_alloc_lock` or confirming `free_domheap_pages()` has completed. Once pCPU 1 executes `cmpxchg(&page->count_info, x, nx)` (`xen/arch/x86/mm.c:2529`), `page->count_info & (PGC_allocated|PGC_count_mask)` is already `0`, while pCPU 1 has not yet finished `cleanup_page_mappings()` or entered `free_domheap_pages()`. Furthermore, line `199` clears `page_set_owner(page, NULL)` before verifying pages `i+1..npages-1`.

  Consequences:
  1. `shown` — **Xen hypervisor NULL pointer dereference (host crash)**: If pCPU 2 runs `page_set_owner(P0, NULL)` (`xen/common/xenoprof.c:199`) after pCPU 1 zeroes `P0->count_info` (`xen/arch/x86/mm.c:2529`) and before pCPU 1 reads `struct domain *d = page_get_owner(pg)` (`xen/common/page_alloc.c:2496`), `d` is `NULL`. Unlike the non-xenheap branch at line `2519`, the `is_xen_heap_page(pg)` branch at line `2505` immediately executes `rspin_lock(&d->page_alloc_lock)` with no NULL check, faulting at `NULL + offsetof(struct domain, page_alloc_lock)`. With `npages >= 2` where `P1` remains allocated, line `197` returns `-EBUSY` on `i = 1` without running `share_xen_page_with_guest()`, leaving `P0`'s owner permanently `NULL` across the entire `cleanup_page_mappings()` (`xen/arch/x86/mm.c:2465-2515`) window.
  2. `shown` — **`d->xenpage_list` doubly-linked-list corruption and out-of-bounds hypervisor write**: If pCPU 2 completes `share_xen_page_with_guest(P0, d, SHARE_rw)` (`xen/arch/x86/mm.c:487-518`, taking `d->page_alloc_lock`) before pCPU 1 acquires `d->page_alloc_lock` in `free_domheap_pages()` (`xen/common/page_alloc.c:2505`), line `514` runs `page_list_add_tail(P0, &d->xenpage_list)` (`xen/include/xen/mm.h:305-319`) while `P0` is still linked in `d->xenpage_list`:
     - When `P0` is at the tail (`head->tail == P0`), `page_list_add_tail` sets `P0->list.prev = page_to_pdx(P0)` and `P0->list.next = page_to_pdx(P0)` (self-loop); pCPU 1's `page_list_del2()` (`xen/include/xen/mm.h:358-370`) leaves `head->tail == P0` and `P0->list.prev == page_to_pdx(P0)` intact, corrupting list removal and `relinquish_memory()` teardown.
     - When `P0` is not at the tail (for example, `d` grows its grant table via `GNTTABOP_setup_table` after `XENOPROF_get_buffer`, placing a grant frame `G` at `head->tail`), `page_list_add_tail(P0)` links `G->next = P0, P0->prev = G, P0->next = PAGE_LIST_NULL, head->tail = P0` (leaving `P0`'s original predecessor still pointing to `P0`), and pCPU 1's `page_list_del2(P0)` resets `head->tail = G` and `G->next = PAGE_LIST_NULL`, leaving `P0` with `P0->list.next == PAGE_LIST_NULL`, `head->tail != P0`, and `PGC_allocated | 1`. A subsequent sequential `XENMEM_decrease_reservation(P0)` invokes `page_list_del2(P0, &d->xenpage_list, &d->arch.relmem_list)` (`xen/include/xen/mm.h:361-369`), where `next = pdx_to_page(PAGE_LIST_NULL)` and `__page_list_del_head()` returns `0` for both heads, executing `next->list.prev = page->list.prev` (`xen/include/xen/mm.h:367`) out of bounds at `pdx_to_page(~0U)`.
  3. `inferred` — In debug builds (`CONFIG_DEBUG=y`, off in Qubes), `ASSERT((page->count_info & ~PGC_xen_heap) == 0)` (`xen/arch/x86/mm.c:506`) may also trigger if another reference is taken between line `193` and line `506`.

- **Preconditions under Qubes defaults**:
  - `CONFIG_XENOPROF=y` (enabled in Qubes 4.3 `r43/xen/.config` and `qubes-vmm-xen/config:82`).
  - `# CONFIG_XSM is not set` (default in `r43/xen/.config`; `xsm_profile` is `XSM_HOOK`).
  - Compromised PV64 device-model stub domain (`sys-net-dm`, `sys-usb-dm`, or any HVM qube's stubdom, which runs as PV64 with `max_vcpus = 1` per `tools/libs/light/libxl_dm.c:2326-2329`).
  - A second pCPU invoking `put_page()` on the granted page concurrently (either a cooperating HVM qube that already compromised its stubdom mapping/unmapping a grant from the stubdom, or an existing dom0 backend unmapping a grant provided by the stubdom). No dom0 xenoprof profiling is required.
  - Not established: exact race hit rate on bare-metal hardware when using a dom0 backend vs a cooperating HVM peer without lab testing.

- **Decisive observation for a lab test**:
  On a nested or bare-metal Qubes OS 4.3 (`xen-hypervisor` 4.19.6, `CONFIG_XENOPROF=y`) system with a PV64 guest (`d`) and a peer domain (`rd2`) running on separate pCPUs, observe: (1) `XENOPROF_get_buffer` succeeds (`rc=0`) and returns a valid xenheap MFN; (2) `rd2` maps a grant of `mfn0`, `d` drops `_PGC_allocated` via `XENMEM_decrease_reservation(mfn0)` (`rc=1`), and then `rd2` unmaps the grant concurrently with `d` calling `XENOPROF_get_buffer`. Look for a Xen hypervisor panic with `FATAL PAGE FAULT` in `free_domheap_pages` (fault address `offsetof(struct domain, page_alloc_lock)` near `NULL`, `npages >= 2` variant) or a fault in `page_list_del2` / `free_domheap_pages` at `pdx_to_page(PAGE_LIST_NULL)` (or hung `relinquish_memory` on domain destroy) in the `npages == 1` variant.

- **Duplicate search**:
  - Upstream `git log -L 184,206:xen/common/xenoprof.c 69e8aaf9cc^`: latest touches were `2aee8425ac` (`xen/mm: Clean up share_xen_page_with_guest() API`), `e7ca8ad001` (`typesafe MFN`), `819e844385`; not fixed prior to complete removal of xenoprof in `69e8aaf9cc` ("xen: Drop xenoprofile support", Jan 2026).
  - `xsa-history.tsv`: `XSA-146, XSA-151, XSA-152, XSA-313` — none addressed `share_xenoprof_page_with_guest()` vs `put_page()`/`free_domheap_pages()` synchronization.
  - `/srv/qubes-lab/tracker`: `grep -rnw share_xenoprof_page_with_guest` returned only chunk/function lists plus `verification/adversarial-review/fourth-pass/w2-1-xen-mm-gnttab-result.json:128`, which dismissed it assuming `XENOPROF_disable_virq` was the only way to unshare pages (missing `XENMEM_decrease_reservation`!). `proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/README.md` concluded `XENOPROF_get_buffer` had no security impact. **Not a duplicate — new finding.**

- **Comparison with `r44`**:
  `r44` (Xen 4.22.0) does not contain `xen/common/xenoprof.c` (removed in upstream `69e8aaf9cc`).

- **Variants**:
  - `xenidx.py similar r43:xen/common/xenoprof.c:share_xenoprof_page_with_guest`: returned `unshare_xenoprof_page_with_guest` (0.9372), `share_xen_page_with_guest` (`xen/arch/x86/mm.c:487`, 0.8726), `xenoprof_shared_gmfn_with_guest` (0.8646), `share_xen_page_with_privileged_guests` (`xen/include/xen/mm.h:625`, 0.8527), and `mem_sharing_*` inline stubs.
  - `xenidx.py query --tree r43 "check page count_info zero and clear page_set_owner NULL before share_xen_page_with_guest"` plus `grep -rn "page_set_owner.*NULL" xen/`: found **`xen/common/grant_table.c:1879-1903` (`gnttab_unpopulate_status_frames`)** — checked it! When switching grant table v2 -> v1, `gnttab_unpopulate_status_frames` calls `put_page_alloc_ref(pg)` (line `1880`), checks `if ( pg->count_info & ~PGC_xen_heap )` without `d->page_alloc_lock` (line `1882`), and calls `page_set_owner(pg, NULL)` (line `1902`) before `free_xenheap_page()` (line `1907`). Unlike `xenoprof.c:199`, it rolls back earlier pages on `-EBUSY` (lines `1895-1897`), but still shares the unlocked `count_info == 0` -> `page_set_owner(pg, NULL)` race window against a concurrent `put_page()` -> `free_domheap_pages()` (note for the grant_table chunk!). Also checked `xen/common/domain.c:154-197` (`vmtrace_alloc_buffer`), whose own comment at line `187` explicitly notes blind `XENMEM_decrease_reservation` on domain pages. All other `share_xen_page_with_guest` callers (`shared_info`, `gnttab_grow_table`, `pv/shim.c`) share freshly allocated pages once, not repeatedly.

- **Optional features/modes/parameters and Qubes defaults**:
  - `CONFIG_XENOPROF=y`: Qubes default enabled in `qubes-vmm-xen/config:82` and `r43/xen/.config`; guest cannot change it.
  - `CONFIG_XSM=n`: Qubes default disabled in `r43/xen/.config`; guest cannot change it.
  - PV64 device-model stub domain (`max_vcpus = 1`, `LIBXL_DOMAIN_TYPE_PV`): Qubes default for `sys-net`, `sys-usb`, and all HVM qubes per `tools/libs/light/libxl_dm.c:2326-2329` and `qubes-vmm-xen` `1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch`; guest cannot change domain type or `max_vcpus`.

- **Ratings**:
  - `defect: high` — Unsynchronized ownership clear and `page_list_add_tail` re-insertion on xenheap pages actively in `put_page()` -> `free_domheap_pages()` causes hypervisor NULL dereference and out-of-bounds write via corrupted `d->xenpage_list`.
  - `trigger under Qubes defaults: high` — Every step (PV64 stubdom `XENOPROF_get_buffer`, grant map/unmap with HVM peer or dom0 backend, and `XENMEM_decrease_reservation`) is reachable under stock Qubes OS 4.3 defaults with zero dom0 xenoprof activity.

---

## LEAD X43-0013-02 | xen/common/xenoprof.c:167 | Unratelimited `printk()` in `xenoprof_reset_buf()` reachable from any PV64 domain via `XENOPROF_enable_virq` (incomplete XSA-152 fix)

- **Path from attacker to line**:
  1. Compromised PV64 stub domain invokes `__HYPERVISOR_xenoprof_op(XENOPROF_enable_virq, NULL)` (`xen/include/hypercall-defs.c:269`) -> `do_xenoprof_op()` (`xen/common/xenoprof.c:724`).
  2. `NONPRIV_OP(XENOPROF_enable_virq)` (`xen/common/xenoprof.c:720,734`) allows the call; `xsm_profile(XSM_HOOK, ...)` (`xen/common/xenoprof.c:740`) returns `0`; `spin_lock(&xenoprof_lock)` is acquired at line `744`.
  3. `case XENOPROF_enable_virq:` (`xen/common/xenoprof.c:832-851`) skips lines `836-847` (`current->domain != xenoprof_primary_profiler`) and unconditionally calls `xenoprof_reset_buf(current->domain)` at line `848` before `set_active()` checks `active_index()` at line `849`.
  4. When `d->xenoprof == NULL`, `xenoprof_reset_buf()` hits line `165-170`.

- **What the attacker controls and what goes wrong**:
  Any PV64 domain that has not called `XENOPROF_get_buffer` controls the hypercall invocation frequency.

  Quoted code in `xen/common/xenoprof.c:165-170` and `848-850`:
  ```c
    if ( d->xenoprof == NULL )
    {
        printk("xenoprof_reset_buf: ERROR - Unexpected "
               "Xenoprof NULL pointer \n");
        return;
    }
  ```
  ```c
        xenoprof_reset_buf(current->domain);
        ret = set_active(current->domain);
        break;
  ```
  Consequences:
  1. `shown` — Bare `printk()` has log level `XENLOG_DEFAULT` (`2`, `xen/drivers/char/console.c:152,815`), which is below `XENLOG_LOWER_THRESHOLD` (`3`, `xen/drivers/char/console.c:139,820`) in `NDEBUG` release builds, so every call emits an unratelimited Xen console line into the hypervisor console ring and serial/VGA console while holding `xenoprof_lock`.
  2. `inferred` — Sustained invocation floods `xl dmesg` / `hypervisor.log` and on hosts with slow serial consoles can stall CPUs and degrade host responsiveness.

- **Preconditions under Qubes defaults**:
  - `CONFIG_XENOPROF=y`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set` (`NDEBUG`), PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, any HVM stubdom).
  - Xen default `loglvl` (`xen/drivers/char/console.c:138-139`); not established whether custom user `loglvl=warning/info` overrides it.

- **Decisive observation for a lab test**:
  Invoke `HYPERVISOR_xenoprof_op(XENOPROF_enable_virq, NULL)` N times from a PV64 domain with `d->xenoprof == NULL` and count `"xenoprof_reset_buf: ERROR - Unexpected Xenoprof NULL pointer"` lines in `xl dmesg` (1:1 unratelimited growth).

- **Duplicate search**:
  - Upstream `git log -L 160,181:xen/common/xenoprof.c 69e8aaf9cc^`: last modified in `fb442e2171`; XSA-152 (`95e7415843b9`) missed line `167`; xenoprof was removed in `69e8aaf9cc`.
  - `xsa-history.tsv`: `XSA-146, XSA-152` (`95e7415843b9`) fixed `do_xenoprof_op()` lines `730,736,959` only.
  - `/srv/qubes-lab/tracker`: **Duplicate — already recorded** in `advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md:64` (Patch `0003`) and `work/EXP-U26/notes/03-xenoprof.md:14`.

- **Comparison with `r44`**:
  Absent in `r44` (removed in `69e8aaf9cc`).

- **Variants**:
  - `xenidx.py similar r43:xen/common/xenoprof.c:xenoprof_reset_buf`: returned `alloc_xenoprof_struct` (0.8055, which also has bare `printk()` on OOM at lines `257` and `266`), `free_xenoprof_pages`, `xenoprof_op_get_buffer`, `xenoprof_reset_stat`, `xenoprof_add_sample`.
  - `xenidx.py query --tree r43 "unprivileged hypercall prints error message with printk without guest rate limit"`: checked `dump_hypercall` (`xen/arch/x86/hvm/viridian/viridian.c:267`, uses `XENLOG_G_INFO`, guest-ratelimited), `guest_printk`, and `printk_ratelimit`.

- **Optional features/modes/parameters and Qubes defaults**:
  - `CONFIG_XENOPROF=y` (`qubes-vmm-xen/config:82`, guest cannot change).
  - Xen default `loglvl` (`xen/drivers/char/console.c:138-139`, guest cannot change).
  - PV64 stub domain (`tools/libs/light/libxl_dm.c:2326`, guest cannot change).

- **Ratings**:
  - `defect: medium` — Directly violates Xen's guest-ratelimiting rule (incomplete XSA-152 fix), though only console/log DoS.
  - `trigger under Qubes defaults: high` — Any PV64 stubdom hits line `167` immediately with zero preconditions (already confirmed live in tracker Advisory 45).

---

## LEAD X43-0013-03 | xen/common/xenoprof.c:756 | Unprivileged `XENOPROF_get_buffer` permanently acquires `PMU_OWNER_XENOPROF` without active-domain check or rollback and allocates unaccounted xenheap pages

- **Path from attacker to line**:
  1. Compromised PV64 stub domain invokes `__HYPERVISOR_xenoprof_op(XENOPROF_get_buffer, arg)` (`xen/include/hypercall-defs.c:269`) -> `do_xenoprof_op()` (`xen/common/xenoprof.c:724,734,740,755-762`) -> `acquire_pmu_ownership(PMU_OWNER_XENOPROF)` (`xen/common/xenoprof.c:100-119`) and `xenoprof_op_get_buffer(arg)` (`xen/common/xenoprof.c:678-717`).

- **What the attacker controls and what goes wrong**:
  An unprivileged PV64 domain not on `active_domains[]` supplies `arg` (`max_samples`, or even an unmapped pointer).

  Quoted code in `xen/common/xenoprof.c:755-762` and `691-716`:
  ```c
    case XENOPROF_get_buffer:
        if ( !acquire_pmu_ownership(PMU_OWNER_XENOPROF) )
        {
            ret = -EBUSY;
            break;
        }
        ret = xenoprof_op_get_buffer(arg);
        break;
  ```
  ```c
    if ( d->xenoprof == NULL )
    {
        ret = alloc_xenoprof_struct(d, xenoprof_get_buffer.max_samples, 0);
        if ( ret < 0 )
            return ret;
    }
    ...
    if ( !paging_mode_translate(d) )
        xenoprof_get_buffer.buf_gmaddr = __pa(d->xenoprof->rawbuf);
    ...
    return __copy_to_guest(arg, &xenoprof_get_buffer, 1) ? -EFAULT : 0;
  ```
  Consequences:
  1. `shown` — `acquire_pmu_ownership(PMU_OWNER_XENOPROF)` sets global `pmu_owner = PMU_OWNER_XENOPROF` without checking active-list membership and never rolls it back if `xenoprof_op_get_buffer()` fails (`-EFAULT`, `-ENOMEM`, `-EBUSY`) or when the non-active domain exits (since `free_xenoprof_pages()` does not call `release_pmu_ownership()`), permanently locking out `PMU_OWNER_HVM` (vPMU) until dom0 runs a full xenoprof disable cycle.
  2. `shown` — Allocates up to `MAX_OPROF_SHARED_PAGES` (32 contiguous xenheap pages = 128 KiB per PV64 domain) outside `d->max_pages`/`d->tot_pages` memory accounting and discloses their host physical address `__pa(d->xenoprof->rawbuf)` (which also supplies the MFN prerequisite for `X43-0013-01`).
  3. `shown` — If `__copy_to_guest()` fails at line `716`, the freshly shared pages are not unshared on the error path.

- **Preconditions under Qubes defaults**:
  - `CONFIG_XENOPROF=y`, `# CONFIG_XSM is not set`, PV64 stub domain.
  - Note: vPMU is disabled by default (`vpmu_mode = XENPMU_MODE_OFF` at `xen/arch/x86/cpu/vpmu.c:34`), so locking `pmu_owner` only impacts hosts that explicitly enable `vpmu`.

- **Decisive observation for a lab test**:
  Call `HYPERVISOR_xenoprof_op(XENOPROF_get_buffer, &buf)` from an unprivileged PV64 domain with `max_samples = 8189` and observe `rc=0`, non-zero host physical address in `buf.buf_gmaddr`, 32 pages added to `d->xenheap_pages`, and `pmu_owner == 1` persisting after the domain is destroyed.

- **Duplicate search**:
  - Upstream `git log -L 755,762:xen/common/xenoprof.c 69e8aaf9cc^`: introduced in `03406ca94c` and `7ecfc1cfff`; removed in `69e8aaf9cc`.
  - `xsa-history.tsv`: not addressed by `XSA-146/151/152/313`.
  - `/srv/qubes-lab/tracker`: **Duplicate — already recorded** in `proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/README.md` (which verified `XENOPROF_get_buffer` `rc=0` live on Qubes 4.3.2).

- **Comparison with `r44`**:
  Absent in `r44` (removed in `69e8aaf9cc`).

- **Variants**:
  - `xenidx.py similar r43:xen/common/xenoprof.c:xenoprof_op_get_buffer`: returned `alloc_xenoprof_struct`, `xenoprof_reset_buf`, `xenoprof_op_init`, `do_xenoprof_op`, `free_xenoprof_pages`, `unshare_xenoprof_page_with_guest`, and `vmtrace_alloc_buffer` (`xen/common/domain.c:154-197`, domctl-only).
  - `xenidx.py query --tree r43 "unprivileged hypercall allocates xenheap pages without membership check"`: no other unprivileged xenheap-sharing hypercall shares `rawbuf` in this manner (`grant_table.c` and `shared_info` are per-domain core structures bounded by domain creation limits).

- **Optional features/modes/parameters and Qubes defaults**:
  - `CONFIG_XENOPROF=y` (`qubes-vmm-xen/config:82`, guest cannot change).
  - `vpmu_mode = XENPMU_MODE_OFF` (`xen/arch/x86/cpu/vpmu.c:34`, off by default in Qubes; guest cannot change).

- **Ratings**:
  - `defect: medium` — Missing authorization check on `XENOPROF_get_buffer` and leaked global `pmu_owner` state; by itself bounded to 128 KiB/domain and dormant vPMU lock-out, though it enables `X43-0013-01`.
  - `trigger under Qubes defaults: high` — Immediately reachable from any PV64 stubdom with zero dom0 interaction (already verified live in tracker).

---

## LEAD X43-0013-04 | xen/common/xenoprof.c:218 | Deterministic host `BUG_ON` crash in `unshare_xenoprof_page_with_guest()` reachable via `XENOPROF_disable_virq`

- **Path from attacker to line**:
  1. PV64 domain `d` (previously added to `active_domains[]` by dom0 via `XENOPROF_set_active`) invokes `__HYPERVISOR_xenoprof_op(XENOPROF_disable_virq, NULL)` (`xen/include/hypercall-defs.c:269`) -> `do_xenoprof_op()` (`xen/common/xenoprof.c:724,734,888-903`).
  2. When `!is_active(d)` (or `xenoprof_state != XENOPROF_PROFILING`), line `897` calls `reset_active(current->domain)` (`xen/common/xenoprof.c:379-402`), which checks only `active_index(d) >= 0` (line `385`) and `d->xenoprof != NULL` (line `389`), returning `0`.
  3. Line `900` calls `unshare_xenoprof_page_with_guest(current->domain->xenoprof)` (`xen/common/xenoprof.c:209-221`).

- **What the attacker controls and what goes wrong**:
  An active-listed PV64 domain controls whether it calls `XENOPROF_get_buffer`, whether it drops page 0 via `XENMEM_decrease_reservation` while keeping page 1 allocated, and when it invokes `XENOPROF_disable_virq`.

  Quoted code in `xen/common/xenoprof.c:209-221`:
  ```c
  static void
  unshare_xenoprof_page_with_guest(struct xenoprof *x)
  {
      int i, npages = x->npages;
      mfn_t mfn = virt_to_mfn(x->rawbuf);

      for ( i = 0; i < npages; i++ )
      {
          struct page_info *page = mfn_to_page(mfn_add(mfn, i));

          BUG_ON(page_get_owner(page) != current->domain);
          put_page_alloc_ref(page);
      }
  }
  ```
  Consequences:
  1. `shown` — **Deterministic Xen host crash (`BUG_ON`) via partial `-EBUSY` in `share_xenoprof_page_with_guest()`**: If `d` allocated `npages >= 2` via `XENOPROF_get_buffer`, drops page 0 to `count_info == PGC_xen_heap` via `XENMEM_decrease_reservation(mfn0)` (leaving page 1 with `PGC_allocated | 1`), and calls `XENOPROF_get_buffer`, `share_xenoprof_page_with_guest()` sets `page_set_owner(page0, NULL)` at line `199` and returns `-EBUSY` on page 1 at line `197`. When `d` then calls `XENOPROF_disable_virq`, `reset_active(d)` succeeds and line `218` hits `BUG_ON(NULL != current->domain)`, halting the host.
  2. `shown` — **Deterministic Xen host crash (`BUG_ON`) on passive-to-active transition**: If `d` was previously profiled as a passive domain (`d->xenoprof != NULL`, `rawbuf` pages owned by `dom0` even after `reset_passive()`), and is later added to `active_domains[]`, calling `XENOPROF_disable_virq` without first succeeding in `XENOPROF_get_buffer` hits `BUG_ON(dom0 != current->domain)` at line `218`.

- **Preconditions under Qubes defaults**:
  - `CONFIG_XENOPROF=y`, `# CONFIG_XSM is not set`, PV64 domain `d`.
  - **Requires dom0 to add `d` to `active_domains[]`** via `XENOPROF_set_active`. Qubes OS does not run xenoprof profiling by default, so `active_domains[]` is always empty unless an administrator manually runs xenoprof in dom0.

- **Decisive observation for a lab test**:
  Have dom0 initialize xenoprof and call `XENOPROF_set_active(domid)` for PV64 guest `d`; have `d` allocate a 2-page buffer via `XENOPROF_get_buffer`, drop page 0 via `XENMEM_decrease_reservation`, call `XENOPROF_get_buffer` (receiving `-EBUSY`), and call `XENOPROF_disable_virq`. Observe `Xen BUG at common/xenoprof.c:218` on the hypervisor console.

- **Duplicate search**:
  - Upstream `git log -L 209,221:xen/common/xenoprof.c 69e8aaf9cc^`: `ec83f82562`, `e7ca8ad001`, `6c06dcdb86`; unfixed until removal in `69e8aaf9cc`.
  - `xsa-history.tsv`: not covered by `XSA-146/151/152/313`.
  - `/srv/qubes-lab/tracker`: `grep -rnw unshare_xenoprof_page_with_guest` returned only chunk/function tables. **Not a duplicate.**

- **Comparison with `r44`**:
  Absent in `r44` (removed in `69e8aaf9cc`).

- **Variants**:
  - `xenidx.py similar r43:xen/common/xenoprof.c:unshare_xenoprof_page_with_guest`: returned `share_xenoprof_page_with_guest` (0.9372), `xenoprof_shared_gmfn_with_guest` (0.8437, has `BUG_ON` at line `231` immediately after `share_xenoprof_page_with_guest` succeeded), `share_xen_page_with_privileged_guests`, `share_xen_page_with_guest`.
  - `xenidx.py query --tree r43 "BUG_ON page_get_owner differs from domain before put_page_alloc_ref"`: checked `xen/common/grant_table.c:1879` (`BUG_ON(page_get_owner(pg) != d)` in `gnttab_unpopulate_status_frames`, where pages are exclusively allocated and owned by `d` with rollback on `-EBUSY`) and `xen/arch/x86/mm.c:4386` (`steal_page`).

- **Optional features/modes/parameters and Qubes defaults**:
  - `CONFIG_XENOPROF=y` (`qubes-vmm-xen/config:82`, guest cannot change).
  - Active xenoprof session started by dom0 adding `d` to `active_domains[]`: off by default in Qubes (no xenoprof tooling shipped/used); guest cannot add itself to `active_domains[]`.

- **Ratings**:
  - `defect: high` — Deterministic guest-triggerable hypervisor `BUG_ON` crash whenever a PV64 guest is placed in `active_domains[]`.
  - `trigger under Qubes defaults: low` — Requires dom0 to explicitly add an untrusted PV64 domain to `active_domains[]`, which never happens under Qubes OS defaults.

---

## LEAD X43-0013-05 | xen/common/xenoprof.c:698 | `xenoprof_op_get_buffer()` clobbers `domain_type` before `-EBUSY`, allowing profiling-guard bypass and premature `release_pmu_ownership()`

- **Path from attacker to line**:
  1. PV64 domain `d` invokes `do_xenoprof_op(XENOPROF_get_buffer, arg)` (`xen/common/xenoprof.c:724,755-762`) -> `xenoprof_op_get_buffer(arg)` (`xen/common/xenoprof.c:678-703`), followed (for an active domain) by `do_xenoprof_op(XENOPROF_disable_virq, NULL)` (`xen/common/xenoprof.c:888-903`).

- **What the attacker controls and what goes wrong**:
  While `d` is actively or passively profiled (`d->xenoprof != NULL`), `d` invokes `XENOPROF_get_buffer` again.

  Quoted code in `xen/common/xenoprof.c:691-703` and `888-903`:
  ```c
    if ( d->xenoprof == NULL )
    {
        ret = alloc_xenoprof_struct(d, xenoprof_get_buffer.max_samples, 0);
        if ( ret < 0 )
            return ret;
    }
    else
        d->xenoprof->domain_type = XENOPROF_DOMAIN_IGNORED;

    ret = share_xenoprof_page_with_guest(
        d, virt_to_mfn(d->xenoprof->rawbuf), d->xenoprof->npages);
    if ( ret < 0 )
        return ret;
  ```
  ```c
    case XENOPROF_disable_virq:
    {
        struct xenoprof *x;
        if ( (xenoprof_state == XENOPROF_PROFILING) && 
             (is_active(current->domain)) )
        {
            ret = -EPERM;
            break;
        }
        if ( (ret = reset_active(current->domain)) != 0 )
            break;
        x = current->domain->xenoprof;
        unshare_xenoprof_page_with_guest(x);
        release_pmu_ownership(PMU_OWNER_XENOPROF);
        break;
    }
  ```
  Consequences:
  1. `shown` — **Active profiling guard bypass and premature global PMU release**: Commit `7f6a6e8c0a` moved `d->xenoprof->domain_type = XENOPROF_DOMAIN_IGNORED` before `share_xenoprof_page_with_guest()`. When an active domain `d` calls `XENOPROF_get_buffer` during `xenoprof_state == XENOPROF_PROFILING`, line `698` sets `domain_type = XENOPROF_DOMAIN_IGNORED` before line `700` returns `-EBUSY`. `is_active(d)` then becomes false, allowing `d` to bypass lines `891-896` in `XENOPROF_disable_virq`, remove itself mid-profiling via `reset_active()`, unshare its pages, and execute `release_pmu_ownership(PMU_OWNER_XENOPROF)` at line `901` while hardware PMU counters and NMI profiling are still active for dom0 and other active domains.
  2. `shown` — **Unilateral premature PMU release even outside `XENOPROF_PROFILING`**: Line `901` calls `release_pmu_ownership(PMU_OWNER_XENOPROF)` whenever any single active domain calls `XENOPROF_disable_virq`, without checking `activated == 0` or `adomains == 0`.
  3. `shown` — **Passive profiling silencing**: A passively profiled PV64 domain calling `XENOPROF_get_buffer` sets its own `domain_type = XENOPROF_DOMAIN_IGNORED` at line `698` before `-EBUSY`, causing `xenoprof_log_event()` (`is_profiled(d)`, line `592`) to drop all subsequent samples for `d`.

- **Preconditions under Qubes defaults**:
  - `CONFIG_XENOPROF=y`, `# CONFIG_XSM is not set`, PV64 domain `d`.
  - Requires dom0 to have started active or passive xenoprof profiling of `d` (never happens under Qubes defaults).

- **Decisive observation for a lab test**:
  With dom0 running `XENOPROF_start` (`xenoprof_state == XENOPROF_PROFILING`) with active PV64 guest `d`, observe `d` calling `XENOPROF_disable_virq` returning `-EPERM`, then calling `XENOPROF_get_buffer` (returning `-EBUSY`) followed by `XENOPROF_disable_virq` returning `0` and resetting `pmu_owner` to `0` while `xenoprof_state` remains `XENOPROF_PROFILING`.

- **Duplicate search**:
  - Upstream `git log -L 678,717:xen/common/xenoprof.c 69e8aaf9cc^`: regression introduced by `7f6a6e8c0a` ("xenoprof: adjust ordering of page sharing vs domain type setting", May 2020); unfixed until removal in `69e8aaf9cc`.
  - `xsa-history.tsv`: `7f6a6e8c0a` was a post-XSA-313 cleanup commit.
  - `/srv/qubes-lab/tracker`: `grep -rnw xenoprof_op_get_buffer` returned only chunk/function lists and diff headers. **Not a duplicate.**

- **Comparison with `r44`**:
  Absent in `r44` (removed in `69e8aaf9cc`).

- **Variants**:
  - `xenidx.py similar r43:xen/common/xenoprof.c:xenoprof_op_get_buffer` and `do_xenoprof_op`: checked `add_passive_list()` (sets `domain_type = XENOPROF_DOMAIN_PASSIVE` only after `share_xenoprof_page_with_guest()` succeeds at line `498`, though before `__copy_to_guest()`, see `X43-0013-09`).
  - `xenidx.py query --tree r43 "put_domain skipped or pages left shared after copy_to_guest fails"`: no similar `domain_type` clobber outside `xenoprof.c`.

- **Optional features/modes/parameters and Qubes defaults**:
  - `CONFIG_XENOPROF=y` (`qubes-vmm-xen/config:82`, guest cannot change).
  - Active/passive xenoprof session started by dom0: off by default in Qubes; guest cannot enable.

- **Ratings**:
  - `defect: medium` — Clean state-machine regression from `7f6a6e8c0a` breaking profiling-active invariants and PMU ownership exclusion.
  - `trigger under Qubes defaults: low` — Requires dom0 to actively or passively profile an untrusted PV64 domain.

---

## LEAD X43-0013-06 | xen/common/xenoprof.c:374 | Missing `active_ready[ind]` guards and refcount cleanup in `set_active()`, `reset_active()`, `reset_active_list()`, and `XENOPROF_shutdown` allow `activated` corruption/underflow and domain ref leaks

- **Path from attacker to line**:
  1. Active-listed PV64 domain `d` invokes `do_xenoprof_op(XENOPROF_enable_virq)` (`xen/common/xenoprof.c:849`) -> `set_active(d)` (`xen/common/xenoprof.c:359-377`), or `do_xenoprof_op(XENOPROF_disable_virq)` (`xen/common/xenoprof.c:897`) -> `reset_active(d)` (`xen/common/xenoprof.c:379-402`).
  2. Primary profiler (dom0) invokes `XENOPROF_reset_active_list` (`xen/common/xenoprof.c:765`) -> `reset_active_list()` (`xen/common/xenoprof.c:419-429`) or `XENOPROF_shutdown` (`xen/common/xenoprof.c:918-928`).

- **What the attacker controls and what goes wrong**:
  An active-listed PV64 domain controls the number and ordering of `XENOPROF_enable_virq` and `XENOPROF_disable_virq` calls relative to other active domains.

  Quoted code in `xen/common/xenoprof.c:372-375`, `392-399`, `419-429`, and `920-927`:
  ```c
    x->domain_type = XENOPROF_DOMAIN_ACTIVE;
    active_ready[ind] = 1;
    activated++;
  ```
  ```c
    x->domain_type = XENOPROF_DOMAIN_IGNORED;
    active_ready[ind] = 0;
    active_domains[ind] = NULL;
    activated--;
    put_domain(d);

    if ( activated <= 0 )
        adomains = 0;
  ```
  ```c
  static void reset_active_list(void)
  {
      int i;

      for ( i = 0; i < adomains; i++ )
          if ( active_ready[i] )
              reset_active(active_domains[i]);

      adomains = 0;
      activated = 0;
  }
  ```
  ```c
        if ( xenoprof_state == XENOPROF_INITIALIZED )
        {
            activated = 0;
            adomains=0;
            xenoprof_primary_profiler = NULL;
            backtrace_depth=0;
            ret = 0;
        }
  ```
  Consequences:
  1. `shown` — **Unsigned underflow of `activated`**: `activated` is `static unsigned int` (`xen/common/xenoprof.c:86`). If a listed domain `d` has `d->xenoprof != NULL` (from `XENOPROF_get_buffer`) and calls `XENOPROF_disable_virq` without calling `XENOPROF_enable_virq` (`active_ready[ind] == 0`), `reset_active()` does not check `active_ready[ind]` and executes `activated--` at line `395`, wrapping `0` to `0xffffffffU` (`activated <= 0` at line `398` is false for unsigned wraparound) and wedging `XENOPROF_start` (`activated == adomains` at line `856`).
  2. `shown` — **Repeated `activated++` inflation**: `XENOPROF_enable_virq` checks `xenoprof_state == XENOPROF_READY` only for `xenoprof_primary_profiler` (lines `836-842`), and `set_active()` never checks `active_ready[ind]`, so a listed PV64 guest can call `XENOPROF_enable_virq` repeatedly in any state to increment `activated` arbitrarily past `adomains`.
  3. `shown` — **Permanent `get_domain()` reference leaks (zombie domains)**:
     - In `reset_active()` (lines `398-399`), when one active domain calls `XENOPROF_disable_virq` and drops `activated` to `0` while other entries in `active_domains[]` still have `active_ready[i] == 0`, setting `adomains = 0` abandons those entries and permanently leaks their `get_domain_by_id()` references (`xen/common/xenoprof.c:452`).
     - In `reset_active_list()` (lines `423-425`), any entry with `active_ready[i] == 0` is skipped without `put_domain()`, and calling `reset_active()` mutates the loop bound `adomains` to `0` mid-loop when `activated` reaches `0`.
     - In `XENOPROF_shutdown` (lines `922-923`), `adomains` is zeroed without calling `put_domain()` on any remaining `active_domains[]` entries (and `passive_domains[]` is not reset).
     - `add_active_list()` (lines `445-461`) also permits adding the same `domid` multiple times, which causes `active_index()` to clear only the first slot and leak the duplicate slot's `get_domain()` reference.

- **Preconditions under Qubes defaults**:
  - `CONFIG_XENOPROF=y`, `# CONFIG_XSM is not set`, PV64 domain `d`.
  - Requires dom0 to populate `active_domains[]` via `XENOPROF_set_active` (never happens under Qubes defaults).

- **Decisive observation for a lab test**:
  Have dom0 add `d` and a second domain `d2` via `XENOPROF_set_active`; have `d` call `XENOPROF_get_buffer`, `XENOPROF_enable_virq`, and `XENOPROF_disable_virq` (before `d2` activates). Observe `d2`'s domain refcount never dropping to zero after `xl destroy d2` (zombie domain), or have `d` call `XENOPROF_disable_virq` before `XENOPROF_enable_virq` and observe `XENOPROF_start` permanently returning `-EPERM`.

- **Duplicate search**:
  - Upstream `git log -L 359,402:xen/common/xenoprof.c 69e8aaf9cc^` and `419,429`: largely unchanged since `7ecfc1cfff`; unfixed until removal in `69e8aaf9cc`.
  - `xsa-history.tsv`: `XSA-151` fixed `vcpu` array leaks, not `active_domains[]` refcount leaks.
  - `/srv/qubes-lab/tracker`: `grep -rnw reset_active` and `reset_active_list` returned only `EXP-U26` reachability notes and chunk tables. **Not a duplicate.**

- **Comparison with `r44`**:
  Absent in `r44` (removed in `69e8aaf9cc`).

- **Variants**:
  - `xenidx.py similar r43:xen/common/xenoprof.c:reset_active`: returned `set_active`, `reset_passive`, `reset_active_list`, `is_active`, `add_active_list`, `reset_passive_list`, `active_index`. Checked `reset_passive_list()` (lines `431-443`): unlike `reset_active_list()`, it properly calls `put_domain()` and clears every slot up to `pdomains`.
  - `xenidx.py query --tree r43 "put_domain skipped or pages left shared after copy_to_guest fails"`: no analogous active-list leak outside `xenoprof.c`.

- **Optional features/modes/parameters and Qubes defaults**:
  - `CONFIG_XENOPROF=y` (`qubes-vmm-xen/config:82`, guest cannot change).
  - Dom0 active xenoprof session: off by default in Qubes; guest cannot enable.

- **Ratings**:
  - `defect: medium` — Clear unsigned underflow and domain reference count leaks in active-list management.
  - `trigger under Qubes defaults: low` — Requires dom0 to populate `active_domains[]` with an untrusted PV64 domain.

---

## LEAD X43-0013-07 | xen/common/xenoprof.c:283 | Signed underflow and unsigned wrap of `max_max_samples` in `alloc_xenoprof_struct()` for `nvcpu >= 4096` disables sample clamp and overflows `rawbuf`

- **Path from attacker to line**:
  1. PV64 domain `d` with `nvcpu >= 4096` (up to `MAX_VIRT_CPUS = 8192`, `xen/arch/x86/include/asm/config.h:294`) calls `do_xenoprof_op(XENOPROF_get_buffer, arg)` (`xen/common/xenoprof.c:724,761`) -> `xenoprof_op_get_buffer(arg)` (`xen/common/xenoprof.c:693`) -> `alloc_xenoprof_struct(d, xenoprof_get_buffer.max_samples, 0)` (`xen/common/xenoprof.c:239-326`), or dom0 calls `XENOPROF_set_passive` -> `add_passive_list()` (`xen/common/xenoprof.c:481`).

- **What the attacker controls and what goes wrong**:
  Guest supplies `int32_t max_samples` in `struct xenoprof_get_buffer`.

  Quoted code in `xen/common/xenoprof.c:270-290,309-318`:
  ```c
    bufsize = sizeof(struct xenoprof_buf);
    i = sizeof(struct event_log);
  ...
    /* reduce max_samples if necessary to limit pages allocated */
    max_bufsize = (MAX_OPROF_SHARED_PAGES * PAGE_SIZE) / nvcpu;
    max_max_samples = ( (max_bufsize - bufsize) / i ) + 1;
    if ( (unsigned)max_samples > max_max_samples )
        max_samples = max_max_samples;

    bufsize += (max_samples - 1) * i;
    npages = (nvcpu * bufsize - 1) / PAGE_SIZE + 1;

    d->xenoprof->rawbuf = alloc_xenheap_pages(get_order_from_pages(npages), 0);
  ...
    for_each_vcpu ( d, v )
    {
        xenoprof_buf_t *buf = (xenoprof_buf_t *)
            &d->xenoprof->rawbuf[i * bufsize];

        d->xenoprof->vcpu[v->vcpu_id].event_size = max_samples;
        d->xenoprof->vcpu[v->vcpu_id].buffer = buf;
        xenoprof_buf(d, buf, event_size) = max_samples;
        xenoprof_buf(d, buf, vcpu_id) = v->vcpu_id;
  ```
  With `MAX_OPROF_SHARED_PAGES = 32`, `PAGE_SIZE = 4096` (total 131,072 bytes), `sizeof(struct xenoprof_buf) = 64`, and `sizeof(struct event_log) = 16`:
  - At `nvcpu = 4096` (valid under `MAX_VIRT_CPUS = 8192`): `max_bufsize = 131072 / 4096 = 32`, `(max_bufsize - bufsize) / i + 1 = (32 - 64) / 16 + 1 = -1`, which converts to `unsigned max_max_samples = 0xffffffffU`.
  - Consequences:
    1. `shown` — `(unsigned)max_samples > 0xffffffffU` at line `284` is unconditionally false for every `int32_t max_samples`, completely disabling the upper-bound clamp.
    2. `shown` — A chosen `max_samples` (e.g. negative or large positive causing signed `int` overflow in `bufsize += (max_samples - 1) * i` or `nvcpu * bufsize`) yields a small positive `npages` (so `alloc_xenheap_pages()` succeeds with a small buffer), after which lines `311-317` write `event_size` and `vcpu_id` at `&rawbuf[i * bufsize]` past the allocated xenheap pages (xenheap out-of-bounds write / crash), and `v->event_size` is set to an arbitrarily large `max_samples` past `rawbuf`.

- **Preconditions under Qubes defaults**:
  - `CONFIG_XENOPROF=y`, `# CONFIG_XSM is not set`.
  - Requires a PV64 domain configured with `nvcpu >= 4096`. Under Qubes OS defaults, PV64 stub domains have `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2329`), and HVM/PVH qubes have `HVM_MAX_VCPUS = 128` (`xen/include/public/hvm/hvm_info_table.h:18`) and cannot call `xenoprof_op`.

- **Decisive observation for a lab test**:
  On a Xen 4.19.6 host with a PV64 guest having `4096` vCPUs (impossible on typical Qubes hardware/config), calling `XENOPROF_get_buffer` with `max_samples` crafted to overflow `nvcpu * bufsize` to a small positive value writes out of bounds in `alloc_xenoprof_struct()` lines `316-317`.

- **Duplicate search**:
  - Upstream `git log -L 254,297:xen/common/xenoprof.c 69e8aaf9cc^`: `6e97c4b373`, `ae9926bffc`, `c86ccbf0b7`; arithmetic untouched since initial import (`085f1f2d3a` only fixed `nvcpu == 0`); removed in `69e8aaf9cc`.
  - `xsa-history.tsv`: not addressed by `XSA-146/151/152/313`.
  - `/srv/qubes-lab/tracker`: `grep -rnw alloc_xenoprof_struct` returned only chunk/function lists and a note on OOM `printk` in `verify-carbon-p1.md:60`. **Not a duplicate.**

- **Comparison with `r44`**:
  Absent in `r44` (removed in `69e8aaf9cc`).

- **Variants**:
  - `xenidx.py similar r43:xen/common/xenoprof.c:alloc_xenoprof_struct`: returned only other functions in `xen/common/xenoprof.c`.
  - `xenidx.py query --tree r43 "signed subtraction dividing shared page limit by vcpus wrapped to unsigned clamp"`: checked `default_nr_pages` (`xen/arch/x86/dom0_build.c:327`), `domain_clamp_alloc_bitsize` (`xen/arch/x86/x86_64/mm.c:1131`); no similar signed-to-unsigned clamp bug found.

- **Optional features/modes/parameters and Qubes defaults**:
  - `CONFIG_XENOPROF=y` (`qubes-vmm-xen/config:82`, guest cannot change).
  - PV64 domain `max_vcpus`: `1` for Qubes PV64 stub domains (`tools/libs/light/libxl_dm.c:2329`); guest cannot raise `max_vcpus`.

- **Ratings**:
  - `defect: high` — Signed underflow to `0xffffffffU` disables buffer bounds clamping and leads directly to xenheap out-of-bounds writes in `alloc_xenoprof_struct()`.
  - `trigger under Qubes defaults: low` — Requires a PV64 domain with at least 4096 vCPUs; Qubes PV64 stub domains have 1 vCPU.

---

## LEAD X43-0013-08 | xen/common/xenoprof.c:264 | `alloc_xenoprof_struct()` error paths call `xfree(d->xenoprof)` before setting `d->xenoprof = NULL` against lockless NMI readers

- **Path from attacker to line**:
  1. While dom0 has profiling active (`xenoprof_state == XENOPROF_PROFILING`, NMI callback invoking `is_active(current->domain)` at `xen/arch/x86/oprofile/nmi_int.c:104` and `is_passive(current->domain)` at `xen/arch/x86/oprofile/op_model_ppro.c:149`), a PV64 domain `d` (which has not yet allocated `d->xenoprof`) invokes `do_xenoprof_op(XENOPROF_get_buffer, arg)` (`xen/common/xenoprof.c:755-762`) -> `xenoprof_op_get_buffer()` (`xen/common/xenoprof.c:693`) -> `alloc_xenoprof_struct(d, max_samples, 0)` (`xen/common/xenoprof.c:239-297`).

- **What the attacker controls and what goes wrong**:
  `XENOPROF_get_buffer` is not blocked during `XENOPROF_PROFILING`. `alloc_xenoprof_struct()` stores the pointer in `d->xenoprof` before sub-allocations succeed and frees it before clearing `d->xenoprof`.

  Quoted code in `xen/common/xenoprof.c:131-135`, `254-268`, and `290-297`:
  ```c
  int is_active(struct domain *d)
  {
      struct xenoprof *x = d->xenoprof;
      return ((x != NULL) && (x->domain_type == XENOPROF_DOMAIN_ACTIVE));
  }
  ```
  ```c
    d->xenoprof = xzalloc(struct xenoprof);
    ...
    d->xenoprof->vcpu = xzalloc_array(struct xenoprof_vcpu, d->max_vcpus);
    if ( d->xenoprof->vcpu == NULL )
    {
        xfree(d->xenoprof);
        d->xenoprof = NULL;
        ...
        return -ENOMEM;
    }
    ...
    d->xenoprof->rawbuf = alloc_xenheap_pages(get_order_from_pages(npages), 0);
    if ( d->xenoprof->rawbuf == NULL )
    {
        xfree(d->xenoprof->vcpu);
        xfree(d->xenoprof);
        d->xenoprof = NULL;
        return -ENOMEM;
    }
  ```
  Consequences:
  1. `shown` — On `xzalloc_array()` or `alloc_xenheap_pages()` failure (`-ENOMEM`), `xfree(d->xenoprof)` runs while `d->xenoprof` is still non-NULL. A lockless NMI executing `is_active(d)` or `is_passive(d)` on another vCPU of `d` reads the freed `d->xenoprof` pointer and dereferences `x->domain_type` (use-after-free read in NMI context; if the slot is reallocated with bytes equal to `XENOPROF_DOMAIN_ACTIVE` or `PASSIVE`, `xenoprof_log_event()` at line `598` further dereferences `d->xenoprof->vcpu[vcpu->vcpu_id]`).
  2. `shown` — Even reversing `xfree` and `d->xenoprof = NULL` is insufficient without constructing into a local pointer and publishing `d->xenoprof` only after all allocations succeed, because an NMI can load `x = d->xenoprof` before `d->xenoprof = NULL` and dereference `x` after `xfree`.

- **Preconditions under Qubes defaults**:
  - `CONFIG_XENOPROF=y`, `# CONFIG_XSM is not set`.
  - Requires dom0 to have active xenoprof NMI profiling running (`XENOPROF_PROFILING`), a multi-vCPU PV64 domain `d` (Qubes PV64 stubdoms have 1 vCPU, so `d` cannot simultaneously run `XENOPROF_get_buffer` on one vCPU and take an NMI on another vCPU, though an NMI could fire on the same CPU between `xfree` and `d->xenoprof = NULL` because NMIs are non-maskable even inside `spin_lock(&xenoprof_lock)`!), AND an `xzalloc_array`/`alloc_xenheap_pages` OOM failure.
  - Note: Because NMIs are non-maskable even on a 1-vCPU domain while `d` is inside `do_xenoprof_op()` (where `current->domain == d`), an NMI firing on that same CPU between lines `264-265` or `294-295` still runs `is_active(current->domain)` and `is_passive(current->domain)` on the freed `d->xenoprof`!

- **Decisive observation for a lab test**:
  With xenoprof NMI profiling running and fault injection causing `alloc_xenheap_pages()` to fail inside `alloc_xenoprof_struct()` under ASan/poisoned `xfree`, an NMI firing between `xfree(d->xenoprof)` and `d->xenoprof = NULL` reads poisoned/freed memory in `is_active()`/`is_passive()`.

- **Duplicate search**:
  - Upstream `git log -L 254,297:xen/common/xenoprof.c 69e8aaf9cc^`: `6e97c4b373` (XSA-151) added `xfree(d->xenoprof->vcpu)` but kept `xfree` before `d->xenoprof = NULL`; removed in `69e8aaf9cc`.
  - `xsa-history.tsv`: not addressed by `XSA-146/151/152/313`.
  - `/srv/qubes-lab/tracker`: not reported. **Not a duplicate.**

- **Comparison with `r44`**:
  Absent in `r44` (removed in `69e8aaf9cc`).

- **Variants**:
  - `xenidx.py similar r43:xen/common/xenoprof.c:alloc_xenoprof_struct`: checked `free_xenoprof_pages()` (`xen/common/xenoprof.c:344-345`), which also calls `xfree(x)` before `d->xenoprof = NULL`, but runs only in `complete_domain_destroy()` after all vCPUs are already destroyed (`xen/common/domain.c:1195,1210`).
  - `xenidx.py query --tree r43 "xfree pointer before setting NULL read locklessly from NMI"`: no other NMI-context xenoprof struct publication found.

- **Optional features/modes/parameters and Qubes defaults**:
  - `CONFIG_XENOPROF=y` (`qubes-vmm-xen/config:82`, guest cannot change).
  - Active dom0 xenoprof NMI profiling (`XENOPROF_PROFILING`): off by default in Qubes; guest cannot enable.

- **Ratings**:
  - `defect: medium` — Clear NMI-vs-`xfree` use-after-free window on allocation failure because `d->xenoprof` is published prematurely and freed before NULLing.
  - `trigger under Qubes defaults: low` — Requires dom0 to be running xenoprof NMI profiling plus hypervisor allocation failure during `XENOPROF_get_buffer`.

---

## LEAD X43-0013-09 | xen/common/xenoprof.c:508 | `add_passive_list()` error path on `__copy_to_guest()` failure drops `put_domain(d)` without unsharing `rawbuf` from `current->domain`

- **Path from attacker to line**:
  1. Primary profiler (dom0, `is_hardware_domain(d)`) invokes `do_xenoprof_op(XENOPROF_set_passive, arg)` (`xen/common/xenoprof.c:791-798`) -> `add_passive_list(arg)` (`xen/common/xenoprof.c:463-518`) with `arg` pointing to readable but non-writable memory (so `copy_from_guest` succeeds at line `472` and `__copy_to_guest` fails at line `508`).

- **What the attacker controls and what goes wrong**:
  Primary profiler supplies `arg` and target `passive.domain_id`. (Dom0 is trusted under Qubes threat model; recorded as a clear hypervisor bug per task instructions.)

  Quoted code in `xen/common/xenoprof.c:489-516`:
  ```c
    ret = share_xenoprof_page_with_guest(
        current->domain, virt_to_mfn(d->xenoprof->rawbuf),
        d->xenoprof->npages);
    if ( ret < 0 )
    {
        put_domain(d);
        return ret;
    }

    d->xenoprof->domain_type = XENOPROF_DOMAIN_PASSIVE;
    ...
    if ( __copy_to_guest(arg, &passive, 1) )
    {
        put_domain(d);
        return -EFAULT;
    }
    
    passive_domains[pdomains] = d;
    pdomains++;
  ```
  Consequences:
  1. `shown` — On `__copy_to_guest()` failure (`-EFAULT`), lines `510-511` call `put_domain(d)` without calling `reset_passive(d)` (does not reset `domain_type` to `XENOPROF_DOMAIN_IGNORED` and does not call `unshare_xenoprof_page_with_guest()`), and does not add `d` to `passive_domains[]`.
  2. `shown` — Because `d` has no remaining xenoprof domain reference while `d->xenoprof->rawbuf` pages are owned by `current->domain` (on `current->domain->xenpage_list` with `PGC_allocated | 1`), destroying `d` executes `complete_domain_destroy(d)` -> `free_xenoprof_pages(d)` (`xen/common/xenoprof.c:340`) -> `free_xenheap_pages(x->rawbuf, order)` while those pages are still linked on `current->domain->xenpage_list` and owned/mappable by `current->domain` (xenheap use-after-free and allocator corruption).

- **Preconditions under Qubes defaults**:
  - `CONFIG_XENOPROF=y`.
  - Only `xenoprof_primary_profiler` (`is_hardware_domain(d)` = dom0, trusted) can call `XENOPROF_set_passive`. Untrusted guests cannot reach `add_passive_list()`.

- **Decisive observation for a lab test**:
  From dom0, invoke `XENOPROF_set_passive` for guest `d` with `arg` mapped read-only (returning `-EFAULT`), then destroy `d` and observe `free_xenheap_pages()` freeing pages that remain linked on dom0's `xenpage_list`.

- **Duplicate search**:
  - Upstream `git log -L 463,518:xen/common/xenoprof.c 69e8aaf9cc^`: `e93e0d9d73`, `e7a527e100`, `89e4455a59`; unfixed until removal in `69e8aaf9cc`.
  - `xsa-history.tsv`: not addressed by `XSA-146/151/152/313`.
  - `/srv/qubes-lab/tracker`: `grep -rnw add_passive_list` returned only chunk/function tables and `work/XF43-0009/CHECKLIST.md` (which checked struct size/padding only). **Not a duplicate.**

- **Comparison with `r44`**:
  Absent in `r44` (removed in `69e8aaf9cc`).

- **Variants**:
  - `xenidx.py similar r43:xen/common/xenoprof.c:add_passive_list`: checked `xenoprof_op_get_buffer()` line `716` (also skips unshare on `__copy_to_guest` failure, though there `d == current->domain` so `d->xenheap_pages` keeps `d` alive until `relinquish_memory`, avoiding cross-domain `free_xenheap_pages` UAF).
  - `xenidx.py query --tree r43 "put_domain skipped or pages left shared after copy_to_guest fails"`: checked `copy_domain_page` (`xen/common/memory.c:1888`) and `map_guest_page` (`xen/common/event_fifo.c:423`), both clean.

- **Optional features/modes/parameters and Qubes defaults**:
  - `CONFIG_XENOPROF=y` (`qubes-vmm-xen/config:82`, guest cannot change).
  - Dom0-only (`is_hardware_domain(d)`, line `667`); untrusted guests cannot call `XENOPROF_set_passive`.

- **Ratings**:
  - `defect: medium` — Clear error-path UAF / xenheap corruption when `__copy_to_guest` fails, but dom0-only.
  - `trigger under Qubes defaults: low` — Unreachable by any untrusted domain; requires dom0 (trusted) to invoke `XENOPROF_set_passive` with a read-only buffer.

---

## LEAD X43-0013-10 | xen/common/xenoprof.c:610 | `xenoprof_log_event()` passes unvalidated guest-writable `event_head`/`event_tail` to `xenoprof_buf_space()` (signed int overflow UB and double fetch) and calls `xenoprof_backtrace()` after failed `xenoprof_add_sample()`

- **Path from attacker to line**:
  1. During active xenoprof profiling (`xenoprof_state == XENOPROF_PROFILING`) with `backtrace_depth > 0`, an NMI triggers `nmi_callback` -> `athlon_check_ctrs` / `p4_check_ctrs` / `ppro_check_ctrs` -> `xenoprof_log_event()` (`xen/common/xenoprof.c:582-642`) on a vCPU of active domain `d` (which maps its `xenoprof_buf` RW).

- **What the attacker controls and what goes wrong**:
  An active profiled domain `d` has RW access to `buf->event_head` and `buf->event_tail` (`uint32_t` fields in shared `struct xenoprof_buf`).

  Quoted code in `xen/common/xenoprof.c:522-525` and `608-641`:
  ```c
  static int xenoprof_buf_space(int head, int tail, int size)
  {
      return ((tail > head) ? 0 : size) + tail - head - 1;
  }
  ```
  ```c
    /* Provide backtrace if requested. */
    if ( backtrace_depth > 0 )
    {
        if ( xenoprof_buf_space(xenoprof_buf(d, buf, event_head),
                                xenoprof_buf(d, buf, event_tail),
                                v->event_size) < 2 )
        {
            xenoprof_buf(d, buf, lost_samples)++;
            lost_samples++;
            return;
        }

        /* xenoprof_add_sample() will increment lost_samples on failure */
        if ( !xenoprof_add_sample(d, v, XENOPROF_ESCAPE_CODE, mode,
                                  XENOPROF_TRACE_BEGIN) )
            return;
    }

    if ( xenoprof_add_sample(d, v, pc, mode, event) )
    {
        ...
    }

    if ( backtrace_depth > 0 )
        xenoprof_backtrace(vcpu, regs, backtrace_depth, mode);
  ```
  Consequences:
  1. `shown` — **Signed integer overflow UB**: Lines `610-611` read guest-controlled `uint32_t` `event_head` and `event_tail`, convert them to signed `int` without checking `0 <= head, tail < size`, and pass them to `xenoprof_buf_space()`. Setting `event_tail = 0x7fffffff` (`INT_MAX`) and `event_head = 0xffffffff` (`-1`) triggers signed integer overflow (`0 + INT_MAX - (-1) - 1`).
  2. `shown` — **Double fetch / orphan trace**: `event_head` and `event_tail` are fetched at lines `610-611` and re-fetched in `xenoprof_add_sample()` at lines `535-536` (which does validate both against `v->event_size` before indexing `event_log[]`, preventing out-of-bounds memory access). Additionally, line `640-641` invokes `xenoprof_backtrace()` even when `xenoprof_add_sample()` at line `625` returned `0`.

- **Preconditions under Qubes defaults**:
  - `CONFIG_XENOPROF=y`.
  - Requires dom0 to start active xenoprof profiling on `d` with `XENOPROF_set_backtrace` (`backtrace_depth > 0`), which never occurs under Qubes OS defaults.

- **Decisive observation for a lab test**:
  Under UBSan (or active xenoprof profiling with `backtrace_depth > 0`), have active guest `d` write `event_tail = 0x7fffffff` and `event_head = 0xffffffff` into its shared `xenoprof_buf`; observe UBSan signed integer overflow in `xenoprof_buf_space()` (`xen/common/xenoprof.c:524`) called from `xenoprof_log_event()` (`xen/common/xenoprof.c:610`).

- **Duplicate search**:
  - Upstream `git log -L 608,642:xen/common/xenoprof.c 69e8aaf9cc^`: `50ef9a3cb2` (XSA-313) intentionally left lines `610-612` unvalidated because `xenoprof_add_sample()` re-checks before indexing; removed in `69e8aaf9cc`.
  - `xsa-history.tsv`: `XSA-313` (`50ef9a3cb2`).
  - `/srv/qubes-lab/tracker`: `grep -rnw xenoprof_log_event` returned only `EXP-U26` notes (which did not flag the signed integer overflow at `610-612` or unchecked line `640`) and chunk tables. **Not a duplicate.**

- **Comparison with `r44`**:
  Absent in `r44` (removed in `69e8aaf9cc`).

- **Variants**:
  - `xenidx.py similar r43:xen/common/xenoprof.c:xenoprof_log_event`: checked `xenoprof_add_sample` (properly validates `head` and `tail` at line `540` before calling `xenoprof_buf_space` at line `546`) and `xenoprof_add_trace`.
  - `xenidx.py query --tree r43 "ring buffer head tail space calculation on guest shared memory without validation"`: checked `raw_get_buffer_space` (`tools/libs/vchan/io.c:161-170`, uses unsigned `uint32_t` arithmetic and clamps `ready > wr_ring_size(ctrl)` to `0`) and `vm_event_ring_available` (`xen/common/vm_event.c:108-118`, uses Xen ring macros on hypervisor-owned ring state).

- **Optional features/modes/parameters and Qubes defaults**:
  - `CONFIG_XENOPROF=y` (`qubes-vmm-xen/config:82`, guest cannot change).
  - Dom0 active xenoprof profiling with `backtrace_depth > 0`: off by default in Qubes; guest cannot enable.

- **Ratings**:
  - `defect: low` — Signed integer overflow UB in `xenoprof_buf_space()` and unnecessary `xenoprof_backtrace()` call after failed sample, but `xenoprof_add_sample()` prevents out-of-bounds writes.
  - `trigger under Qubes defaults: low` — Requires dom0 to actively profile an untrusted PV64 guest with backtracing enabled.
