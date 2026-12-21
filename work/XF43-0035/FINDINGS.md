# Findings — Chunk X43-0035 (`xen/common/grant_table.c:2589-4065`, tree `r43`)

## LEAD X43-0035-01 | xen/common/grant_table.c:3640 | _cache_flush passes unaligned v+=offset to clean_dcache_va_range, flushing PAGE_SIZE into mfn+1 and crashing Xen on unmapped page

- **Path from attacker to line:**
  1. Unprivileged x86 PV64 guest (under Qubes R4.3 defaults, any PV64 Linux stubdomain `*-dm` running for an HVM qube such as `sys-net` or `sys-usb`, or any PV qube) invokes `__HYPERVISOR_grant_table_op(GNTTABOP_cache_flush, uop, count)`.
  2. `do_grant_table_op()` (`xen/common/grant_table.c:3698`, `case GNTTABOP_cache_flush:` at `3839-3854`) checks `guest_handle_okay` and calls `gnttab_cache_flush()` (`3846`).
  3. `gnttab_cache_flush()` (`xen/common/grant_table.c:3665-3696`) copies `gnttab_cache_flush_t op` from guest memory (`3676`) and calls `_cache_flush(&op, cur_ref)` (`3680`).
  4. `_cache_flush()` (`xen/common/grant_table.c:3586-3662`) maps `mfn` (`3639`), adds guest-controlled `cflush->offset` (`3640`), and invokes `clean_and_invalidate_dcache_va_range(v, cflush->length)` (`3643`) or `clean_dcache_va_range(v, cflush->length)` (`3647`).
  5. `clean_and_invalidate_dcache_va_range()` (`xen/arch/x86/include/asm/flushtlb.h:188-195`) computes `order = get_order_from_bytes(size)` (`0` for `1 <= size <= 4096`) and calls `flush_area_local(p, FLUSH_CACHE | FLUSH_ORDER(order))` (`193`).
  6. `flush_area_local()` (`xen/arch/x86/flushtlb.c:238-252`) sets `sz = 1UL << (order + PAGE_SHIFT)` (`4096`) and calls `cache_flush(va, sz)` (`251`).
  7. `cache_flush()` (`xen/arch/x86/flushtlb.c:273-302`) loops `clflush`/`clflushopt` without an extable fixup (`292-296`) across `[addr_aligned, addr + 4096)`.

- **Attacker control and what goes wrong:**
  The PV64 guest controls `cflush->a.dev_bus_addr` (an owned or granted MFN), `cflush->offset` (`1 <= offset <= 4095`), `cflush->length` (`1 <= length <= PAGE_SIZE - offset`), and `cflush->op` (`GNTTAB_CACHE_CLEAN` or `GNTTAB_CACHE_CLEAN | GNTTAB_CACHE_INVAL`). No `cache_flush_permitted(d)` check is performed.
  ```c
  // xen/common/grant_table.c:3595-3599, 3639-3647
  if ( (cflush->offset >= PAGE_SIZE) ||
       (cflush->length > PAGE_SIZE) ||
       (cflush->offset + cflush->length > PAGE_SIZE) ||
       (cflush->op & ~(GNTTAB_CACHE_INVAL | GNTTAB_CACHE_CLEAN)) )
      return -EINVAL;
  ...
  v = map_domain_page(mfn);
  v += cflush->offset;

  if ( (cflush->op & GNTTAB_CACHE_INVAL) && (cflush->op & GNTTAB_CACHE_CLEAN) )
      ret = clean_and_invalidate_dcache_va_range(v, cflush->length);
  ...
  else if ( cflush->op & GNTTAB_CACHE_CLEAN )
      ret = clean_dcache_va_range(v, cflush->length);
  ```
  ```c
  // xen/arch/x86/include/asm/flushtlb.h:188-195
  static inline int clean_and_invalidate_dcache_va_range(const void *p,
                                                         unsigned long size)
  {
      unsigned int order = get_order_from_bytes(size);
      /* sub-page granularity support needs to be added if necessary */
      flush_area_local(p, FLUSH_CACHE|FLUSH_ORDER(order));
      return 0;
  }
  ```
  ```c
  // xen/arch/x86/flushtlb.c:243-252, 280-297
  if ( order < (BITS_PER_LONG - PAGE_SHIFT) )
      sz = 1UL << (order + PAGE_SHIFT);
  ...
      cache_flush(va, sz);
  ...
  const void *end = addr + size;
  addr -= (unsigned long)addr & (clflush_size - 1);
  for ( ; addr < end; addr += clflush_size )
      alternative_io("ds; clflush %[p]", "data16 clflush %[p]",
                     X86_FEATURE_CLFLUSHOPT, [p] "m" (*(const char *)(addr)));
  ```
  Consequences:
  - `shown`: For any `cflush->offset > 0` (for example `offset = 4095, length = 1`), `cache_flush` computes `end = mfn_to_virt(mfn) + offset + 4096` and executes `clflush`/`clflushopt` past the end of `mfn` into the next virtual page (`mfn_to_virt(mfn) + PAGE_SIZE`, up to `offset` bytes into page `mfn + 1`), without any ownership or reference check on `mfn + 1`.
  - `shown`: On x86, `clflush`/`clflushopt` raises `#PF` on a non-present virtual address, and `flushtlb.c:292-296` has no extable entry. When the guest owns a page `mfn` immediately below an unmapped directmap page (such as the top page of an E820 RAM bank before a RAM hole or `max_page - 1`, since `xen/arch/x86/setup.c:1585-1629` maps only `E820_RAM` regions and `xen/arch/x86/mm.c:333` destroys RAM-hole mappings), or on debug builds / >5 TiB RAM where `map_domain_page` uses a single-page `MAPCACHE` slot (`xen/arch/x86/domain_page.c:71-165`), the overrun causes an unhandled Ring-0 `#PF` and crashes the Xen host.
  - `shown`: Even when `mfn + 1` is mapped in the directmap, an unprivileged PV64 guest flushes cache lines belonging to `mfn + 1` (potentially Xen or another domain) without `cache_flush_permitted(d)`.

- **Preconditions under Qubes defaults:**
  - Attacker runs code in a PV64 domain (in Qubes OS R4.3 defaults, every HVM qube such as `sys-net` or `sys-usb` runs a PV64 Linux device-model stubdomain `*-dm`, or a PV qube). HVM and PVH guests are excluded by `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:44-58`), which returns `-ENOSYS`.
  - XSM is off (`# CONFIG_XSM is not set`); no hardware passthrough or `cache_flush_permitted(d)` is needed.
  - For a host `#PF` crash on a release build (`# CONFIG_DEBUG is not set`), the PV64 guest must hold an MFN whose successor virtual address `mfn_to_virt(mfn) + PAGE_SIZE` is unmapped in Xen's directmap (e.g. top page of an E820 RAM region before an unmapped hole or top of host RAM). Whether a specific stubdomain's allocated pages include such a boundary MFN depends on host E820 layout and allocator state at boot (not established statically for a given host).

- **Decisive lab observation (description only):**
  On Qubes R4.3 Xen `4.19.6-9`, an unprivileged PV64 guest invoking `GNTTABOP_cache_flush` with `GNTTAB_CACHE_CLEAN`, `offset = 0`, `length = 4096` on an owned MFN returns `0` (confirming reachability without `cache_flush_permitted`), whereas invoking it with `offset > 0` (`offset + length <= 4096`) on an owned MFN immediately preceding an unmapped directmap page (or on a debug build using `mapcache`) triggers a Ring-0 `FATAL PAGE FAULT` on `clflush`/`clflushopt` at `mfn_to_virt(mfn) + PAGE_SIZE` in `cache_flush()`. On Xen 4.21+ / `r44`, the same hypercall returns `-ENOSYS` (`-38`).

- **Duplicate search:**
  - Newest upstream (`dev-qubes` `/srv/qubes-lab/repos/xen`): Fixed on x86 by commit `5642a6055c26` (`"x86/gnttab: do not implement GNTTABOP_cache_flush"`, May 2025, Xen 4.21+), which gates `GNTTABOP_cache_flush` under `CONFIG_HAS_GRANT_CACHE_FLUSH` (ARM-only) and removes x86 `clean_and_invalidate_dcache_va_range()`. Not backported to `stable-4.19` / Qubes R4.3 `4.19.6-9`.
  - `xsa-history.tsv`: No XSA covers the x86 unaligned `flush_area_local` overrun (`XSA-519` is Arm RO grant invalidation; `XSA-520` is the `put_page` leak in Lead 2).
  - Tracker (`/srv/qubes-lab/tracker`): **Duplicate of `EXP-U67-01`** (`work/EXP-U67/finding-01/report.md`, `work/EXP-U67/SUMMARY.md`, `work/XV-011/mech/dev_qubes_and_earlier.txt`).

- **Other tree (`r44`):**
  Not affected on x86. `r44` (Xen 4.22.0) includes commit `5642a6055c`: `_cache_flush`, `gnttab_cache_flush`, and `case GNTTABOP_cache_flush:` are wrapped in `#ifdef CONFIG_HAS_GRANT_CACHE_FLUSH` (not set on x86), and `clean_and_invalidate_dcache_va_range()` is removed from `xen/arch/x86/include/asm/flushtlb.h`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/common/grant_table.c:_cache_flush` and `xenidx.py query --tree r43 "flush_area_local or clean_and_invalidate_dcache_va_range called on unaligned sub-page pointer with FLUSH_CACHE"` returned:
    - `xen/arch/x86/include/asm/flushtlb.h:clean_and_invalidate_dcache_va_range` (188-195) / `clean_dcache_va_range` (196-199): the helper directly responsible; `_cache_flush` is its sole caller in `r43`.
    - `xen/arch/x86/pv/emul-priv-op.c:cache_op` (1211-1228): checked; gates on `cache_flush_permitted(current->domain)` and calls `flush_all(FLUSH_CACHE)` (no unaligned VA).
    - `xen/arch/x86/hvm/emulate.c:hvmemul_cache_op` (2434-2504): checked; gates on `cache_flush_permitted(current->domain)` and issues single-line `clflush`/`clflushopt`/`clwb` (no full-page overrun).
    - `xen/arch/x86/mm.c:3809-3832` (`MMUEXT_FLUSH_CACHE`): checked; gates on `cache_flush_permitted(currd)` and calls `flush_mask(mask, FLUSH_CACHE)` with NULL VA.
    - `xen/arch/x86/mm.c:5539-5551` (`modify_xen_mappings`): checked; page-aligned Xen mappings only.

- **Optional features / Qubes defaults:**
  - PV64 Linux stubdomains for HVM qubes (`sys-net`, `sys-usb`, etc.): enabled by default in Qubes R4.3 via `qubes-core-admin/templates/libvirt/xen.xml:196-202` (`linux-stubdom` defaults `True`, `type="stubdom-linux"`); guest cannot disable or change its own domain type.
  - `CONFIG_GRANT_TABLE=y` (`r43/xen/.config`): enabled by default; guest cannot change.
  - `# CONFIG_DEBUG is not set` (`r43/xen/.config`): release build uses directmap for `map_domain_page()` (`domain_page.c:72`), so crash requires an unmapped directmap boundary rather than a mapcache slot boundary.

- **Ratings:**
  - `defect: high` — `_cache_flush` adds an arbitrary sub-page offset before calling a page-granularity flush helper that issues unguarded Ring-0 `clflush` for a full `PAGE_SIZE`, causing an out-of-page access and fatal `#PF` when the adjacent virtual page is unmapped.
  - `trigger under Qubes defaults: high` — Any compromised PV64 stubdomain (present by default for every HVM qube including `sys-net` and `sys-usb` on Qubes R4.3) or PV qube reaches `_cache_flush` with zero extra privileges on shipped `xen-hypervisor-4.19.6-9`; host crash occurs whenever the domain holds a page adjacent to an unmapped directmap boundary.

---

## LEAD X43-0035-02 | xen/common/grant_table.c:3619 | _cache_flush omits put_page() on !owner->grant_table error path, leaking page references on dom_io/dom_xen pages

- **Path from attacker to line:**
  1. Unprivileged x86 PV64 guest (compromised PV64 stubdomain `*-dm` or PV qube under Qubes R4.3 defaults) invokes `__HYPERVISOR_grant_table_op(GNTTABOP_cache_flush, uop, count)`.
  2. `do_grant_table_op()` (`xen/common/grant_table.c:3839-3854`) -> `gnttab_cache_flush()` (`3665-3696`) -> `_cache_flush()` (`3586-3662`).
  3. `_cache_flush()` converts `cflush->a.dev_bus_addr` to `mfn` (`3609`), validates `mfn_valid(mfn)` (`3611`), takes a page reference via `owner = page_get_owner_and_reference(page)` (`3618`), and checks `if ( !owner || !owner->grant_table )` (`3619`).

- **Attacker control and what goes wrong:**
  The PV64 guest supplies any valid host physical address `cflush->a.dev_bus_addr` (for example MFNs `0x0..0xff` in the low 1 MiB, which `arch_init_memory()` unconditionally assigns to `dom_io` via `assign_io_page()` at `xen/arch/x86/mm.c:269-279,300-301` with `count_info |= PGC_allocated | 1`, or any `dom_xen` page such as M2P tables or trace buffers at `xen/arch/x86/x86_64/mm.c:202,224,893,912` and `xen/common/trace.c:241,247`), with valid `offset`/`length` (e.g. `0`/`1`) and `op = GNTTAB_CACHE_CLEAN`.
  ```c
  // xen/common/grant_table.c:3617-3623
  page = mfn_to_page(mfn);
  owner = page_get_owner_and_reference(page);
  if ( !owner || !owner->grant_table )
  {
      rcu_unlock_domain(d);
      return -EPERM;
  }
  ```
  Consequences:
  - `shown`: When `page` is owned by a system domain with `grant_table == NULL` (`dom_io`, `dom_xen`), `page_get_owner_and_reference(page)` returns non-NULL `owner` and increments `page->count_info` by 1 (`xen/arch/x86/mm.c:2557`), after which line `3619` takes the error branch and returns `-EPERM` without calling `put_page(page)`. Every hypercall permanently leaks one reference on `page`.
  - `inferred`: If triggered against a `dom_xen` trace buffer page (`common/trace.c:241,247`) or against a newly-created domain's `shared_info` page in the window between `arch_domain_create()` and `grant_table_init()`, the leaked reference prevents the page from reaching zero refcount when freed/reclaimed. On x86_64, `PGC_count_mask` is 51 bits so overflowing `count_info` on static `dom_io` pages is impractical, making the primary impact a permanent refcount leak / DoS.

- **Preconditions under Qubes defaults:**
  - Attacker runs code in a PV64 domain (PV64 Linux stubdomain `*-dm` for any HVM qube, or PV qube). HVM/PVH guests are excluded by `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:44-58`).
  - XSM is off (`# CONFIG_XSM is not set`); no hardware passthrough or peer domain is needed. Low-1 MiB `dom_io` MFNs (`0x0..0xff`) exist on every x86 Qubes R4.3 host.

- **Decisive lab observation (description only):**
  On Qubes R4.3 Xen `4.19.6-9`, an unprivileged PV64 guest calling `GNTTABOP_cache_flush` on `dev_bus_addr = 0x0` (MFN 0, owned by `dom_io`) receives `-EPERM`, while `mfn_to_page(0)->count_info` in Xen increases permanently by 1 per call and never returns to its baseline value.

- **Duplicate search:**
  - Newest upstream (`dev-qubes` `/srv/qubes-lab/repos/xen`): Fixed by commit `d543746a48e2` (`"xen/gnttab: Properly drop page ref on a GNTTAB_cache_flush error path"`, **XSA-520**; backported to `stable-4.19` as `3fce8895d9`), adding `if ( owner ) put_page(page);` inside the `if ( !owner || !owner->grant_table )` block. Not applied in Qubes R4.3 `4.19.6-9` (`r43`).
  - `xsa-history.tsv`: Listed under `xen/common/grant_table.c` as `XSA-520`.
  - Tracker (`/srv/qubes-lab/tracker`): **Duplicate of `XSA-520` / `EXP-U24` / `EXP-U67-D02`** (`work/EXP-U24-ver/proof/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-xsa-audit/xsa-table-549.md:520`, `work/EXP-U67/SUMMARY.md:19`).

- **Other tree (`r44`):**
  Eliminated on x86 by `5642a6055c` (`CONFIG_HAS_GRANT_CACHE_FLUSH` is not enabled on x86 in `r44`). Note that the `#ifdef CONFIG_HAS_GRANT_CACHE_FLUSH`-guarded `_cache_flush()` body in `r44` (Xen 4.22.0) does not yet contain `d543746a48e2` (ARM-only in `r44`, not built in Qubes x86).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/common/grant_table.c:_cache_flush` and `xenidx.py query --tree r43 "page_get_owner_and_reference error path returning without put_page"` returned:
    - `xen/arch/x86/mm.c:get_page` (2566-2583): checked; calls `if ( owner ) put_page(page);` (`2579-2580`).
    - `xen/arch/x86/mm.c:steal_page` (4386-4404): checked; jumps to `fail_put` calling `put_page(page)`.
    - `xen/common/grant_table.c:map_grant_ref` (1147-1162) and `acquire_grant_for_copy` (2868-2883): checked; both call `put_page` when `owner`/`td` is non-NULL on error/dom_io paths.
    - `xen/common/page_alloc.c:offline_page` (1680-1694): checked; calls `put_page(pg)` on both branches.

- **Optional features / Qubes defaults:**
  - PV64 Linux stubdomains for HVM qubes: enabled by default in `qubes-core-admin/templates/libvirt/xen.xml:196-202`; guest cannot change.
  - `CONFIG_GRANT_TABLE=y` (`r43/xen/.config`): enabled by default; guest cannot change.

- **Ratings:**
  - `defect: high` — Unambiguous missing `put_page(page)` on an error path after `page_get_owner_and_reference()` succeeds (`XSA-520`).
  - `trigger under Qubes defaults: high` — Any PV64 stubdomain (default for all HVM qubes on Qubes R4.3) or PV qube deterministically triggers the refcount leak on low-1 MiB `dom_io` MFNs on shipped `xen-hypervisor-4.19.6-9`.

---

## LEAD X43-0035-03 | xen/common/grant_table.c:3240 | gnttab_set_version checks gt->gt_version == op.version before grant_write_lock, allowing concurrent version-switch state corruption

- **Path from attacker to line:**
  1. Any HVM, PVH, or PV64 guest invokes `__HYPERVISOR_grant_table_op(GNTTABOP_set_version, uop, 1)`.
  2. HVM/PVH guests pass through `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:48`, whitelisted) -> `do_grant_table_op()` (`xen/common/grant_table.c:3810-3812`) -> `gnttab_set_version()` (`3219-3376`). PV64 guests reach `do_grant_table_op()` directly.
  3. `gnttab_set_version()` checks `if ( gt->gt_version == op.version ) goto out;` at line `3240` **before** acquiring `grant_write_lock(gt)` at line `3243`, and never re-checks `gt->gt_version == op.version` after acquiring the lock.

- **Attacker control and what goes wrong:**
  A guest with >= 2 vCPUs running with grant table v2 permitted (`gt->max_version == 2`) concurrently invokes `GNTTABOP_set_version` with identical target `op.version` on two vCPUs.
  ```c
  // xen/common/grant_table.c:3239-3243, 3263-3270, 3332-3339, 3364
  res = 0;
  if ( gt->gt_version == op.version )
      goto out;

  grant_write_lock(gt);
  ...
  switch ( gt->gt_version )
  {
  case 1:
      /* XXX: We could maybe shrink the active grant table here. */
      res = gnttab_populate_status_frames(currd, gt, nr_grant_frames(gt));
      if ( res < 0)
          goto out_unlock;
      break;
  ...
  if ( op.version < 2 && gt->gt_version == 2 &&
       (res = gnttab_unpopulate_status_frames(currd, gt)) != 0 )
      goto out_unlock;

  /* Make sure there's no crud left over from the old version. */
  for ( i = 0; i < nr_grant_frames(gt); i++ )
      clear_page(gt->shared_raw[i]);
  ...
  gt->gt_version = op.version;
  ```
  Consequences:
  - `shown`: When `gt->gt_version == 2` and two vCPUs both call `gnttab_set_version(1)`, both pass line `3240` (`2 != 1`) unlocked. The first vCPU acquires `grant_write_lock(gt)`, unpopulates status frames (`nr_status_frames = 0`), sets `gt->gt_version = 1`, and unlocks. The second vCPU then enters the lock with `gt->gt_version == 1` and `op.version == 1`, enters `case 1:` (`3265`), calls `gnttab_populate_status_frames()` (`3267`, allocating and sharing xenheap status pages with `gt->nr_status_frames > 0`), skips `gnttab_unpopulate_status_frames()` (`3332`, since `gt->gt_version != 2`), and leaves the domain in v1 (`gt->gt_version == 1`) with populated status frames (`nr_status_frames > 0`) that `gnttab_get_status_frames()` (`3421`) still exposes.
  - `shown`: When `gt->gt_version == 1` and two vCPUs both call `gnttab_set_version(2)`, the second vCPU enters the lock with `gt->gt_version == 2` and `op.version == 2`, runs the v2->v1 checks (`3272-3296`, potentially returning `-EAGAIN`/`-ERANGE`), converts reserved entries through 32-bit `grant_entry_v1_t`, and clears all `gt->shared_raw[]` pages (`3338`) even though the table was already in v2.
  - `inferred`: `grant_table_destroy()` (`4088-4090`) frees `nr_status_frames(t)` pages unconditionally, so the orphaned status frames do not leak permanently on domain destruction; impact is intra-domain grant table state corruption / invariant violation rather than cross-domain breakout.

- **Preconditions under Qubes defaults:**
  - **Blocked under Qubes OS defaults:** Qubes patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` sets `#define GNTTAB_MAX_VERSION 1` (`xen/common/grant_table.c:186`), capping `gt->max_version` to `1` in `grant_table_init()` (`1999`, `2029`). Consequently, `gnttab_set_version()` rejects `op.version == 2` with `-ENOSYS` at line `3236`, and `gt->gt_version` stays permanently at `1`, so every call exits at `3233`, `3237`, or `3241` before reaching `3243`.
  - Reachable only if the host administrator explicitly passes `gnttab=max-ver:2` on the Xen hypervisor command line and the domain has >= 2 vCPUs.

- **Decisive lab observation (description only):**
  On Xen `4.19.6-9` booted with `gnttab=max-ver:2`, a guest with 2 vCPUs that switches to grant table v2 and races two concurrent `GNTTABOP_set_version(1)` calls ends up with `GNTTABOP_get_version` returning `1` while `GNTTABOP_get_status_frames` with `nr_frames = 1` still succeeds (`GNTST_okay`) because `gt->nr_status_frames > 0` in v1. On `r44` (Xen 4.22.0, with `c0e548d920`), `GNTTABOP_get_status_frames` fails with `GNTST_general_error` (`nr_status_frames == 0`).

- **Duplicate search:**
  - Newest upstream (`dev-qubes` `/srv/qubes-lab/repos/xen`): Fixed by commit `c0e548d9206b` (`"xen/gnttab: Fix TOCTOU race in gnttab_set_version()"`, May 2026), which moves `grant_write_lock(gt)` above `if ( gt->gt_version == op.version ) goto out_unlock;`. Not backported to `r43` (`4.19.6-9`).
  - `xsa-history.tsv`: No XSA (fixed as a normal bugfix commit `c0e548d920`).
  - Tracker (`/srv/qubes-lab/tracker`): `work/XV-011/mech/aws_upstream_and_dups.txt:20` lists commit `c0e548d920` in upstream log output, and `work/XV-011/VERIFY.md:36,100` confirms v2 is unreachable under Qubes default patch `1015`.

- **Other tree (`r44`):**
  Fixed in `r44` (Xen 4.22.0): `xen/common/grant_table.c:3241-3245` acquires `grant_write_lock(gt)` before checking `if ( gt->gt_version == op.version ) goto out_unlock;`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r43:xen/common/grant_table.c:gnttab_set_version` and `xenidx.py query --tree r43 "check version or state before taking grant_write_lock without rechecking under lock"` returned:
    - `gnttab_get_version` (`3452-3480`): checked; read-only atomic load of `gt->gt_version`, does not mutate state.
    - `gnttab_setup_table` (`2077-2165`): checked; takes `grant_write_lock(gt)` before inspecting `nr_grant_frames(gt)` and `gt->gt_version`.
    - `grant_table_init` (`1986-2074`): checked; single-threaded domain creation path.

- **Optional features / Qubes defaults:**
  - Grant table v2 (`opt_gnttab_max_version` / `gnttab=max-ver:2`): disabled by default in Qubes R4.3 by `qubes-vmm-xen/1015-gnttab-disable-grant-tables-v2-by-default.patch` (`xen/common/grant_table.c:186` sets `GNTTAB_MAX_VERSION 1`). Guest cannot change it; requires Xen boot parameter `gnttab=max-ver:2`.
  - Multi-vCPU guest (`>= 2` vCPUs): Qubes AppVMs default to 2 vCPUs (`qubes-core-admin`), while PV stubdomains typically have 1 vCPU; guest cannot add vCPUs beyond its configured maximum.

- **Ratings:**
  - `defect: medium` — Confirmed TOCTOU race (`c0e548d920`) that breaks the v1 `nr_status_frames == 0` invariant and clears `shared_raw[]` on same-version concurrent calls, though impact is confined to the calling domain's grant table without host crash or cross-domain access.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes R4.3 defaults because Qubes patch `1015` disables grant table v2 (`GNTTAB_MAX_VERSION 1`); requires non-default `gnttab=max-ver:2` on the Xen command line.
