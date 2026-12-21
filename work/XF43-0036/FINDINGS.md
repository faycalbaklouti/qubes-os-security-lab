# Findings: X43-0036 (`xen/common/grant_table.c:4066-4452`, tree `r43`)

## LEAD X43-0036-01 | xen/common/grant_table.c:4296 | gnttab_acquire_resource returns v2 status frame MFNs without holding a page reference across grant_write_unlock

- **Path from caller to the line:**
  - Entry point: `HYPERVISOR_memory_op(XENMEM_acquire_resource, arg)` -> `do_memory_op()` (`xen/common/memory.c:1866`) -> `acquire_resource()` (`xen/common/memory.c:1248`, calls `rcu_lock_remote_domain_by_id()` at `:1279`, `xsm_domain_resource_map(XSM_DM_PRIV, d)` at `:1283`, `resource_max_frames()` at `:1287`, `_acquire_resource()` at `:1326`) -> `gnttab_acquire_resource()` (`xen/common/grant_table.c:4244`, lines `4268-4304`).
  - Concurrent race path on target domain `d`: `HYPERVISOR_grant_table_op(GNTTABOP_set_version, ...)` -> `gnttab_set_version()` (`xen/common/grant_table.c:3219`, acquires `grant_write_lock(gt)` at `:3243`, calls `gnttab_unpopulate_status_frames(currd, gt)` at `:3333`) -> `gnttab_unpopulate_status_frames()` (`xen/common/grant_table.c:1844`, calls `put_page_alloc_ref(pg)` at `:1880`, `page_set_owner(pg, NULL)` at `:1902`, `free_xenheap_page(gt->status[i])` at `:1907`).
  - Downstream P2M insertion for translated callers: `acquire_resource()` (`xen/common/memory.c:1356`) -> `set_foreign_p2m_entry(currd, d, gfn_list[i], _mfn(mfn_list[i]))` (`xen/arch/x86/mm/p2m.c:1150`) -> `set_typed_p2m_entry()` (`p2m.c:1036`) -> `p2m_entry_modify()` (`xen/arch/x86/include/asm/p2m.h:1047-1059`).

- **What the caller controls and what goes wrong:**
  - A caller with `XSM_DM_PRIV` over target domain `d` supplies `xmar.type = XENMEM_resource_grant_table`, `xmar.id = XENMEM_resource_grant_table_id_status`, `xmar.frame`, and `xmar.nr_frames`, while domain `d` concurrently calls `GNTTABOP_set_version(1)`.
  - Quoted code (`xen/common/grant_table.c:4260-4304`):
    ```c
    grant_write_lock(gt);
    switch ( id )
    {
    ...
    case XENMEM_resource_grant_table_id_status:
        if ( gt->gt_version != 2 )
            break;

        /* Check that void ** is a suitable representation for gt->status. */
        BUILD_BUG_ON(!__builtin_types_compatible_p(
                         typeof(gt->status), grant_status_t **));
        vaddrs = (void **)gt->status;
        rc = gnttab_get_status_frame_mfn(d, final_frame, &tmp);
        break;
    }
    ...
    if ( rc )
        goto out;

    for ( i = 0; i < nr_frames; ++i )
        mfn_list[i] = virt_to_mfn(vaddrs[frame + i]);

    /* Success.  Passed nr_frames back to the caller. */
    rc = nr_frames;

 out:
    grant_write_unlock(gt);

    return rc;
    ```
  - Contrast with `gnttab_map_frame_begin()` (`xen/common/grant_table.c:4336-4347`), which holds `get_page(pg, d)` and keeps `grant_write_lock(gt)` held specifically so `gnttab_unpopulate_status_frames()` cannot free the status page before P2M mapping completes.
  - Because `gnttab_acquire_resource()` takes no `get_page()` reference and releases `grant_write_unlock(gt)` at `:4302` before `acquire_resource()` processes `mfn_list[]`:
    - `shown`: `gnttab_unpopulate_status_frames()` (`grant_table.c:1880-1907`) sees `pg->count_info & ~PGC_xen_heap == 0`, clears the page owner, and frees `gt->status[i]` back to the shared x86 buddy allocator (`free_xenheap_pages` clears `PGC_xen_heap` and calls `free_heap_pages` in `xen/common/page_alloc.c:2312-2315`) while `mfn_list[i]` still holds that MFN in `acquire_resource()`.
    - `shown`: For a translated caller (`paging_mode_translate(currd)` at `xen/common/memory.c:1346-1361`), `set_foreign_p2m_entry(currd, d, gfn_list[i], _mfn(mfn_list[i]))` on x86 (`xen/arch/x86/mm/p2m.c:1150-1157`) ignores `const struct domain *fd` completely, and `p2m_entry_modify()` (`xen/arch/x86/include/asm/p2m.h:1054`) calls `page_get_owner_and_reference(mfn_to_page(nfn))`, which accepts any allocated page regardless of owner (`owner != d` or `owner == currd`) and without checking `PGT_writable_page`.
    - `inferred`: If the freed MFN is reallocated to another domain (such as dom0 or another guest) or `dom_xen` before `p2m_entry_modify()` runs, the translated caller receives a read-write `p2m_map_foreign` EPT/NPT mapping to that other domain's page (including PV page-table pages if the new owner is a PV domain). If reallocated to `currd` itself, `p2m_map_foreign` points to `currd`'s own page, which violates the `fdom != d` invariant and hits `ASSERT_UNREACHABLE()` at `xen/arch/x86/mm/p2m.c:357`.
    - `shown`: For an untranslated PV caller (`!paging_mode_translate(currd)` at `memory.c:1341-1345`), `acquire_resource()` only copies the raw `mfn_list[]` back to `currd`; subsequent PV mapping checks `get_page(page, d)` (`owner == d`), so an untranslated PV caller cannot map a page reallocated to a different domain.

- **Preconditions under Qubes defaults and unknowns:**
  - **Blocked under Qubes OS 4.3 (`r43`) defaults by two independent conditions:**
    1. Qubes patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` sets compile-time `#define GNTTAB_MAX_VERSION 1` (`xen/common/grant_table.c:186`). In `gnttab_resource_max_frames()` (`grant_table.c:4233-4238`), `if ( GNTTAB_MAX_VERSION < 2 ) break;` compiles out the status case to return `0`, so `acquire_resource()` exits with `-EINVAL` at `xen/common/memory.c:1290-1291` before calling `gnttab_acquire_resource()`, even if `gnttab=max-ver:2` is passed on the Xen command line.
    2. Reaching `set_foreign_p2m_entry()` requires a translated caller (`paging_mode_translate(currd)` true, i.e., a PVH/HVM stub domain or PVH dom0). Under Qubes defaults, both dom0 and HVM stub domains are untranslated PV64 domains.
  - Unknowns: none for Qubes `r43` defaults; on upstream Xen builds without patch 1015 where grant v2 is enabled and a translated toolstack/stubdom exists, both preconditions hold.

- **Decisive observation for a lab test (description only):**
  - On an upstream-like Xen build with `GNTTAB_MAX_VERSION == 2`, `gnttab=max-ver:2`, and a translated (`PVH`/`HVM`) domain with `XSM_DM_PRIV` over target domain `d`: observe that when `d` switches grant table version `2 -> 1` in the window between `gnttab_acquire_resource()` unlocking `gt->lock` and `set_foreign_p2m_entry()` executing, `gnttab_unpopulate_status_frames()` frees the status MFN (`page_get_owner` becomes `NULL`, then a third domain `V` upon reallocation), and `set_foreign_p2m_entry()` still returns `0` and installs a `p2m_map_foreign` entry for `V`'s page in `currd`'s host P2M.

- **Duplicate search:**
  - Newest tree `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47`): `git log -L :gnttab_acquire_resource:xen/common/grant_table.c` ends at `52daa6a848` (2022-09-09); `git log -L :set_foreign_p2m_entry:xen/arch/x86/mm/p2m.c` ends at `4922caf1de` (2021-01-29). The unpinned status-frame return in `gnttab_acquire_resource` and `fd`-ignoring `set_foreign_p2m_entry` on x86 are still present at `119f9b8f47`.
  - `xsa-history.tsv`: lists `XSA-384` (`eb6bbf7b30da`) and `XSA-486` (`02708d3b51b0`), which fixed the same status-frame unpopulation race only in `gnttab_map_frame_begin()`, and later `XSA-540` (`d2cb35d1b1cc`, not in `r43`, `r44`, or `/srv/qubes-lab/repos/xen` `dev-qubes`), which stops freeing v2 status frames before domain destruction.
  - Tracker `/srv/qubes-lab/tracker`: already recorded for `r44` as `X44-0099-02` in `work/XV-011/VERIFY.md:130-137` and `work/XV-011/drafts/X44-0099-02.md` (note: `XV-011` assumed x86 `set_foreign_p2m_entry()` called `get_page(page, fd)`, which is true on Arm at `xen/arch/arm/p2m.c:244` but false on x86 at `xen/arch/x86/mm/p2m.c:1150` / `xen/arch/x86/include/asm/p2m.h:1054`). Also earlier listed as clean in `work/EXP-U67/covered-clean.md:86,98`.

- **Comparison with `r44`:**
  - `r44` (`xen/common/grant_table.c:4254-4315`, `xen/arch/x86/mm/p2m.c:1175-1182`, `xen/arch/x86/include/asm/p2m.h:1054`) has the exact same `gnttab_acquire_resource()` and x86 `set_foreign_p2m_entry()` / `p2m_entry_modify()` logic (only the `p2m_map_foreign` old-entry teardown case changed in `r44` `p2m.h`, not the new-entry `page_get_owner_and_reference` case).

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r43:xen/common/grant_table.c:gnttab_acquire_resource -k 15` and `xenidx.py query --tree r43 "acquire resource returns mfn list without taking page reference after dropping lock" -k 15`.
  - Checked hits:
    - `xen/common/memory.c:_acquire_resource` (`1227-1246`) and `acquire_ioreq_server` (`1164-1197`) -> `xen/common/ioreq.c:ioreq_server_get_frame` (`791-840`) and `ioreq_server_alloc_mfn` / `ioreq_server_free_mfn` (`261-324`): **same pattern (variant outside this chunk)** — `ioreq_server_get_frame` returns `page_to_mfn(s->ioreq.page)` / `s->bufioreq.page` and releases `d->ioreq_server.lock` without taking an extra page reference, while a concurrent `XEN_DMOP_destroy_ioreq_server` can call `ioreq_server_free_mfn()` (`put_page_alloc_ref` + `put_page_and_type`), freeing the page before `acquire_resource()` calls x86 `set_foreign_p2m_entry()` (and unlike grant v2 status frames, `XENMEM_resource_ioreq_server` is not disabled by patch 1015, though Qubes default stubdoms are still PV64).
    - `xen/common/memory.c:acquire_vmtrace_buf` (`1199-1220`): `v->vmtrace.pg` is freed only at vCPU/domain destruction after RCU, so not affected while RCU-locked.
    - `xen/common/grant_table.c:gnttab_map_frame_begin` (`4307-4350`): already takes `get_page(pg, d)` and holds `grant_write_lock(gt)` until `gnttab_map_frame_end` (fixed by XSA-384/XSA-486).
    - `xen/common/grant_table.c:gnttab_get_status_frames` (`3379-3449`) and `gnttab_setup_table` (`2077-2165`): return GFNs/MFNs to the caller under `grant_read_lock`/`grant_write_lock` without calling `set_foreign_p2m_entry()`.

- **Optional features / modes / parameters and Qubes defaults:**
  - Grant table v2 (`GNTTAB_MAX_VERSION` / `gnttab=max-ver:2`): Qubes default is v1 only, enforced at compile time via `/srv/qubes-lab/repos/qubes-vmm-xen/1015-gnttab-disable-grant-tables-v2-by-default.patch` (`#define GNTTAB_MAX_VERSION 1` at `xen/common/grant_table.c:186`); libxl sets `max_grant_version` from hypervisor `cap_gnttab_v2` (`/srv/qubes-lab/repos/xen/tools/libs/light/libxl_create.c:440-445`). A guest cannot change this.
  - Stub domain type (PV64 vs PVH/HVM): Qubes default is a PV64 Linux stub domain (`qubes-core-admin/templates/libvirt/xen.xml:196-197` sets `type="stubdom-linux"`, and libxl hardcodes `dm_config->c_info.type = LIBXL_DOMAIN_TYPE_PV` at `/srv/qubes-lab/repos/xen/tools/libs/light/libxl_dm.c:2067,2079`). A guest cannot change this.
  - `CONFIG_XSM`: disabled in Qubes `xen/.config` (`# CONFIG_XSM is not set`), so dummy `XSM_DM_PRIV` applies.

- **Ratings:**
  - `defect: high` — `gnttab_acquire_resource()` leaves v2 status frames unpinned across `grant_write_unlock()` (the exact bug class fixed in `gnttab_map_frame_begin()` by XSA-384/XSA-486), and x86 `set_foreign_p2m_entry()` drops `fd` and calls `page_get_owner_and_reference()`, allowing a translated caller to map a reallocated page belonging to another domain read-write.
  - `trigger under Qubes defaults: low` — unreachable under Qubes OS 4.3 defaults because Qubes patch 1015 compiles `GNTTAB_MAX_VERSION` to `1` (making `gnttab_resource_max_frames()` unconditionally return `0` for status frames) and Qubes stub domains and dom0 are untranslated PV64 domains.

---

## LEAD X43-0036-02 | xen/common/grant_table.c:4296 | gnttab_acquire_resource indexes vaddrs[frame + i] without block_speculation or array_index_nospec

- **Path from caller to the line:**
  - Entry point: `HYPERVISOR_memory_op(XENMEM_acquire_resource, arg)` -> `do_memory_op()` (`xen/common/memory.c:1866`) -> `acquire_resource()` (`xen/common/memory.c:1248`, calls `rcu_lock_remote_domain_by_id()` at `:1279`, `xsm_domain_resource_map(XSM_DM_PRIV, d)` at `:1283`, `resource_max_frames()` at `:1287`, `_acquire_resource()` at `:1326`) -> `gnttab_acquire_resource()` (`xen/common/grant_table.c:4244`, lines `4263-4297`).

- **What the caller controls and what goes wrong:**
  - A stub domain targeting its HVM guest (`XSM_DM_PRIV`) supplies `xmar.type = XENMEM_resource_grant_table`, `xmar.id = XENMEM_resource_grant_table_id_shared`, an arbitrary 32-bit `xmar.frame` (`0 .. UINT32_MAX - 1`), and `xmar.nr_frames` (batched to `todo` in `1..32`, with `xmar.frame + xmar.nr_frames <= UINT32_MAX`).
  - `acquire_resource()` (`xen/common/memory.c:1275-1327`) never compares `xmar.frame` against `max_frames`; it only checks `(xmar.frame >> 32) || ((xmar.frame + xmar.nr_frames) >> 32)`.
  - Quoted code (`xen/common/grant_table.c:4198-4218` and `4260-4302`):
    ```c
    /* gnttab_get_shared_frame_mfn() */
    if ( idx >= nr_grant_frames(gt) )
    {
        unsigned int nr_grant;

        nr_grant = idx + 1; /* sufficient frames to make idx valid */

        if ( nr_grant == 0 ) /* overflow? */
            return -EINVAL;

        if ( nr_grant <= gt->max_grant_frames )
            gnttab_grow_table(d, nr_grant);

        /* check whether gnttab_grow_table() succeeded */
        if ( idx >= nr_grant_frames(gt) )
            return -EINVAL;
    }

    /* Make sure idx is bounded wrt nr_status_frames */
    *mfn = _mfn(virt_to_mfn(
                gt->shared_raw[array_index_nospec(idx, nr_grant_frames(gt))]));
    ```
    ```c
    /* gnttab_acquire_resource() */
    grant_write_lock(gt);
    switch ( id )
    {
    case XENMEM_resource_grant_table_id_shared:
        vaddrs = gt->shared_raw;
        rc = gnttab_get_shared_frame_mfn(d, final_frame, &tmp);
        break;
    ...
    }
    ...
    /* Any errors?  Bad id, or from growing the table? */
    if ( rc )
        goto out;

    for ( i = 0; i < nr_frames; ++i )
        mfn_list[i] = virt_to_mfn(vaddrs[frame + i]);
    ```
  - When `final_frame >= gt->max_grant_frames`, `gnttab_get_shared_frame_mfn()` returns `-EINVAL` at `:4212` without executing `block_speculation()` or `array_index_nospec()`. Back in `gnttab_acquire_resource()`, `if ( rc ) goto out;` (`:4292`) has no `block_speculation()`, and `:4296` indexes `vaddrs[frame + i]` without `array_index_nospec()` — even though lines `:4186` and `:4217` immediately above explicitly use `array_index_nospec()` on the exact same `gt->status` and `gt->shared_raw` arrays.
  - Consequences:
    - `shown`: Under branch misprediction of `if ( rc )` at `:4292` (Spectre v1), `vaddrs[frame + i]` performs a speculative out-of-bounds read at `(void **)gt->shared_raw + frame + i` for any attacker-chosen 32-bit offset `frame` (spanning up to 32 GiB beyond `gt->shared_raw`), followed immediately by `virt_to_mfn()` -> `__virt_to_maddr()` (`xen/arch/x86/include/asm/x86_64/page.h:40-48`), which evaluates a secret-dependent branch `if ( va >= DIRECTMAP_VIRT_START )` and accesses `xen_phys_start` vs PDX compression globals (`directmapoff_to_maddr`).
    - `inferred`: Whether a practical cache side channel can extract arbitrary bytes from the speculative load depends on microarchitectural branch-prediction depth across `gnttab_get_shared_frame_mfn()`'s return and the compiler's code generation around `virt_to_mfn()` before `grant_write_unlock()`'s `atomic_and()` (`lock andl`).

- **Preconditions under Qubes defaults and unknowns:**
  - Reachable under Qubes OS 4.3 defaults by any compromised PV64 stub domain (`-dm`, attached to `sys-net`, `sys-usb`, and every HVM qube) targeting its HVM domain via `XENMEM_acquire_resource` (`XSM_DM_PRIV`), using `id = XENMEM_resource_grant_table_id_shared` (grant v1, enabled by default).
  - Unknowns: whether the speculative window on target Intel/AMD CPUs with the compiled `xen-syms` binary is deep enough to produce a measurable cache signal from `virt_to_mfn(vaddrs[frame + i])` prior to `grant_write_unlock()`.

- **Decisive observation for a lab test (description only):**
  - Inspect compiled `gnttab_acquire_resource` disassembly in `xen-syms` for absence of `lfence`/nospec masking between the `gnttab_get_shared_frame_mfn()` error return and the `vaddrs[frame + i]` load + `__virt_to_maddr()` branch, and measure on bare-metal hardware whether branch training with valid `frame < nr_grant_frames` followed by out-of-bounds `frame` causes measurable cache-state changes dependent on the out-of-bounds word read from `gt->shared_raw[frame]`.

- **Duplicate search:**
  - Newest tree `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47`): `git log -L :gnttab_acquire_resource:xen/common/grant_table.c` shows line `4339` (`mfn_list[i] = virt_to_mfn(vaddrs[frame + i]);`) is unchanged and still lacks `block_speculation()` / `array_index_nospec()`.
  - `xsa-history.tsv`: `XSA-295` (`4b0c004beb22` / `a62776332c`) added `array_index_nospec()` to `gnttab_get_status_frame_mfn` (`:4186`) and `gnttab_get_shared_frame_mfn` (`:4217`) before commit `52531c734e` (2020-07-27) added `gnttab_acquire_resource()`'s loop.
  - Tracker `/srv/qubes-lab/tracker`: already recorded for `r44` as `X44-0099-01` in `work/XV-011/VERIFY.md:120-128` and `work/XV-011/drafts/X44-0099-01.md` (status `needs-lab`).

- **Comparison with `r44`:**
  - `r44` (`xen/common/grant_table.c:4254-4315`) has identical code at line `4306` (`mfn_list[i] = virt_to_mfn(vaddrs[frame + i]);`).

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r43:xen/common/grant_table.c:gnttab_acquire_resource -k 15` and `xenidx.py query --tree r43 "guest controlled frame index into pointer array without array_index_nospec or block_speculation" -k 15`.
  - Checked hits:
    - `gnttab_get_status_frame_mfn` (`4186`) and `gnttab_get_shared_frame_mfn` (`4217`): both properly use `array_index_nospec()`.
    - `gnttab_setup_table` (`2141-2143`) and `gnttab_get_status_frames` (`3430-3432`): iterate `for ( i = 0; i < op.nr_frames; i++ )` after `if ( op.nr_frames > nr_grant_frames(gt) )` / `nr_status_frames(gt)` without `array_index_nospec()` on `gnttab_shared_gfn`/`gnttab_status_gfn`, though both loops begin at `i = 0` rather than an arbitrary guest-supplied base offset `frame`.
    - `xen/common/memory.c:acquire_vmtrace_buf` (`1216-1217`): does pure integer arithmetic `mfn_x(mfn) + frame + i` with no pointer-array dereference.
    - `xen/common/memory.c:acquire_ioreq_server` (`1181-1189`) -> `ioreq_server_get_frame`: uses a `switch` on two fixed constants (`0` and `1`), not an array index.

- **Optional features / modes / parameters and Qubes defaults:**
  - HVM stub domain (`linux-stubdom`): enabled by default for HVM qubes (`sys-net`, `sys-usb`, and user HVMs) in `/srv/qubes-lab/repos/qubes-core-admin/templates/libvirt/xen.xml:196-200` (`vm.features.check_with_template('linux-stubdom', True)` -> `type="stubdom-linux"`). A guest cannot change this.
  - Grant table v1 (`XENMEM_resource_grant_table_id_shared`): enabled by default for all domains (`grant_table_init` at `xen/common/grant_table.c:2026`). A guest cannot disable it.
  - `CONFIG_XSM`: off in Qubes `xen/.config`; dummy `XSM_DM_PRIV` grants the stub domain access to its target HVM domain.

- **Ratings:**
  - `defect: medium` — clear missing Spectre v1 speculation guard (`block_speculation()` / `array_index_nospec()`) on a guest-controlled 32-bit array index into `gt->shared_raw` / `gt->status`, inconsistent with lines `4186` and `4217` in the same file, though side-channel exploitability beyond the speculative load and `__virt_to_maddr()` branch requires hardware verification.
  - `trigger under Qubes defaults: high` — directly reachable under Qubes OS 4.3 defaults by any compromised PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, HVM `-dm`) using `XENMEM_acquire_resource` with `id = XENMEM_resource_grant_table_id_shared`.

---

## LEAD X43-0036-03 | xen/common/grant_table.c:4324 | gnttab_map_frame_begin silently truncates 64-bit guest idx to 32-bit unsigned int

- **Path from caller to the line:**
  - Entry point: `HYPERVISOR_memory_op(XENMEM_add_to_physmap | XENMEM_add_to_physmap_batch, arg)` -> `do_memory_op()` (`xen/common/memory.c:1536,1576`) -> `xenmem_add_to_physmap()` (`xen/common/memory.c:872`) or `xenmem_add_to_physmap_batch()` (`xen/common/memory.c:1008`) -> `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:2009`) -> `gnttab_map_frame_begin()` (`xen/common/grant_table.c:4307`, lines `4322-4331`).

- **What the caller controls and what goes wrong:**
  - Any 64-bit translated guest (PVH AppVM or HVM qube) supplies 64-bit `unsigned long idx` (`xatp.idx` or `xatpb.idxs[i]`) with `space = XENMAPSPACE_grant_table`.
  - Quoted code (`xen/common/grant_table.c:4307-4331`):
    ```c
    int gnttab_map_frame_begin(
        struct domain *d, unsigned long idx, gfn_t gfn, mfn_t *mfn)
    {
        ...
        if ( evaluate_nospec(gt->gt_version == 2) && (idx & XENMAPIDX_grant_table_status) )
        {
            idx &= ~XENMAPIDX_grant_table_status;
            status = true;

            rc = gnttab_get_status_frame_mfn(d, idx, mfn);
        }
        else
            rc = gnttab_get_shared_frame_mfn(d, idx, mfn);
    ```
  - Both `gnttab_get_status_frame_mfn()` (`:4151`) and `gnttab_get_shared_frame_mfn()` (`:4191`) take `unsigned int idx` (32-bit), and `XENMAPIDX_grant_table_status` (`xen/include/public/memory.h:237`) is `0x80000000U` (32-bit `unsigned int`), so `~XENMAPIDX_grant_table_status` is `0x7fffffffU` (zero-extended to `0x000000007fffffffUL`), which clears bits 32..63 as well as bit 31. Neither `xenmem_add_to_physmap*`, `xenmem_add_to_physmap_one`, nor `gnttab_map_frame_begin` checks `idx >> 32` (or `idx != (unsigned int)idx`).
  - Consequences:
    - `shown`: Passing a 64-bit out-of-range index with nonzero upper 32 bits (such as `idx = 0x100000000UL`) silently truncates `idx` to `(unsigned int)idx` (`0`) and maps shared grant frame `0` (returning `0`) instead of rejecting the invalid index with `-EINVAL` (unlike `XENMAPSPACE_shared_info` at `xen/arch/x86/mm/p2m.c:2004` and `acquire_resource()` at `xen/common/memory.c:1275`).
    - `shown`: No out-of-bounds access, memory corruption, crash, or cross-domain impact occurs: `gnttab_get_shared_frame_mfn()` / `gnttab_get_status_frame_mfn()` validate the truncated 32-bit value against `max_grant_frames` / `nr_grant_frames` / `nr_status_frames` with `array_index_nospec()`, `gnttab_set_frame_gfn()` evaluates to `0` without touching `idx` because `gfn != INVALID_GFN` (`:4314`), and `xenmem_add_to_physmap_one()` does not use `idx` after `:2009`.

- **Preconditions under Qubes defaults and unknowns:**
  - Reachable by every 64-bit PVH or HVM qube under Qubes OS 4.3 defaults via `XENMEM_add_to_physmap` or `XENMEM_add_to_physmap_batch` with `domid = DOMID_SELF` and `space = XENMAPSPACE_grant_table`.
  - Unknowns: none.

- **Decisive observation for a lab test (description only):**
  - Call `XENMEM_add_to_physmap` from a 64-bit PVH or HVM guest with `domid = DOMID_SELF`, `space = XENMAPSPACE_grant_table`, `idx = 0x100000000UL`, and a valid `gpfn`: observe return value `0` and shared grant frame `0` mapped at `gpfn`, rather than `-EINVAL`.

- **Duplicate search:**
  - Newest tree `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47`): `git log -L :gnttab_map_frame_begin:xen/common/grant_table.c` shows `gnttab_map_frame_begin()` (`4350-4388`) still takes `unsigned long idx` without checking upper 32 bits.
  - `xsa-history.tsv`: no XSA covers this truncation.
  - Tracker `/srv/qubes-lab/tracker`: noted as an observation inside `XF44-0099`'s clean ledger row (`work/XV-011/mech/XF44-0099.clean.tsv:4`), not filed as a separate lead.

- **Comparison with `r44`:**
  - `r44` (`xen/common/grant_table.c:4317-4355`) has the same `unsigned long idx` parameter and silent truncation to `unsigned int` (with `status` and `gnttab_set_frame_gfn()` removed by commit `eff88c4d35`/`9ddb2a2132`).

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r43:xen/common/grant_table.c:gnttab_map_frame_begin -k 15` and `xenidx.py query --tree r43 "unsigned long guest index silently truncated to unsigned int frame index" -k 15`.
  - Checked hits:
    - `xen/arch/x86/mm/p2m.c:xenmem_add_to_physmap_one`: `XENMAPSPACE_shared_info` (`2004`) checks full 64-bit `idx == 0`; `XENMAPSPACE_gmfn` (`2016`) uses full `unsigned long gmfn`; `XENMAPSPACE_gmfn_foreign` (`2037`) passes full `unsigned long idx` as `fgfn`.
    - `xen/common/memory.c:acquire_resource` (`1275`): explicitly rejects `xmar.frame >> 32`.
    - `xen/arch/arm/mm.c:xenmem_add_to_physmap_one` (`157`): calls the same `gnttab_map_frame_begin(d, idx, gfn, &mfn)`.

- **Optional features / modes / parameters and Qubes defaults:**
  - Translated guest mode (`PVH` / `HVM`): Qubes OS 4.3 default for AppVMs (`PVH`) and HVMs (`HVM`), enforced by `qubes-core-admin` libvirt template (`xen.xml`). Always active for normal qubes.

- **Ratings:**
  - `defect: low` — minor ABI input-validation bug (silent 64-to-32-bit truncation returning a wrong result instead of `-EINVAL`) with no security impact (no out-of-bounds access, crash, leak, or cross-domain access).
  - `trigger under Qubes defaults: high` — trivially reachable by every 64-bit PVH and HVM qube via `XENMEM_add_to_physmap`.
