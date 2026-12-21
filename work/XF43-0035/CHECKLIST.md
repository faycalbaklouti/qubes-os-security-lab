# Bug-Class Checklist — Chunk X43-0035

Scope: `xen/common/grant_table.c:2589-4065` (tree `r43`, Xen 4.19.6 + Qubes `release4.3` rel 9, 20 functions).

## Scope and reachability note check (`scope.tsv`)

`scope.tsv` classifies `xen/common/grant_table.c` as class `G` with note: "grant table hypercalls, mapping and copy paths, used by every qube and by its backends". Checked against `r43`:
- Accurate for the file as a whole: HVM, PVH, PV64 stubdomains, and driver domains reach `do_grant_table_op` (HVM/PVH via `hvm_grant_table_op` in `xen/arch/x86/hvm/hypercall.c:41-64`; PV64 stubdomains directly via `__HYPERVISOR_grant_table_op`).
- Precision refinements within this chunk:
  - `GNTTABOP_cache_flush` (`_cache_flush`, `gnttab_cache_flush`) is excluded from `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:44-58`), so HVM and PVH guests get `-ENOSYS`; only PV64 domains (including PV Linux stubdomains `*-dm` under Qubes R4.3 defaults) reach it.
  - Grant table v2 paths (`acquire_grant_for_copy` transitive/sub-page paths, `gnttab_set_version(2)`, non-zero `nr_status_frames` in `gnttab_get_status_frames`) are disabled under Qubes defaults by patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` (`xen/common/grant_table.c:186`, `GNTTAB_MAX_VERSION 1`), unless `gnttab=max-ver:2` is set on the Xen command line.
  - `grant_table_warn_active_grants` is called only from `domain_soft_reset` (`xen/common/domain.c:1490`) via dom0 `XEN_DOMCTL_soft_reset`.

## Bug-class pass

### a. Sizes, counts, and indices from a guest
- Checked `acquire_grant_for_copy` (`2622`, `2636`, `2831-2840`): `gref >= nr_grant_entries(rgt)` uses unsigned `grant_ref_t`; pin overflow guarded by `GNTPIN_incr2oflow_mask(pin_incr)`. Noted that v2 `sha2->sub_page.page_off` (`uint16_t`) is assigned to 15-bit `act->start:15` (`2839`), silently dropping bit 15 on invalid offsets `>= 0x8000` (v2 disabled by default; `gnttab_copy_buf` still enforces `offset + len <= PAGE_SIZE` before `memcpy`).
- Checked `gnttab_copy_buf` (`3078-3100`): `op->source.offset`, `op->dest.offset`, `op->len`, `src/dest->ptr.offset`, and `src/dest->len` are all `uint16_t` (`public/grant_table.h:451-453`), promoting to 32-bit `int` (max sum 131070, no overflow) before bounds checks against `PAGE_SIZE` and sub-page limits.
- Checked `gnttab_copy` (`3175-3194`), `gnttab_swap_grant_ref` (`3569-3575`), `gnttab_cache_flush` (`3672`), and `do_grant_table_op` (`3709-3713`): `(int)count < 0` caps `count <= INT_MAX`; `gnttab_copy` returns `long` (`count - i > 0`); `gnttab_swap_grant_ref` `int i` cannot exceed `count <= INT_MAX`.
- Checked `gnttab_get_status_frames` (`3389`, `3421-3430`): `count != 1`, `op.nr_frames > nr_status_frames(gt)`, `int i` bounded by `nr_status_frames(gt)`.
- Checked `swap_grant_ref` (`3494`, `3500`): unsigned bounds checks on `ref_a` and `ref_b` against `nr_grant_entries`.
- Checked `_cache_flush` (`3595-3602`, `3639-3648`): `offset`, `length`, and `offset + length` (`uint16_t`) are bounded to `PAGE_SIZE`, but `v += cflush->offset` is passed to `clean_dcache_va_range(v, cflush->length)` -> `flush_area_local(v, FLUSH_CACHE | FLUSH_ORDER(0))`, which flushes a full `PAGE_SIZE` starting at unaligned `v` and overruns into `mfn + 1`.
- Checked `gnttab_release_mappings` (`3897-3924`) and `grant_table_warn_active_grants` (`4033-4034`): loop bounds derived from internal `maptrack_limit` and `nr_grant_entries(gt)`.
- Leads: `X43-0035-01`.

### b. Speculative execution hardening (`array_index_nospec` / `evaluate_nospec` / `block_speculation`)
- Checked `acquire_grant_for_copy`: `shared_entry_header()` calls `block_speculation()` (`330`, `335`) before indexing `shared_v1`/`shared_v2`, and `evaluate_nospec(rgt->gt_version == 1)` guards v1/v2 dispatch (`2645`).
- Checked `gnttab_copy_buf`: `block_speculation()` precedes `memcpy` (`3103`).
- Checked `swap_grant_ref`: `block_speculation()` follows `ref_a`/`ref_b` bounds checks (`3508`); `evaluate_nospec(gt->gt_version == 1)` guards v1/v2 swap (`3530`).
- Checked `gnttab_get_status_frames`: `op.nr_frames > nr_status_frames(gt)` (`3421`) has no `block_speculation()` before sequential loop `i = 0 .. op.nr_frames - 1` (`3430`, matching `gnttab_setup_table:2141`); `i` is not a direct guest-supplied index and `__copy_to_guest_offset` is hardened by `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`.
- Checked `gnttab_release_mappings`: `maptrack_entry` uses `array_index_nospec` (`303`).
- Leads: none.

### c. Guest memory access, double fetch, and handle checks
- Checked `do_grant_table_op` (`3723`, `3739`, `3755`, `3777`, `3793`, `3828`, `3844`): every batched sub-op verifies `guest_handle_okay(..., count)` before calling helpers that use `__copy_from_guest` / `__copy_field_to_guest`.
- Checked single-op handlers (`gnttab_set_version:3228,3372`, `gnttab_get_status_frames:3392,3399,3445`, `gnttab_get_version:3458,3476`): all use checked `copy_from_guest` (and `guest_handle_okay` on `frame_list`) prior to `__copy_to_guest` / `__copy_field_to_guest`.
- Checked shared-memory fetches in `acquire_grant_for_copy`: v1 reads `frame` once into local `gfn` (`2802`); transitive path reads `trans_domid`/`trans_gref` with `barrier()` (`2673-2675`); v2 second read in `act_set_gfn` (`2818`, `2829`) is compiled out under `NDEBUG` (`# CONFIG_DEBUG is not set`).
- Checked `gnttab_set_version` (`3284-3288` vs `3310-3317`): double fetch of `currd`'s own `shared_entry_v2(gt, 0..7)` affects only `currd`'s own shared grant table.
- Leads: none.

### d. Locking, RCU, teardown races, and use-after-free
- Checked `acquire_grant_for_copy` (`2620-2905`): `grant_read_lock` + `active_entry_acquire` ordering; transitive drop/reacquire uses `nr_v2_ops` to prevent version change and re-validates `gt_version`, `old_pin`, and active entry fields (`2736-2744`). Noted v2-only status-clear race on concurrent failing transitive acquire with `old_pin == 0` (no cross-domain memory safety impact; v2 disabled by default).
- Checked `gnttab_copy_lock_domain`, `gnttab_copy_unlock_domains`, `gnttab_copy_lock_domains`, `gnttab_copy_release_buf`, `gnttab_copy_one`, `gnttab_copy` (`2924-3216`): cached buffers are always released before unlocking domains (`3124-3126`, `3211-3213`).
- Checked `gnttab_set_version` (`3239-3243`, `3370`): `gt->gt_version == op.version` is checked at `3240` before `grant_write_lock(gt)` at `3243` and never re-checked under the lock, creating a TOCTOU race between concurrent version switches (also unlocked read at `3370`).
- Checked `swap_grant_ref` (`3491-3560`): exclusive `grant_write_lock(gt)` prevents `act_a`/`act_b` lock-order inversion; `ref_a == ref_b` returns before acquiring locks (`3511`).
- Checked `_cache_flush` (`3608-3659`): `page_get_owner_and_reference(page)` holds a page reference that keeps `owner` alive via `tot_pages` or `xenheap_pages` (`arch/x86/mm.c:512-513`), preventing `grant_table_destroy` during normal domain lifetime.
- Checked `gnttab_release_mappings` (`3880-4020`) and `grant_table_warn_active_grants` (`4022-4065`): `gnttab_release_mappings` runs single-threaded on dying domain after vCPU teardown (`BUG_ON(!d->is_dying)`), and `grant_table_warn_active_grants` holds `grant_read_lock` and releases every `act->lock`.
- Leads: `X43-0035-03`.

### e. Reference counts (pages, domains, RCU, grant map/pin counts)
- Checked `acquire_grant_for_copy` (`2721-2770`, `2855-2860`, `2877-2884`): `put_page`, `release_grant_for_copy`, `rcu_unlock_domain`, `nr_v2_ops`, and `reduce_status_for_pin` balanced on all error and retry paths.
- Checked `gnttab_copy_claim_buf`, `gnttab_copy_release_buf`, `gnttab_copy_one`, `gnttab_copy`: `virt`, `have_grant`, `have_type`, `page`, and domain RCU locks released in reverse acquisition order (`2979-2998`, `3195-3199`, `3211-3213`).
- Checked `_cache_flush` (`3618-3623`): when `page_get_owner_and_reference(page)` returns non-NULL `owner` whose `owner->grant_table` is NULL (`dom_io`, `dom_xen`, or newly-creating domain before `grant_table_init`), `_cache_flush` returns `-EPERM` without calling `put_page(page)`.
- Checked `gnttab_get_status_frames` (`3402-3443`), `gnttab_get_version` (`3461-3474`), `swap_grant_ref` (`3485-3560`), `gnttab_release_mappings` (`3931-3999`): domain RCU locks and page/type/pin decrements match `map_grant_ref`.
- Leads: `X43-0035-02`.

### f. Error paths leaving state half-updated
- Checked `gnttab_copy_claim_buf` (`3042-3054`): `get_page_type` failure leaves `buf->virt == NULL` with `buf->page`/`buf->have_grant` populated; `gnttab_copy_buf_valid` rejects `!b->virt` (`3067`) and `gnttab_copy` immediately calls `gnttab_copy_release_buf` (`3197-3198`, `3211-3212`).
- Checked `gnttab_set_version` (`3240-3365`): under concurrent `set_version(1)` from v2, the second caller enters `case 1:` with `op.version == 1`, populates `gt->status[]` (`gt->nr_status_frames > 0`), skips `gnttab_unpopulate_status_frames` (`3332`), and leaves `gt->gt_version == 1` with live status frames.
- Checked `gnttab_get_status_frames` (`3433-3437`): fault on `frame_list` sets `GNTST_bad_virt_addr` and cleanly releases locks.
- Leads: `X43-0035-03`.

### g. Hypercall continuations and preemption
- Checked `gnttab_copy` (`3177`, `3190-3194`) and `do_grant_table_op` (`3796-3800`, `3862-3871`): `gnttab_copy` returns remaining count `count - i` (> 0 even when `i == 0` on `ERESTART`); `do_grant_table_op` advances `copy` by `count - rc` (`= i`) and adjusts `rc = count - rc` before passing `count - rc` (`= count - i`) to `hypercall_create_continuation`.
- Checked `gnttab_swap_grant_ref` (`3574-3575`) and `do_grant_table_op` (`3831-3835`): returns completed count `i`, advances `swap` by `rc`, passes `count - rc`.
- Checked `gnttab_cache_flush` (`3674-3688`) and `do_grant_table_op` (`3847-3852`, `3862-3871`): handles inner `grant_map_exists` preemption (`ret == 1`, `*cur_ref` incremented by `4096` = `1 << 12`, `rc == 0 && opaque_out != 0`) and outer loop preemption; resets `*cur_ref = 0` on completion (`3689`, `3693`); `*cur_ref` wrap in `grant_map_exists:965` terminates cleanly with `-EINVAL`.
- Checked `gnttab_release_mappings` (`3916-3917`): preempts every `MAPTRACK_PER_PAGE` (256) entries after shrinking `gt->maptrack_limit`.
- Checked non-preemptible loops in `gnttab_set_version:3251` and `grant_table_warn_active_grants:4034`: bounded by `nr_grant_entries(gt)` (Qubes `gnttab_max_frames=2048` -> <= 1M entries; `set_version` loop unreachable under Qubes default v1, `warn_active_grants` dom0-only).
- Leads: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Verified `r43/xen/.config`: `# CONFIG_DEBUG is not set` (`NDEBUG` defined, `ASSERT()` compiled out).
- Checked all `ASSERT` sites (`2862`, `2866`, `3769`, `3807`, `3867`, `3868`): none is the sole guard on untrusted input (`act->mfn` at `2866` only populated from `get_paged_frame`).
- Checked all `BUG_ON` sites in `gnttab_release_mappings` (`3892`, `3955`, `3963`, `3973`, `3981`): guarded by `domain_teardown` lifecycle and `map_grant_ref` pin increments.
- Checked indirect Ring-0 `#PF` panic path: `_cache_flush` -> `clean_dcache_va_range` -> `flush_area_local` -> `cache_flush` (`arch/x86/flushtlb.c:292`) issues `clflush`/`clflushopt` without an extable fixup on unmapped `mfn_to_virt(mfn) + PAGE_SIZE`.
- Leads: `X43-0035-01`.

### i. Uninitialized data copied to a guest
- Checked `gnttab_copy` (`3203`), `gnttab_get_status_frames` (`3445`), `gnttab_get_version` (`3476`), `gnttab_swap_grant_ref` (`3579`): all copy back single named scalar fields via `__copy_field_to_guest`.
- Checked `gnttab_set_version` (`3372`): `__copy_to_guest(uop, &op, 1)` copies `struct gnttab_set_version { uint32_t version; }` (4 bytes, no padding).
- Checked `gnttab_cache_flush`: writes nothing back to guest memory.
- Leads: none.

### j. 32-bit compat translation and PV / HVM / PVH differences
- Checked `xen/common/compat/grant_table.c:1-355` (`CONFIG_COMPAT=y`, `# CONFIG_PV32 is not set` -> reachable by 32-bit HVM guests via `hvm_grant_table_op:63`): translates `setup_table`, `transfer`, `copy`, `get_status_frames`, and forwards identical-layout ops (`set_version`, `get_version`, `swap_grant_ref`, `cache_flush`, etc.) to `do_grant_table_op`. `GNTTABOP_copy` compat continuation (`compat/grant_table.c:273-278`) correctly adjusts `i -= rc; n -= rc` for `gnttab_copy`'s remaining-count return value.
- Checked `hvm_grant_table_op` (`xen/arch/x86/hvm/hypercall.c:41-64`): restricts HVM and PVH guests to 8 grant ops and rejects `GNTTABOP_cache_flush` (as well as `transfer`, `unmap_and_replace`, `get_status_frames`) with `-ENOSYS`. PV64 guests (including PV Linux stubdomains in Qubes R4.3) reach `do_grant_table_op` directly without that whitelist, exposing `_cache_flush`.
- Leads: `X43-0035-01`, `X43-0035-02`.

### k. XSM checks (dummy policy under `# CONFIG_XSM is not set`)
- Checked `gnttab_copy_lock_domains` (`2964`): `xsm_grant_copy(XSM_HOOK, src->domain, dest->domain)`.
- Checked `gnttab_get_status_frames` (`3408`): `xsm_grant_setup(XSM_TARGET, current->domain, d)`.
- Checked `gnttab_get_version` (`3465`): `xsm_grant_query_size(XSM_TARGET, current->domain, d)`.
- Checked `_cache_flush` (`3586-3662`): no `xsm_*` check and no `cache_flush_permitted(d)` check (unlike `MMUEXT_FLUSH_CACHE`, `pv/emul-priv-op.c:cache_op`, and `hvm/emulate.c:hvmemul_cache_op`), so an unprivileged PV64 stubdomain with zero hardware permissions reaches `_cache_flush`.
- Leads: `X43-0035-01`, `X43-0035-02`.

### l. Chunk XSA history (`xsa-history.tsv`)
- Reviewed `xsa-history.tsv` entries for `xen/common/grant_table.c` (`XSA-18` through `XSA-540`) and Qubes `r43` patches `501`, `502`, `1015`:
  - `XSA-523` (Qubes patches `0501-xsa523-1.patch`, `0502-xsa523-2.patch`): applied in `gnttab_copy_buf_valid` (`3067-3071`), `gnttab_copy_claim_buf` (`3023-3025`), `gnttab_copy_lock_domain` (`2924-2934`), `gnttab_copy_lock_domains` (`2957-2962`); fix verified complete.
  - `XSA-520` (`d543746a48` / `stable-4.19` `3fce8895d9`): `_cache_flush` missing `put_page(page)` at `3619` is NOT applied in `r43` (`4.19.6-9`).
  - `XSA-519` (`c89185286c`): `_cache_flush` RO grant invalidation is absent in `r43`, but does not affect x86 because x86 `invalidate_dcache_va_range()` unconditionally returns `-EOPNOTSUPP` (`xen/arch/x86/include/asm/flushtlb.h:185-187`).
  - `XSA-380`/`382`/`384`/`385` (`gnttab_set_version` / status frames): fixes in `r43` cover `nr_v2_ops`, active pins, and `gnttab_unpopulate_status_frames` errors, but the unlocked pre-check at `3240` (fixed later in `c0e548d920`) remains in `r43`.
- Leads: `X43-0035-02`, `X43-0035-03`.
