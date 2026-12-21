# Findings — X44-0108 (`xen/arch/x86/include/asm/p2m.h:1-1134`)

## LEAD X44-0108-01 | xen/arch/x86/include/asm/p2m.h:541 | get_gfn_query_unlocked walks host P2M without p2m_read_lock, racing with p2m_teardown and non-atomic NPT/EPT walks

- **Path from attacker to the line:**
  1. **Stubdom / guest `HVMOP_get_mem_type`:** PV64 stubdom (on its target HVM domain) or HVM/PVH qube (on `DOMID_SELF`) invokes `__HYPERVISOR_hvm_op(HVMOP_get_mem_type, arg)` -> `do_hvm_op()` (`xen/arch/x86/hvm/hvm.c:5113-5116`) -> `hvmop_get_mem_type()` (`hvm.c:5026-5079`). `hvmop_get_mem_type()` locks `d = rcu_lock_domain_by_any_id(a.domid)` (`hvm.c:5037`, no `d->is_dying` check), passes `xsm_hvm_param(XSM_TARGET, d, HVMOP_get_mem_type)` (`hvm.c:5041`, `xen/include/xsm/dummy.h:548-553`), checks `is_hvm_domain(d)`, and calls `get_gfn_query_unlocked(d, a.pfn, &t)` (`hvm.c:5054`).
  2. **HVM/PVH guest emulation / fault callers:** HVM/PVH guest triggers string I/O, MMIO, PAT lookup, or EPT violation -> `hvmemul_do_io()` (`xen/arch/x86/hvm/emulate.c:353`), `hvmemul_rep_{ins,outs,movs,stos}()` (`emulate.c:1855,1937,2016-2017,2157`), `get_pat_flags()` (`xen/arch/x86/hvm/mtrr.c:350`), or `ept_handle_violation()` (`xen/arch/x86/hvm/vmx/vmx.c:3911,3941`) -> `get_gfn_query_unlocked(currd, gfn, &p2mt)`.
  3. `get_gfn_query_unlocked()` (`xen/arch/x86/include/asm/p2m.h:541-548`) calls `_get_gfn_type_access(p2m_get_hostp2m(d), _gfn(gfn), t, &a, 0, NULL, 0)` (`p2m.h:467-482`) -> `p2m_get_gfn_type_access(..., locked = false)` (`xen/arch/x86/mm/p2m.c:295-308`) -> `p2m->get_entry()` (`ept_get_entry()` at `xen/arch/x86/mm/p2m-ept.c:1008` on Intel, or `p2m_pt_get_entry()` at `xen/arch/x86/mm/p2m-pt.c:768` on AMD) with neither `p2m_lock` nor `p2m_read_lock` held.

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/include/asm/p2m.h:541-548
  static inline mfn_t get_gfn_query_unlocked(struct domain *d,
                                             unsigned long gfn,
                                             p2m_type_t *t)
  {
      p2m_access_t a;
      return _get_gfn_type_access(p2m_get_hostp2m(d), _gfn(gfn), t, &a, 0,
                                  NULL, 0);
  }
  ```
  The attacker controls `gfn` (`a.pfn` or guest GPA), target `a.domid` (self or stubdom target), and concurrent P2M updates (`XENMEM_populate_physmap`/`XENMEM_exchange` with `extent_order = 9`). Because `get_gfn_query_unlocked()` passes `locked = 0` without taking `p2m_read_lock(p2m)` (contrast `p2m_get_page_from_gfn()` at `p2m.c:397-402`), two defects occur:
  1. **P2M page-table UAF against `p2m_teardown()` (Intel EPT and AMD NPT; incomplete XSA-410 fix):**
     - `shown`: During `domain_kill(d)` -> `domain_relinquish_resources(d)` -> `hap_teardown(d)` (`xen/arch/x86/mm/hap/hap.c:620`) -> `p2m_teardown(p2m_get_hostp2m(d), false, preempted)` (`xen/arch/x86/mm/p2m-basic.c:160-192`), `d` remains in `domlist` (`rcu_lock_domain_by_any_id` still returns `d`), `d->is_dying` is `DOMDYING_dying`, and `p2m_teardown()` only holds `p2m_lock(p2m)`. It zeroes the root page and frees every non-root L3/L2/L1 page in `p2m->pages` via `hap_free_p2m_page()` -> `hap_free()` (`hap.c:265-270`), which immediately calls `free_domheap_page(pg)` with no RCU grace period. A concurrent unlocked walker in `ept_get_entry()` (`p2m-ept.c:1040-1074`) or `p2m_pt_get_entry()` (`p2m-pt.c:808-912`) that read an L4/L3/L2 entry before zeroing dereferences freed P2M page-table memory.
     - `inferred`: If the freed table page is reallocated and overwritten (e.g. by the stubdom or another domain), `ept_next_level()` (`p2m-ept.c:361`) or `p2m_pt_get_entry()` (`p2m-pt.c:867,905`) passes attacker-controlled or non-PTE MFN bits to `map_domain_page()`, causing either a hypervisor `#PF` host crash (unmapped directmap MFN) or a read of arbitrary host physical memory whose type bits (`sa_p2mt` / PTE bits 52..58) are returned in `a.mem_type` (and on AMD NPT, `p2m_flags_to_type()` can return 0..127, causing UB shift >= 64 in `p2m_to_mask`).
  2. **Live non-atomic PTE double-read race on AMD NPT (and multi-field leaf read on Intel EPT):**
     - `shown`: In `p2m_pt_get_entry()` (`xen/arch/x86/mm/p2m-pt.c:831-868` and `873-906`), `*l3e` and `*l2e` are read separately for flags (`l*e_get_flags(*l*e)`) and MFN (`l*e_get_mfn(*l*e)`) without `read_atomic()` or locking. If a second vCPU concurrently replaces an L2 non-leaf pointer with a 2 MiB superpage (`_PAGE_PSE` pointing to guest RAM via `XENMEM_populate_physmap` / `XENMEM_exchange` order 9) or invalidates it (`0`) between lines 873 and 900, line 905 maps guest RAM (or MFN 0) as an L1 table and reads `*l1e` from it (likewise for `*l3e` with 1 GiB superpages if aligned). In `ept_get_entry()` (`p2m-ept.c:1075-1108`), leaf fields (`sa_p2mt`, `recalc`, `access`, `mfn`) are read non-atomically across multiple loads.
     - `inferred`: On AMD NPT, mapping guest RAM as an L2/L1 table lets a guest inject forged PTEs into `p2m_pt_get_entry()` (returning forged `p2m_type_t` to callers, tripping the debug `ASSERT` at `p2m-pt.c:932`, or if triggered at L3, passing a guest-chosen MFN to `map_domain_page()` at line 905).

- **Preconditions under Qubes defaults:**
  - HAP (Intel EPT or AMD NPT) enabled (`CONFIG_HVM=y`, `# CONFIG_SHADOW_PAGING is not set`), dummy XSM (`# CONFIG_XSM is not set`).
  - Teardown UAF requires `HVMOP_get_mem_type` from a PV64 stubdom (`XSM_TARGET`) while `domain_kill(target)` runs `p2m_teardown()`. Under normal `libxl__domain_destroy()` (`tools/libs/light/libxl_domain.c:1144-1159`), `libxl__destroy_domid(&dds->stubdom)` pauses the stubdom synchronously before target teardown unless the target is destroyed independently or stubdom teardown is delayed asynchronously (e.g., PCI detach); could not establish whether Qubes `qubesd`/libvirt ever destroys the target before the stubdom pauses.
  - Live AMD NPT race requires an AMD host (`p2m_pt_get_entry`) and an HVM/PVH qube with >= 2 vCPUs.

- **Decisive observation for a lab test:**
  - Verify whether taking `p2m_read_lock(p2m)` around the lookup (or switching `hvmop_get_mem_type` to `get_gfn_query`/`put_gfn` plus `d->is_dying` check) prevents any concurrent P2M walk during `p2m_teardown()` (observable via instrumentation or debug build when destroying an HVM target under continuous `HVMOP_get_mem_type` queries from a remote permitted domain).
  - On AMD (`amd1bm`), inspect `objdump` of `p2m_pt_get_entry` in release `xen-syms` for distinct loads of `*l2e`/`*l3e`, and observe whether concurrent order-9 physmap updates and `HVMOP_get_mem_type(DOMID_SELF)` produce a `mem_type` read from guest RAM contents.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable`): `get_gfn_query_unlocked()` (`xen/arch/x86/include/asm/p2m.h:541-548`) is unchanged since `5205bda5f1` (style cleanup) / `6b719c3d7a` (2011), and `hvmop_get_mem_type()` still calls it unlocked.
  - `xsa-history.tsv`: XSA-410 (`1df52a270225`) kept the root P2M table allocated during `p2m_teardown(p2m, false, ...)` under `p2m_lock`, and XSA-480 (`4bc2e5333a`) added `p2m_tlb_flush_sync` before freeing P2M pages, but neither fixed unlocked software walks via `get_gfn_query_unlocked()`.
  - Tracker `/srv/qubes-lab/tracker`: **Overlaps with `work/XF44-0038/FINDINGS.md` (`LEAD X44-0038-01`)**, which reported the `hvmop_get_mem_type()` (`hvm.c:5054`) caller of `get_gfn_query_unlocked()`. This lead documents the root defect in `get_gfn_query_unlocked()` itself (affecting both `hvmop_get_mem_type()` and the live-domain `current->domain` callers) and its relation to XSA-410. No advisory, issue, or PR exists yet.

- **Comparison with `r43`:**
  - Identical code in `r43` at `xen/arch/x86/include/asm/p2m.h:536-543`, `xen/arch/x86/hvm/hvm.c:5061`, and `xen/arch/x86/mm/hap/hap.c:262`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/include/asm/p2m.h:get_gfn_query_unlocked`: checked top hits `get_gfn_type`, `_get_gfn_type_access`, `get_gfn_type_access`, `p2m_get_gfn_type_access`, `p2m_get_page_from_gfn` (`p2m.c:397-402` properly acquires `p2m_read_lock`), `get_mfn_from_pfn` (`mm.c:4738` dom0-only, uses locked `get_gfn_query`), `_p2m_get_mem_access` (`mem_access.c:59` properly uses `gfn_lock`).
  - `xenidx.py query --tree r44 "unlocked p2m lookup racing with teardown or page table modification"`: checked `p2m_pt_get_entry` (`p2m-pt.c:768`, non-atomic reads above), `ept_walk_table` (`p2m-ept.c:1119-1165`, also walks EPT unlocked without `read_atomic` on the fatal `ept_handle_violation` crash path before `domain_crash(d)`), `relinquish_p2m_mapping` (`p2m.c:2143`, holds `p2m_lock`), `p2m_flush_table_locked` (holds `p2m_lock`).

- **Optional features / modes / parameters and Qubes defaults:**
  - `CONFIG_HVM=y`, HAP (EPT/NPT): enabled by default in Qubes `r44/xen/.config` and `qubes-core-admin/templates/libvirt/xen.xml` (`virt_mode` `pvh`/`hvm`); guest cannot change.
  - PV64 Linux stubdom: default for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`, `libxl_dm.c:2070`); guest cannot change.
  - `CONFIG_DOMU_MAX_ORDER=9` (`xen/arch/x86/include/asm/config.h:18`), `CONFIG_PTDOM_MAX_ORDER=12` (`memory.c:60`): Qubes does not override `memop-max-order` in `CONFIG_CMDLINE`; guest cannot change.
  - Independent target teardown vs stubdom pause order in Qubes `qubesd`: `unknown`.

- **Ratings:**
  - `defect: high` — Unlocked P2M walk directly causes page-table UAF against `p2m_teardown()`/`free_domheap_page()` and non-atomic PTE double-reads on AMD NPT.
  - `trigger under Qubes defaults: medium` — Reachable by default HVM/PVH qubes and PV64 stubdoms, but Intel teardown UAF is gated by `libxl__domain_destroy` normally pausing the stubdom first, and the live NPT double-read race applies to AMD hosts with >= 2 vCPUs.

---

## LEAD X44-0108-02 | xen/arch/x86/include/asm/p2m.h:1052 | p2m_entry_modify skips p2m->ioreq.entry_count decrement when a superpage replaces an L1 table containing p2m_ioreq_server entries

- **Path from attacker to the line:**
  1. Setup: PV64 stubdom (`XSM_DM_PRIV` over target HVM domain `d`) creates an ioreq server (`XEN_DMOP_create_ioreq_server`), maps `HVMMEM_ioreq_server` (`XEN_DMOP_map_mem_type_to_ioreq_server`, `xen/arch/x86/hvm/dm.c:397`), and marks at least one 4 KiB RAM page `G` inside a 2 MiB-aligned region `[G_base, G_base + 512)` as `HVMMEM_ioreq_server` via `XEN_DMOP_set_mem_type` (`dm.c:218-275`) -> `p2m_change_type_one()` (`p2m.c:819-842`) -> `p2m_set_entry(..., PAGE_ORDER_4K, p2m_ioreq_server, ...)` -> `p2m_entry_modify(..., level = 1)` (`p2m.h:1062`), setting `p2m->ioreq.entry_count = 1`.
  2. Trigger: HVM guest `d` invokes `__HYPERVISOR_memory_op` with `XENMEM_populate_physmap` (`xen/common/memory.c:229-410`) or `XENMEM_exchange` (`memory.c:665-907`) passing `extent_order = 9` (`<= CONFIG_DOMU_MAX_ORDER = 9`, or up to `12` for driver domains `sys-net`/`sys-usb`) at `gpfn = G_base` -> `guest_physmap_add_page(d, _gfn(G_base), mfn, 9)` (`xen/arch/x86/mm/physmap.c:53`) -> `p2m_add_page(d, _gfn(G_base), mfn, 9, p2m_ram_rw)` (`xen/arch/x86/mm/p2m.c:623-758`).
  3. `p2m_add_page()` loops `i = 0..511` (`p2m.c:656-717`): `p2m_is_special(p2m_ioreq_server)` is false (`p2m.h:151-153` excludes `p2m_ioreq_server`) and `p2m_is_ram(p2m_ioreq_server)` is true (`p2m.h:88`), so it clears M2P and proceeds to `p2m_set_entry(p2m, _gfn(G_base), mfn, 9, p2m_ram_rw, p2m->default_access)` (`p2m.c:758`).
  4. `p2m_set_entry()` (`p2m.c:438-442`) sees 2 MiB alignment (`order = PAGE_ORDER_2M`) and invokes `ept_set_entry()` (`xen/arch/x86/mm/p2m-ept.c:795`, `target = 1`) or `p2m_pt_set_entry()` (`xen/arch/x86/mm/p2m-pt.c:567`, `page_order = PAGE_ORDER_2M`).
  5. Both overwrite the non-leaf L2 entry (pointing to the L1 table containing the `p2m_ioreq_server` entry) with a 2 MiB superpage entry, calling `atomic_write_ept_entry(..., level = 1)` (`p2m-ept.c:45`, passes `level + 1 = 2`) or `write_p2m_entry(..., level = 2)` (`p2m-pt.c:132`) -> `p2m_entry_modify(..., level = 2)` (`xen/arch/x86/include/asm/p2m.h:1045-1053`), followed by `ept_free_entry()` (`p2m-ept.c:995`) or `p2m_free_entry()` (`p2m-pt.c:760`), which frees the L1 table without decrementing `p2m->ioreq.entry_count`.

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/include/asm/p2m.h:1045-1064
  static inline int p2m_entry_modify(struct p2m_domain *p2m, p2m_type_t nt,
                                     p2m_type_t ot, mfn_t nfn, mfn_t ofn,
                                     unsigned int level)
  {
      BUG_ON(!level);
      BUG_ON(level > 1 && (nt == p2m_ioreq_server || nt == p2m_map_foreign));

      if ( level != 1 || (nt == ot && mfn_eq(nfn, ofn)) )
          return 0;

      switch ( nt )
      {
      case p2m_ioreq_server:
          p2m->ioreq.entry_count++;
          break;
  ```
  The attacker controls `extent_order = 9` and 2 MiB-aligned `gpfn = G_base` overlapping a 4 KiB `p2m_ioreq_server` entry. Unlike `p2m_is_special()` types (rejected at `p2m.c:687`), `p2m_populate_on_demand` (counted in `pod_count` at `p2m.c:708`), and `p2m_ram_shared`/`p2m_is_paging()` (handled at `p2m.c:660,711`), `p2m_ioreq_server` is neither rejected nor counted when `p2m_add_page()` replaces an L1 subtree with a superpage, and `p2m_entry_modify()` returns `0` immediately at `p2m.h:1052` whenever `level != 1`.
  - `shown`: `p2m->ioreq.entry_count` remains permanently `> 0` even after zero `p2m_ioreq_server` entries exist in the domain's P2M.
  - `shown`: Subsequent `p2m_set_ioreq_server()` (`p2m.c:209`) fails permanently with `-EBUSY` once the original ioreq server unmaps `HVMMEM_ioreq_server`, preventing any ioreq server from re-mapping `HVMMEM_ioreq_server` for `d`.
  - `shown`: `hap_enable_log_dirty()` (`xen/arch/x86/mm/hap/hap.c:183`) fails permanently with `-EBUSY`, preventing global log-dirty mode (live migration / save) for `d`.
  - `shown`: `XEN_DMOP_map_mem_type_to_ioreq_server(flags = 0)` (`xen/arch/x86/hvm/dm.c:423-441`) scans all GFNs up to `p2m->max_mapped_pfn` instead of stopping early when `entry_count` hits 0 (preemptible every 256 GFNs).

- **Preconditions under Qubes defaults:**
  - Any HVM qube (`sys-net`, `sys-usb`, HVM AppVMs) with a PV64 stubdom using `HVMMEM_ioreq_server` (either QEMU itself or a compromised stubdom calling `XEN_DMOP_map_mem_type_to_ioreq_server` + `XEN_DMOP_set_mem_type`).
  - `CONFIG_HVM=y`, `CONFIG_IOREQ_SERVER=y`, HAP enabled, `CONFIG_DOMU_MAX_ORDER=9` (all Qubes defaults).
  - Could not establish whether Qubes's default QEMU in `qemu-stubdom-linux` maps `HVMMEM_ioreq_server` during normal boot (a compromised stubdom can always do so on its target via `XSM_DM_PRIV`).

- **Decisive observation for a lab test:**
  - On an HVM qube with one 4 KiB page marked `HVMMEM_ioreq_server` in a 2 MiB-aligned block, after the guest maps a 2 MiB extent over that block via `XENMEM_exchange` or `XENMEM_populate_physmap` (`extent_order = 9`) and the stubdom unmaps `HVMMEM_ioreq_server`, observe that re-mapping `HVMMEM_ioreq_server` via `XEN_DMOP_map_mem_type_to_ioreq_server` fails with `-EBUSY` (and `hap_enable_log_dirty` returns `-EBUSY`) because `p2m->ioreq.entry_count` stays non-zero despite zero `p2m_ioreq_server` entries in the P2M.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable`): `p2m_entry_modify()` (`xen/arch/x86/include/asm/p2m.h:1052`) and `p2m_add_page()` (`xen/arch/x86/mm/p2m.c:656-758`) have identical logic; not fixed.
  - `xsa-history.tsv`: no XSA addresses `p2m->ioreq.entry_count` leaking on superpage replacement.
  - Tracker `/srv/qubes-lab/tracker`: zero hits for `p2m_entry_modify` or `ioreq.entry_count` leak.

- **Comparison with `r43`:**
  - Identical defect in `r43` at `xen/arch/x86/include/asm/p2m.h:1034` and `xen/arch/x86/mm/p2m.c:656-758`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/include/asm/p2m.h:p2m_entry_modify`: checked `set_typed_p2m_entry` (`p2m.c:1079` returns `cur_order + 1` whenever `cur_order < order`, preventing superpage overwrite of 4 KiB entries), `p2m_remove_entry` (`p2m.c:549`, callers only pass `order = 0`), `p2m_change_type_one` (4 KiB only).
  - `xenidx.py query --tree r44 "superpage replacing level 1 page table without updating entry count"`: checked `p2m_pod_zero_check_superpage` (`p2m-pod.c:721-894`, verifies every entry is `p2m_ram_rw`/`p2m_ram_logdirty` before replacing with a 2 MiB PoD entry; PoD is also off by default).

- **Optional features / modes / parameters and Qubes defaults:**
  - `CONFIG_HVM=y`, `CONFIG_IOREQ_SERVER=y`, HAP (`opt_hap_2mb=true`): enabled by default in `r44/xen/.config` and `qubes-core-admin/templates/libvirt/xen.xml`; guest cannot disable.
  - `CONFIG_DOMU_MAX_ORDER=9` (`xen/arch/x86/include/asm/config.h:18`), `CONFIG_PTDOM_MAX_ORDER=12` (`memory.c:60`): default in Qubes Xen build; guest cannot raise.

- **Ratings:**
  - `defect: medium` — Clean accounting leak in Xen's P2M (`p2m->ioreq.entry_count` diverges permanently from actual P2M entries), but impact is limited to self/target ioreq server re-mapping and log-dirty (`-EBUSY`), not host crash or cross-domain isolation break.
  - `trigger under Qubes defaults: high` — Both `XENMEM_populate_physmap`/`XENMEM_exchange` (`order=9`) from an HVM qube and `XEN_DMOP_set_mem_type(HVMMEM_ioreq_server)` from its PV64 stubdom are permitted under Qubes defaults.

---

## LEAD X44-0108-03 | xen/arch/x86/include/asm/p2m.h:1101 | p2m_entry_modify foreign-page refcount check breaks relinquish_p2m_mapping with -EILSEQ (and lacks switch(nt) rollback)

- **Path from attacker to the line:**
  1. A translated (PVH or HVM) domain `T` with `XSM_TARGET`/`XSM_DM_PRIV` over another domain `F` (e.g., a PVH stubdomain or PVH dom0/toolstack domain; NOT Qubes's default PV64 stubdomain) maps a normal RAM page `pg` of `F` into `T`'s P2M via `XENMEM_add_to_physmap_batch(XENMAPSPACE_gmfn_foreign)` -> `p2m_add_foreign()` (`xen/arch/x86/mm/p2m.c:1903-1990`) -> `set_foreign_p2m_entry()` (`p2m.c:1175`) -> `p2m_entry_modify()` (`p2m.h:1065-1077`). After `p2m_add_foreign()` drops its temporary ref at `p2m.c:1983`, `pg->count_info` has `PGC_allocated` set and `(ci & PGC_count_mask) == 2` (1 for `PGC_allocated` + 1 for `T`'s P2M entry; or `count == 1` without `PGC_allocated` if `F` already died).
  2. When `T` is destroyed without first unmapping that foreign GFN, dom0 invokes `XEN_DOMCTL_destroydomain` -> `domain_kill(T)` (`xen/common/domain.c:1333`) -> `domain_relinquish_resources(T)` (`xen/arch/x86/domain.c:2522`) -> `relinquish_p2m_mapping(T)` (`xen/arch/x86/mm/p2m.c:2132-2190`).
  3. `relinquish_p2m_mapping()` (`p2m.c:2155-2164`) queries the entry with `_get_gfn_type_access(p2m, _gfn(gfn), &t, &a, 0, &order, 0)` (acquiring no page reference) and calls `p2m_set_entry(p2m, _gfn(gfn), INVALID_MFN, 0, p2m_invalid, p2m->default_access)` -> `atomic_write_ept_entry()` / `write_p2m_entry()` -> `p2m_entry_modify(p2m, p2m_invalid, p2m_map_foreign, INVALID_MFN, ofn, 1)` (`xen/arch/x86/include/asm/p2m.h:1090-1110`).

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/include/asm/p2m.h:1090-1110
      case p2m_map_foreign:
      {
          struct page_info *pg = mfn_valid(ofn) ? mfn_to_page(ofn) : NULL;
          unsigned long ci = pg ? ACCESS_ONCE(pg->count_info) : 0;

          if ( !pg || p2m != p2m_get_hostp2m(p2m->domain) ||
               /*
                * Rely on the caller also holding a reference to the page, so
                * that the put_page() below doesn't cause the page to be
                * freed, as it still has to be removed from the p2m.
                */
               (ci & PGC_count_mask) <= (ci & PGC_allocated ? 2 : 1) ||
               !p2m->nr_foreign )
          {
              ASSERT_UNREACHABLE();
              return -EILSEQ;
          }
          put_page(pg);
          p2m->nr_foreign--;
          break;
      }
  ```
  Commit `ac607edc2e` ("x86/p2m: clarify foreign map handling in p2m_entry_modify()", Feb 2026, marked "No functional change intended") added line 1101 requiring every caller removing `p2m_map_foreign` to hold an extra page reference (`count >= 3` when `PGC_allocated` is set, `count >= 2` when clear). `XENMEM_remove_from_physmap` (`xen/common/memory.c:1795-1800`) holds an extra reference via `get_page_from_gfn()`, but `relinquish_p2m_mapping()` (`p2m.c:2155-2164`) does not take one.
  - `shown`: For any foreign RAM page with no unrelated third-party holder (`count == 2` with `PGC_allocated`, or `count == 1` after `F` relinquishes `PGC_allocated`), `(ci & PGC_count_mask) <= (ci & PGC_allocated ? 2 : 1)` evaluates true (`2 <= 2` or `1 <= 1`). `p2m_entry_modify()` hits `ASSERT_UNREACHABLE()` (panicking debug builds) and returns `-EILSEQ` (`-84`).
  - `shown`: `relinquish_p2m_mapping()` (`p2m.c:2165-2172`) aborts with `-EILSEQ`, which `domain_relinquish_resources()` (`xen/arch/x86/domain.c:2522-2524`) propagates directly out of `domain_kill()`, leaving domain `T` permanently unkillable (zombie domain pinning all its RAM and pinning `F`'s foreign page reference so `F` also cannot finish destruction).
  - `shown` (secondary error-path defect in `p2m_entry_modify()`): `switch (nt)` (`p2m.h:1055-1081`) increments `p2m->ioreq.entry_count` or acquires a page ref via `page_get_owner_and_reference(nfn)` and increments `p2m->nr_foreign` before `switch (ot)` (`p2m.h:1083-1114`) validates and can return `-EILSEQ` at line 1105 without rolling back `switch (nt)` (latent today because existing callers forbid replacing `p2m_map_foreign` with `p2m_ioreq_server` or another `p2m_map_foreign`).

- **Preconditions under Qubes defaults:**
  - Requires a translated (PVH or HVM) domain `T` that holds `XSM_TARGET` (`xsm_map_gmfn_foreign`) or `XSM_DM_PRIV` (`xsm_domain_resource_map`) over another domain `F`.
  - Under Qubes OS 4.3/4.4 defaults, stubdomains are PV64 (`tools/libs/light/libxl_dm.c:2070`, `LIBXL_DOMAIN_TYPE_PV`, `!paging_mode_translate`) and dom0 is PV, so no untrusted domain can create a `p2m_map_foreign` entry in a translated domain unless PVH stubdomains or PVH dom0/toolstack domains are configured. (An HVM/PVH domU cannot map its own pages or `DOMID_XEN` as `p2m_map_foreign`: `p2m.c:1924` rejects `tdom == fdom`, `memory.c:1433` uses `rcu_lock_remote_domain_by_id`, and `xsm_map_gmfn_foreign` rejects unprivileged `tdom` -> `dom_xen`.)

- **Decisive observation for a lab test:**
  - On Xen 4.22 (`r44`), create a translated (PVH/HVM) domain `T` permitted to map a normal RAM page of another domain `F` via `XENMAPSPACE_gmfn_foreign`, leave the mapping installed, and run `xl destroy T`; observe `relinquish_p2m_mapping()` logging `"failed to unmap foreign page ... error -84"` (`-EILSEQ`) and `domain_kill(T)` failing permanently (leaving `T` in dying zombie state).

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable` HEAD): commit `ac607edc2e` (2026-02-19) introduced `p2m.h:1101`, and `relinquish_p2m_mapping()` (`xen/arch/x86/mm/p2m.c:2136-2194`) in HEAD still takes no page reference; unfixed upstream.
  - `xsa-history.tsv`: no XSA covers this regression.
  - Tracker `/srv/qubes-lab/tracker`: zero hits for this defect (`EXP-U67-ver` only archived the xen-devel index line for `[PATCH] x86/p2m: clarify foreign map handling in p2m_entry_modify()`).

- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/include/asm/p2m.h:1072-1080`) does **not** have commit `ac607edc2e`, so `r43` does not fail with `-EILSEQ` in `relinquish_p2m_mapping()`. However, `r43` drops the page reference via `put_page(mfn_to_page(ofn))` inside `p2m_entry_modify()` *before* clearing the PTE and flushing TLBs/IOMMU (`atomic_write_ept_entry` / `write_p2m_entry`), which is the exact pre-flush UAF hazard that `ac607edc2e` intended to guard against.

- **Variants (`xenidx.py`):**
  - `xenidx.py query --tree r44 "remove foreign mapping from p2m during teardown drop page reference"`: checked `relinquish_p2m_mapping()` (`p2m.c:2132-2190`, confirmed missing caller ref), `XENMEM_remove_from_physmap` (`memory.c:1795-1800`, properly holds `get_page_from_gfn` ref across `guest_physmap_remove_page`), `p2m_remove_entry()` (`p2m.c:538-600`, only called for `p2m_map_foreign` from `XENMEM_remove_from_physmap` which holds ref).

- **Optional features / modes / parameters and Qubes defaults:**
  - PVH/HVM stubdomain or PVH dom0: **off** under Qubes defaults (`tools/libs/light/libxl_dm.c:2070` creates `LIBXL_DOMAIN_TYPE_PV` stubdomains; `qubes-core-admin/templates/libvirt/xen.xml:196` uses `stubdom-linux`); guest cannot change.
  - `CONFIG_HVM=y`: enabled in `r44/xen/.config`; guest cannot change.

- **Ratings:**
  - `defect: high` — Clear deterministic regression in Xen 4.22 (`r44`) and `4.23-unstable` (`ac607edc2e` vs `relinquish_p2m_mapping()`) that panics debug builds and permanently wedges domain destruction (`-EILSEQ` zombie deadlock) on any translated domain exiting with a foreign RAM mapping.
  - `trigger under Qubes defaults: low` — Default Qubes stubdomains are PV64 (`!paging_mode_translate`) and dom0 is PV, so no untrusted domain under Qubes defaults can install `p2m_map_foreign` entries in a translated domain (would become `high` if Qubes adopts PVH stubdomains).
