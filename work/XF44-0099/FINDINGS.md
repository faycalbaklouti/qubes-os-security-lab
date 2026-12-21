# Chunk X44-0099 Findings

Chunk: `X44-0099` (`r44`, `xen/common/grant_table.c:4074-4471`).

## LEAD X44-0099-01 | xen/common/grant_table.c:4306 | Speculative out-of-bounds read of `vaddrs[frame + i]` in `gnttab_acquire_resource()`

- **Path from the attacker to the line:**
  - Compromised PV64 stubdomain (device model for an HVM qube, where `currd->target == d`) issues `__HYPERVISOR_memory_op` (`cmd = XENMEM_acquire_resource`).
  - `do_memory_op()` (`xen/common/memory.c:1886`) -> `acquire_resource()` (`xen/common/memory.c:1402`).
  - `acquire_resource()` verifies `arch_acquire_resource_check(currd)` (`1411`, always true for PV domains), `xmar.pad == 0` (`1417`), `(xmar.frame >> 32) == 0 && ((xmar.frame + xmar.nr_frames) >> 32) == 0` (`1428-1429`), `rcu_lock_remote_domain_by_id(xmar.domid, &d)` (`1432`), `xsm_domain_resource_map(XSM_DM_PRIV, d)` (`1436`, succeeds for a stubdomain targeting its HVM domain `d` via `xen/include/xsm/dummy.h:93`), and `resource_max_frames(d, XENMEM_resource_grant_table, XENMEM_resource_grant_table_id_shared)` (`1441`, returns `gt->max_grant_frames != 0`). Crucially, `acquire_resource()` does **not** check `xmar.frame + xmar.nr_frames <= max_frames` before calling `_acquire_resource()`.
  - `_acquire_resource()` (`xen/common/memory.c:1386`) -> `gnttab_acquire_resource(d, id, frame, nr_frames, mfn_list)` (`xen/common/grant_table.c:4254`).
  - `gnttab_acquire_resource()` sets `vaddrs = gt->shared_raw`, calls `gnttab_get_shared_frame_mfn(d, final_frame, &tmp)` (`4275`), checks `if ( rc ) goto out;` (`4302`), and indexes `vaddrs[frame + i]` (`4306`).

- **What the attacker controls and what goes wrong:**
  - The caller controls `frame` (any `uint32_t` in `[0, 0xfffffffe]` such that `frame + nr_frames <= 0xffffffff`) and `nr_frames` (`1..32` per stride in `acquire_resource()`).
  - Relevant code in `xen/common/grant_table.c:4201-4229` and `4266-4312`:
    ```c
    /* xen/common/grant_table.c:4208-4229 */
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
    return 0;
    ```
    ```c
    /* xen/common/grant_table.c:4266-4312 */
    final_frame = frame + nr_frames - 1;

    /* Grow table if necessary. */
    grant_write_lock(gt);
    switch ( id )
    {
    case XENMEM_resource_grant_table_id_shared:
        vaddrs = gt->shared_raw;
        rc = gnttab_get_shared_frame_mfn(d, final_frame, &tmp);
        break;
    ...
    }

    if ( !rc && !vaddrs )
    {
        ASSERT_UNREACHABLE();
        rc = -ENODATA;
    }

    /* Any errors?  Bad id, or from growing the table? */
    if ( rc )
        goto out;

    for ( i = 0; i < nr_frames; ++i )
        mfn_list[i] = virt_to_mfn(vaddrs[frame + i]);
    ```
  - Consequences:
    - **Missing Spectre v1 bounds hardening on attacker-indexed pointer array (`shown`):** `gnttab_get_shared_frame_mfn()` intentionally clamps `idx` with `array_index_nospec(idx, nr_grant_frames(gt))` at `4227` (added in commit `a62776332c`, "grant_table: harden bound accesses"), but `gnttab_acquire_resource()` discards `&tmp` and re-indexes `vaddrs[frame + i]` directly at `4306` after `if ( rc ) goto out;` (`4302`). When `final_frame >= nr_grant_frames(gt)` and `> gt->max_grant_frames`, `gnttab_get_shared_frame_mfn()` takes the early `return -EINVAL` at `4222` without running any `lfence`/`block_speculation()` (unlike `gnttab_get_status_frame_mfn()`, which executes `block_speculation()` at `4169`). Thus, under speculative execution past `if ( rc ) goto out;`, `vaddrs[frame + i]` performs a speculative out-of-bounds load up to ~32 GiB (`0xfffffffe * sizeof(void *)`) beyond `gt->shared_raw` (allocated via `xvzalloc_array` at `2052`) without `array_index_nospec()` or `evaluate_nospec()`.
    - **Speculative secret-dependent microarchitectural state (`inferred`):** Under speculation, the out-of-bounds 64-bit word loaded from `vaddrs[frame + i]` enters `virt_to_mfn()` (`xen/arch/x86/include/asm/x86_64/page.h:37-49`), which branches on `va >= DIRECTMAP_VIRT_START` and, if PDX compression is active, transforms bits of the loaded word via `directmapoff_to_maddr()`, before storing into `mfn_list[i]` (and on the PV caller path, if speculation reaches `copy_to_guest`, writing to caller memory). Whether a practical Spectre v1 leak gadget exists in the compiled `r44` binary depends on compiler code generation and speculative window length across `grant_write_unlock()`.

- **Preconditions under Qubes defaults (and unknowns):**
  - Attacker must execute code inside an HVM qube's PV64 Linux stubdomain (standard Qubes default for HVM qubes such as `sys-net`, `sys-usb`, and Windows/HVM VMs, where `libxl_dm.c:2198` sets `xc_domain_set_target(ctx->xch, dm_domid, guest_domid)`).
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_SPECULATIVE_HARDEN_BRANCH=y` are both enabled in Qubes `r44` `xen/.config` (so Xen intends to harden guest-controlled array indices against Spectre v1).
  - Works with default grant tables v1 (`XENMEM_resource_grant_table_id_shared`); does not require grant tables v2 or non-default Xen options.
  - Unknown: whether GCC 14.3.1's compiled code for `gnttab_acquire_resource()` emits an unhardened speculative load gadget long enough to leak host memory on current Intel/AMD CPUs with Qubes' default `spec-ctrl=unpriv-mmio` cmdline (`qubes-vmm-xen/config:105`).

- **Decisive observation for a lab test:**
  - Inspect disassembly of `gnttab_acquire_resource` in the Qubes `xen-syms` binary to confirm there is no `lfence` or `cmp`/`sbb`/`and` (`array_index_mask_nospec`) sequence guarding `vaddrs[frame + i]` after the `rc != 0` branch from `gnttab_get_shared_frame_mfn`.
  - Functionally, a stubdomain issuing `XENMEM_acquire_resource` with `type = XENMEM_resource_grant_table`, `id = XENMEM_resource_grant_table_id_shared`, `frame = gt->max_grant_frames + delta`, `nr_frames = 1` will architecturally return `-EINVAL` from `gnttab_get_shared_frame_mfn:4222`, confirming the branch at `4302` is the sole architectural barrier before `vaddrs[frame + i]`. (Checking whether a Spectre v1 side channel is observable would require inspecting compiled instructions around `4302-4306` and measuring microarchitectural timing on bare metal with KSM off.)

- **Duplicate search:**
  - `git log -L :gnttab_acquire_resource:xen/common/grant_table.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes`, `HEAD = 119f9b8f47`): last touched by `52daa6a848` ("xen/gnttab: fix gnttab_acquire_resource()"). The loop `mfn_list[i] = virt_to_mfn(vaddrs[frame + i]);` is identical at `HEAD` (`xen/common/grant_table.c:4338-4339`). Not fixed upstream.
  - `xsa-history.tsv`: `a62776332c` hardened `gnttab_get_shared_frame_mfn` (`4227`) and `gnttab_get_status_frame_mfn` (`4196`), but `52531c734e` later introduced the unhardened loop in `gnttab_acquire_resource()`. No XSA covers this site.
  - `/srv/qubes-lab/tracker`: grepped for `gnttab_acquire_resource`; `work/EXP-U67/covered-clean.md:86` and `work/EXP-U19/covered-clean.md:67` marked `gnttab_acquire_resource` clean on architectural bounds only and did not note the missing `array_index_nospec()` / `block_speculation()` at `4302-4306`. Not a duplicate.

- **Comparison with `r43`:**
  - `r43` (`xen/common/grant_table.c:4244-4305`) has the exact same `gnttab_acquire_resource()` code (diff between `r43` and `r44` is empty for this function).

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/common/grant_table.c:gnttab_acquire_resource -k 15` and `xenidx.py query --tree r44 "caller-controlled frame index used to index pointer array without array_index_nospec after bounds check" -k 15`.
  - Checked hits:
    - `gnttab_setup_table` (`grant_table.c:2143-2145`): iterates `i = 0 .. op.nr_frames - 1` after `if ( unlikely(op.nr_frames > gt->max_grant_frames) )` and calls `gnttab_shared_gfn(d, gt, i)` (`gt->shared_raw[i]`) without `array_index_nospec()` (outside this chunk; `i` starts at 0 and increments sequentially rather than starting at an arbitrary 32-bit `frame`, though still unhardened if `op.nr_frames` exceeds `nr_grant_frames`).
    - `gnttab_get_status_frames` (`grant_table.c:3434-3436`): similarly iterates `i = 0 .. op.nr_frames - 1` calling `gt->status[i]` without `array_index_nospec()` (outside this chunk; v2-only).
    - `acquire_vmtrace_buf` (`xen/common/memory.c:1350-1371`, query rank 3): computes `mfn_x(mfn) + frame + i` arithmetically without indexing an array of pointers, so no speculative OOB memory load.
    - `acquire_ioreq_server` (`xen/common/memory.c:1314-1348`): dispatches via `ioreq_server_get_frame()` switch on constant cases (`0`, `1`), no array indexing by `frame`.

- **Optional features / modes / parameters:**
  - Linux PV64 stubdomain for HVM qubes: enabled by default in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml:196`, `vm.features.check_with_template('linux-stubdom', True)` for `virt_mode == 'hvm'`, used by `sys-net`, `sys-usb`, and HVM qubes). Guest cannot change this.
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`: enabled by default in Qubes `xen/.config`. Guest cannot change this.
  - `gnttab_max_frames=2048`: Qubes default in `qubes-vmm-xen/xen.spec.in:773,783` (limits allocated `gt->shared_raw` array to `2048 * 8 = 16 KiB` via `xvzalloc_array`). Guest cannot change this.

- **Ratings:**
  - `defect: medium` — Clear violation of Xen's own Spectre v1 array-index hardening invariant (`CONFIG_SPECULATIVE_HARDEN_ARRAY`), directly undermining the `array_index_nospec()` fix already placed in `gnttab_get_shared_frame_mfn()` two lines above it. Not architectural OOB (strictly speculative), hence medium rather than high.
  - `trigger under Qubes defaults: medium` — Directly reachable on default Qubes OS from any compromised HVM PV64 stubdomain with grant tables v1 (`XENMEM_resource_grant_table_id_shared`), with full 32-bit control over `frame`; however, turning the speculative load of `vaddrs[frame + i]` into an observable cross-domain secret leak depends on compiled codegen and microarchitectural side-channel conditions that are unverified here.

---

## LEAD X44-0099-02 | xen/common/grant_table.c:4312 | `gnttab_acquire_resource()` drops `grant_write_lock` without pinning v2 status frames (XSA-384/XSA-486 class race; masked upstream by XSA-540, unpatched in Qubes `r44`/`r43`)

- **Path from the attacker to the line:**
  - Requires two preconditions not present together in default Qubes OS: (1) Xen booted with non-default `gnttab=max-ver:2` (overriding Qubes patch 1015) and target domain `d` permitted grant table v2, and (2) a caller `currd` with `XSM_DM_PRIV` on `d` calling `XENMEM_acquire_resource` (`type = XENMEM_resource_grant_table`, `id = XENMEM_resource_grant_table_id_status`).
  - `do_memory_op()` -> `acquire_resource()` (`xen/common/memory.c:1402`) -> `_acquire_resource()` (`1386`) -> `gnttab_acquire_resource()` (`xen/common/grant_table.c:4254`).
  - Note: in `r44`, `gnttab_resource_max_frames()` (`4244`) checks compile-time `if ( GNTTAB_MAX_VERSION < 2 ) break;`, and Qubes patch 1015 changes `#define GNTTAB_MAX_VERSION 1` (`186`), so `resource_max_frames()` (`memory.c:1441`) returns `0` and rejects `XENMEM_resource_grant_table_id_status` with `-EINVAL` **even if `gnttab=max-ver:2` is passed at boot** on Qubes-patched builds! (On unpatched upstream Xen 4.22 where `GNTTAB_MAX_VERSION == 2`, `gnttab_resource_max_frames()` returns `grant_to_status_frames(gt->max_grant_frames)` and reaches `gnttab_acquire_resource()`.)

- **What the attacker controls and what goes wrong:**
  - In `gnttab_acquire_resource()` (`xen/common/grant_table.c:4270-4314`):
    ```c
    grant_write_lock(gt);
    switch ( id )
    {
    ...
    case XENMEM_resource_grant_table_id_status:
        if ( gt->gt_version != 2 )
            break;
        ...
        vaddrs = (void **)gt->status;
        rc = gnttab_get_status_frame_mfn(d, final_frame, &tmp);
        break;
    }
    ...
    for ( i = 0; i < nr_frames; ++i )
        mfn_list[i] = virt_to_mfn(vaddrs[frame + i]);

    rc = nr_frames;

 out:
    grant_write_unlock(gt);

    return rc;
    ```
  - Back in `acquire_resource()` (`xen/common/memory.c:1493-1516`), after `grant_write_unlock(gt)` has released the lock with **no page reference taken** on any MFN in `mfn_list[]`:
    ```c
    if ( !paging_mode_translate(currd) )
    {
        if ( copy_to_guest(xmar.frame_list, mfn_list, done) )
            rc = -EFAULT;
    }
    else
    {
        xen_pfn_t gfn_list[ARRAY_SIZE(mfn_list)];
        unsigned int i;

        if ( copy_from_guest(gfn_list, xmar.frame_list, done) )
            rc = -EFAULT;

        for ( i = 0; !rc && i < done; i++ )
        {
            rc = set_foreign_p2m_entry(currd, d, gfn_list[i],
                                       _mfn(mfn_list[i]));
    ```
  - And in x86 `set_foreign_p2m_entry()` (`xen/arch/x86/mm/p2m.c:1175-1182`) -> `p2m_entry_modify()` (`xen/arch/x86/include/asm/p2m.h:1065-1075`):
    ```c
    int set_foreign_p2m_entry(struct domain *d, const struct domain *fd,
                              unsigned long gfn, mfn_t mfn)
    {
        ASSERT(arch_acquire_resource_check(d));

        return set_typed_p2m_entry(d, gfn, mfn, PAGE_ORDER_4K, p2m_map_foreign,
                                   p2m_get_hostp2m(d)->default_access);
    }
    ```
    ```c
    case p2m_map_foreign:
        ...
        if ( !page_get_owner_and_reference(mfn_to_page(nfn)) )
            return -EBUSY;
    ```
  - Consequences:
    - **Unpinned status-frame MFNs racing `gnttab_unpopulate_status_frames()` (`shown`):** Unlike `gnttab_map_frame_begin()` (fixed in XSA-384 `eb6bbf7b30da` and XSA-486 `02708d3b51b0` to pin with `get_page(pg, d)` and hold `grant_write_lock` across P2M insertion), `gnttab_acquire_resource()` neither pins the status pages nor holds `grant_write_lock` across `set_foreign_p2m_entry()`. While `acquire_resource()` performs `copy_from_guest(gfn_list, ...)` and loops over up to 32 frames, a concurrent vCPU of target domain `d` can switch `GNTTABOP_set_version` (`2 -> 1`), invoking `gnttab_unpopulate_status_frames(d, gt)` (`grant_table.c:1846-1914`) which frees `gt->status[i]` via `free_xenheap_page()` (`1908`).
    - **Cross-domain arbitrary page mapping by translated `XSM_DM_PRIV` caller (`shown` on upstream Xen 4.22 without XSA-540):** If a freed status MFN is immediately reallocated to another domain (e.g., dom0 or an unrelated domU), x86 `set_foreign_p2m_entry()` ignores `fd` and `p2m_entry_modify()` calls `page_get_owner_and_reference(mfn_to_page(nfn))` without checking `page_get_owner(pg) == d`, mapping that third domain's page R/W into `currd`'s P2M. (On a PV64 caller, `acquire_resource` only copies MFNs to guest memory, and subsequent PV PTE installation checks ownership via `get_page_from_l1e(..., d)` so it cannot map a third domain's page.)

- **Preconditions under Qubes defaults (and unknowns):**
  - **Blocked on Qubes OS builds (even with `gnttab=max-ver:2`):** Qubes patch 1015 sets `#define GNTTAB_MAX_VERSION 1` at compile time (`grant_table.c:186`). `gnttab_resource_max_frames()` (`4244`) checks `if ( GNTTAB_MAX_VERSION < 2 ) break;`, returning `0` and causing `acquire_resource()` (`memory.c:1444`) to fail with `-EINVAL` before ever calling `gnttab_acquire_resource()` for `XENMEM_resource_grant_table_id_status`.
  - Additionally, Qubes stubdomains are PV64 (`!paging_mode_translate(currd)`), not HVM/PVH translated stubdomains, so they do not execute `set_foreign_p2m_entry()`.
  - Furthermore, upstream Xen **XSA-540** (`d2cb35d1b1cc`, published 2026-12-15, "xen/gnttab: do not free v2 status frames for the lifetime of the domain") stops freeing v2 status frames until `grant_table_destroy()`, which closes this race on upstream `staging`/`stable-4.19..4.22` (not yet in Qubes `r44`/`r43` trees or `/srv/qubes-lab/repos/xen`, and tracked in Qubes lab advisory `82`).

- **Decisive observation for a lab test:**
  - On Qubes `r44`/`r43`, `XENMEM_acquire_resource` with `id = XENMEM_resource_grant_table_id_status` returns `-EINVAL` unconditionally at `memory.c:1444` because `gnttab_resource_max_frames()` compiles out the status case when `GNTTAB_MAX_VERSION == 1`.
  - On non-Qubes Xen <= 4.22 without XSA-540 (with `GNTTAB_MAX_VERSION == 2` and a translated caller having `XSM_DM_PRIV`), racing `XENMEM_acquire_resource(..., id_status)` against `GNTTABOP_set_version(2 -> 1)` and page reallocation allows `set_foreign_p2m_entry` to map a reallocated MFN belonging to another domain.

- **Duplicate search:**
  - `git log -L :gnttab_acquire_resource:xen/common/grant_table.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes`): unchanged since `52daa6a848`; XSA-540 (`d2cb35d1b1cc`) is on upstream Xen `staging` and `staging-4.19..4.22` (per tracker `proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/02-verify-trees.txt:27,110`) and removes status-frame freeing completely.
  - `xsa-history.tsv`: lists `XSA-384`, `XSA-486`, and `XSA-540` on `xen/common/grant_table.c`.
  - `/srv/qubes-lab/tracker`: XSA-540 absence in Qubes `r43`/`r44` is already documented in `advisories/02-outside-threat-model-worth-fixing/82-LOW-OPTIN-UPSTREAM-xen-xsa-534-and-xsa-540-non-default-hosts.md`.

- **Comparison with `r43`:**
  - Identical in `r43` (`xen/common/grant_table.c:4244-4305`), including Qubes patch 1015 setting `GNTTAB_MAX_VERSION 1`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/common/grant_table.c:gnttab_acquire_resource -k 15` and `xenidx.py query --tree r44 "return page mfn list after dropping lock without taking page reference allowing concurrent page free" -k 15`.
  - Checked sibling `_acquire_resource` backends in `xen/common/memory.c`:
    - `acquire_ioreq_server` (`memory.c:1314-1348`): calls `ioreq_server_get_frame()` which drops `d->ioreq_server.lock` without pinning pages (outside this chunk; tracked separately as `EXP-U19-01` in tracker).
    - `acquire_vmtrace_buf` (`memory.c:1350-1371`): `v->vmtrace.pg` is allocated once in `vcpu_create()` and freed only in `vcpu_destroy()` after RCU teardown, so it cannot be freed while `rcu_lock_remote_domain_by_id` is held.
    - `gnttab_map_frame_begin` (`grant_table.c:4317-4355`): properly holds `grant_write_lock` and `get_page(pg, d)` until `gnttab_map_frame_end` (XSA-384/XSA-486).

- **Optional features / modes / parameters:**
  - `GNTTAB_MAX_VERSION`: compile-time `1` in Qubes `r44`/`r43` via `qubes-vmm-xen/1015-gnttab-disable-grant-tables-v2-by-default.patch` (upstream default is `2`). Guest cannot change it; even dom0 `gnttab=max-ver:2` does not bypass the compile-time `if ( GNTTAB_MAX_VERSION < 2 )` in `gnttab_resource_max_frames()`.
  - Stubdomain paging mode: Qubes default is PV64 Linux stubdomain (`!paging_mode_translate(currd)`), set by libxl/Qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`). Guest cannot change it.

- **Ratings:**
  - `defect: medium` — Genuine missing-pinning / unlocked-MFN race on v2 status frames in `r44`/`r43` source (and upstream prior to XSA-540), paired with x86 `set_foreign_p2m_entry()` ignoring `fd`; however, upstream XSA-540 already eliminates status-frame freeing.
  - `trigger under Qubes defaults: low` — Completely unreachable on Qubes-built Xen (`r44` and `r43`) because Qubes patch 1015 sets compile-time `GNTTAB_MAX_VERSION=1` (blocking `id_status` in `gnttab_resource_max_frames()` even if `gnttab=max-ver:2` is booted), and Qubes stubdomains are PV64 rather than translated.
