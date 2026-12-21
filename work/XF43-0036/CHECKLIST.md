# Bug-Class Checklist: X43-0036 (`xen/common/grant_table.c:4066-4452`)

Tree: `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9, including `1015-gnttab-disable-grant-tables-v2-by-default.patch`).
`scope.tsv` check: class `G` and reachability note ("grant table hypercalls, mapping and copy paths, used by every qube and by its backends") match the file overall. Within this tail chunk (`4066-4452`), guest-reachable entries arrive via `do_memory_op` (`XENMEM_add_to_physmap`, `XENMEM_add_to_physmap_batch`, `XENMEM_acquire_resource`) rather than `do_grant_table_op`; `grant_table_destroy` runs on guest-populated grant-table state at domain teardown; `grant_table_init_vcpu`, `gnttab_usage_print`, `gnttab_usage_print_all`, and `gnttab_usage_init` are dom0/boot-only; `mem_sharing_gref_to_gfn` is compiled out (`# CONFIG_MEM_SHARING is not set`).

## a. Sizes, counts and indices from a guest
- Checked `grant_table_destroy` (`4077-4090`): `int i` iterates up to `nr_grant_frames(t)`, `nr_active_grant_frames(t)`, `nr_status_frames(t)`, all capped by dom0-configured `max_grant_frames` (`parse_gnttab_limit` caps at `INT_MAX`; `grant_table_init` takes `int`).
- Checked `gnttab_get_status_frame_mfn` (`4161-4182`): `nr_status = idx + 1` checks `nr_status == 0` for 32-bit wrap; `nr_grant = status_to_grant_frames(nr_status)` uses 64-bit `GRANT_STATUS_PER_PAGE`/`GRANT_PER_PAGE` (`size_t`) and `grant_to_status_frames(nr_grant) != nr_status` catches every 32-bit truncation (`nr_status >= 0x20000000`). Minor non-security quirk noted: when `max_grant_frames` is not a multiple of 8 (not true for default 64) and v2 is active, `status_to_grant_frames(nr_status)` rounds up past `max_grant_frames`, rejecting the last partial status frame with `-EINVAL`.
- Checked `gnttab_get_shared_frame_mfn` (`4198-4213`): `nr_grant = idx + 1` checks `nr_grant == 0`, caps at `gt->max_grant_frames`, and re-checks `idx >= nr_grant_frames(gt)`.
- Checked `gnttab_resource_max_frames` (`4221-4242`): returns `gt->max_grant_frames` or `grant_to_status_frames(gt->max_grant_frames)` (compile-time 0 when `GNTTAB_MAX_VERSION < 2`); unknown `id` returns 0.
- Checked `gnttab_acquire_resource` (`4254-4299`): `!nr_frames` checked at `4254`; caller `acquire_resource` (`xen/common/memory.c:1275-1276,1324`) guarantees `frame <= UINT32_MAX`, `frame + nr_frames <= UINT32_MAX`, and `1 <= nr_frames <= 32`, preventing overflow in `final_frame = frame + nr_frames - 1` (`4257`) and `frame + i` (`4296`).
- Checked `gnttab_map_frame_begin` (`4307-4331`): `idx` arrives as 64-bit `unsigned long` from `xenmem_add_to_physmap` / `xenmem_add_to_physmap_batch` and is silently truncated to 32-bit `unsigned int` when passed to `gnttab_get_shared_frame_mfn` (`4330`) and `gnttab_get_status_frame_mfn` (`4327`, after `idx &= ~XENMAPIDX_grant_table_status` at `4324` clears upper bits via 32-bit `~0x80000000U`).
- Leads produced: `X43-0036-03`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked `gnttab_get_status_frame_mfn` (`4159,4186`): uses `block_speculation()` and `array_index_nospec(idx, nr_status_frames(gt))` on `gt->status[]`.
- Checked `gnttab_get_shared_frame_mfn` (`4217`): uses `array_index_nospec(idx, nr_grant_frames(gt))` on `gt->shared_raw[]`.
- Checked `gnttab_map_frame_begin` (`4322`): uses `evaluate_nospec(gt->gt_version == 2)`.
- Checked `gnttab_acquire_resource` (`4261-4297`): `acquire_resource` does not compare `xmar.frame` against `max_frames`; when `final_frame >= gt->max_grant_frames`, `gnttab_get_shared_frame_mfn` returns `-EINVAL` without `block_speculation()`. In `gnttab_acquire_resource`, `if ( rc ) goto out;` (`4292`) is followed directly by `mfn_list[i] = virt_to_mfn(vaddrs[frame + i]);` (`4296`) with no `block_speculation()` and no `array_index_nospec()` on the same `gt->shared_raw` / `gt->status` arrays guarded at `4186` and `4217`.
- Checked `mem_sharing_gref_to_gfn` (`4104-4147`, compiled out): uses `evaluate_nospec(gt->gt_version == 1)`; macros `shared_entry_v1`/`shared_entry_v2`/`status_entry` (`315-322`) do not apply `array_index_nospec`, but the function is not built (`CONFIG_MEM_SHARING` off).
- Leads produced: `X43-0036-02`.

## c. Guest memory double fetch and guest handle copies
- Checked all 12 functions in `4066-4452`: none directly call `copy_from_guest`, `copy_to_guest`, or `__copy_*`.
- Checked callers in `xen/common/memory.c`: `acquire_resource` (`1260,1299,1343,1351`) copies `xmar` into a stack local, copies `gfn_list` into a 32-entry stack buffer, and writes `mfn_list` with `copy_to_guest` (or `__copy_field_to_guest` after `copy_from_guest` on `arg`); `xenmem_add_to_physmap_batch` (`975-1012`) checks `guest_handle_subrange_okay` on `idxs`, `gpfns`, and `errs` before `__copy_*_offset`.
- Checked `mem_sharing_gref_to_gfn` (`4118-4132`, not built) and `gnttab_usage_print` (`4392-4410`, unreachable): read shared grant entries into local variables (`flags`, `frame`, `status`).
- Leads produced: none.

## d. Locking, lock order, RCU, teardown races, and use after free
- Checked `gnttab_acquire_resource` (`4260-4303`) with caller `acquire_resource` (`xen/common/memory.c:1279-1391`) and `gnttab_unpopulate_status_frames` (`1844-1913`): `gnttab_acquire_resource` fills `mfn_list[]` from `gt->status[]` and calls `grant_write_unlock(gt)` (`4302`) without holding a page reference. A concurrent `GNTTABOP_set_version(1)` by domain `d` can free `gt->status[i]` via `gnttab_unpopulate_status_frames` (`1907`) before `acquire_resource` calls x86 `set_foreign_p2m_entry` (`xen/arch/x86/mm/p2m.c:1150`), which ignores `fd` and calls `page_get_owner_and_reference(mfn_to_page(nfn))` (`xen/arch/x86/include/asm/p2m.h:1054`).
- Checked `gnttab_acquire_resource` on `XENMEM_resource_grant_table_id_shared` during `d->is_dying`: `acquire_resource` holds `rcu_lock_remote_domain_by_id`, so `complete_domain_destroy` -> `grant_table_destroy` cannot free `gt->shared_raw[]` while locked; `share_xen_page_with_guest` (`xen/arch/x86/mm.c:509`) checks `!d->is_dying` under `d->page_alloc_lock`.
- Checked `gnttab_map_frame_begin` (`4320-4349`) and `gnttab_map_frame_end` (`4352-4357`) with `xenmem_add_to_physmap_one` (`xen/arch/x86/mm/p2m.c:2008-2131`): lock order is `grant_write_lock(d)` then `p2m_lock(d)`, matching `gnttab_unpopulate_status_frames` and `map_grant_ref` with no inverse acquisition found; `gnttab_map_frame_end` executes on every post-success exit path of `xenmem_add_to_physmap_one`.
- Checked `grant_table_destroy` (`4068-4094`): called only on `grant_table_init`/`domain_create` error paths (before domain list publication) or from RCU callback `complete_domain_destroy` (`xen/common/domain.c:1200`).
- Checked `gnttab_usage_print_all` (`4426-4431`) and `gnttab_usage_print` (`4369-4414`): `rcu_read_lock(&domlist_read_lock)` -> `grant_read_lock(gt)` -> `active_entry_acquire(gt, ref)`.
- Leads produced: `X43-0036-01`.

## e. Reference counts
- Checked `gnttab_acquire_resource` (`4244-4305`): acquires no `get_page()` reference on status frames before dropping `grant_write_lock(gt)` (`4302`), unlike `gnttab_map_frame_begin` (`4340`).
- Checked `gnttab_map_frame_begin` (`4340-4344`) and `gnttab_map_frame_end` (`4354`): `get_page(pg, d)` is paired with `put_page(pg)` on `gnttab_set_frame_gfn` error (`4343`) and with `put_page(mfn_to_page(mfn))` in `gnttab_map_frame_end` (`4354`) on all return paths of `xenmem_add_to_physmap_one`.
- Checked `grant_table_destroy` (`4077-4093`): frees xenheap pages after `gnttab_release_mappings` clears `maptrack_limit` and domain refcount reaches zero.
- Leads produced: `X43-0036-01`.

## f. Error paths leaving state half-updated
- Checked `gnttab_get_status_frame_mfn` (`4168-4181`) and `gnttab_get_shared_frame_mfn` (`4204-4212`): rely on `gnttab_grow_table`, which rolls back newly allocated shared/active/status pages on `-ENOMEM` without updating `nr_grant_frames` or `nr_status_frames`.
- Checked `gnttab_acquire_resource` (`4285-4304`): unlocks `grant_write_lock(gt)` on every error path via `goto out`.
- Checked `gnttab_map_frame_begin` (`4314-4349`): unlocks `grant_write_lock` on all `rc != 0` paths (`4346-4347`) and releases `pg` if `gnttab_set_frame_gfn` fails (`4343`).
- Checked `grant_table_destroy` (`4074-4094`): tolerates partial `grant_table_init` allocations because `nr_grant_frames`/`nr_status_frames`/`maptrack_limit` remain 0 until `gnttab_grow_table` succeeds and `xfree(NULL)`/`vfree(NULL)` are no-ops.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked loops in all 12 functions: `gnttab_acquire_resource` (`4295`) iterates at most `nr_frames <= 32` (capped by `ARRAY_SIZE(mfn_list)` in `acquire_resource`, `xen/common/memory.c:1323-1324`, which checks `hypercall_preempt_check()` per batch at `1377`); `gnttab_get_*_frame_mfn` grows at most `gt->max_grant_frames` (default 64); `grant_table_destroy` frees at most `gt->max_grant_frames` in RCU teardown; `gnttab_usage_print` is dom0/serial debug-key only.
- Checked `acquire_resource` continuation handling (`xen/common/memory.c:1309-1384`): validates `start_extent < xmar.nr_frames` and `xmar.nr_frames <= UINT_MAX >> MEMOP_EXTENT_SHIFT`, adjusting `frame`, `nr_frames`, and `frame_list` consistently.
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked all `ASSERT` sites in the chunk:
  - `4081`: `ASSERT(!t->maptrack_limit)` in `grant_table_destroy` — upheld by `gnttab_release_mappings` (`4014`) and zero init on failure.
  - `4156`: `ASSERT(gt->gt_version == 2)` in `gnttab_get_status_frame_mfn` — upheld by both callers under `grant_write_lock` (`4269`, `4322`).
  - `4196`: `ASSERT(gt->gt_version != 0)` in `gnttab_get_shared_frame_mfn` — `gt_version` is initialized to 1 (`2026`) and only transitions between 1 and 2 (`3232,3364`).
  - `4287`: `ASSERT_UNREACHABLE()` in `gnttab_acquire_resource` — paired with `rc = -ENODATA` fallback (`4288`), unreachable because every `rc == 0` branch sets non-NULL `vaddrs`.
  - `4316`: `ASSERT_UNREACHABLE()` in `gnttab_map_frame_begin` — paired with `return -EINVAL` (`4317`), and both callers (`xen/common/memory.c:865,1005`) already reject `INVALID_GFN`.
- No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` in lines `4066-4452`.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- Checked `gnttab_acquire_resource` (`4295-4299`): writes every element `mfn_list[0 .. nr_frames - 1]` before returning `done = nr_frames`, and `acquire_resource` copies exactly `done` elements (`xen/common/memory.c:1343`). No other function in the chunk copies structures to guest memory.
- Leads produced: none.

## j. 32-bit compat translation, PV vs HVM vs PVH differences, other vCPUs
- Checked `CONFIG_COMPAT=y` and `# CONFIG_PV32 is not set` in `xen/.config`.
- Checked `xen/common/compat/memory.c` for `XENMEM_acquire_resource` (`410-480,617-660`) and `XENMEM_add_to_physmap[_batch]` (`252-335,596-607`): 32-bit compat widens `compat_ulong_t idx` to 64-bit with zero upper bits, so the silent 64-to-32 truncation in `gnttab_map_frame_begin` applies to 64-bit HVM/PVH callers.
- Checked PV vs HVM/PVH handling of `gnttab_acquire_resource` in `acquire_resource` (`xen/common/memory.c:1341-1362`): PV callers receive raw MFNs and later validate ownership via `get_page(page, d)` in `do_mmu_update`, whereas translated (PVH/HVM) callers on x86 call `set_foreign_p2m_entry` -> `p2m_entry_modify` -> `page_get_owner_and_reference`, which does not check `owner == d` when racing with another vCPU calling `GNTTABOP_set_version(1)`.
- Checked concurrent vCPUs: `grant_write_lock` serializes in-function updates, except across the unlock gap between `gnttab_acquire_resource` (`4302`) and `set_foreign_p2m_entry` (`memory.c:1356`).
- Leads produced: `X43-0036-01`, `X43-0036-03`.

## k. XSM checks
- Checked callers' XSM hooks under dummy policy (`CONFIG_XSM` disabled in Qubes `xen/.config`):
  - `gnttab_resource_max_frames` / `gnttab_acquire_resource`: `xsm_domain_resource_map(XSM_DM_PRIV, d)` (`xen/common/memory.c:1283`) restricts access to dom0 and the target domain's stub domain.
  - `gnttab_map_frame_begin` / `gnttab_map_frame_end`: `xsm_add_to_physmap(XSM_TARGET, current->domain, d)` (`xen/common/memory.c:1122`).
  - `grant_table_init_vcpu`: `xsm_domctl(XSM_PRIV)` in `do_domctl`.
  - `gnttab_usage_print` / `gnttab_usage_print_all`: `xsm_sysctl(XSM_PRIV)` in `do_sysctl`.
- Leads produced: none (no missing XSM hook inside the chunk; cross-domain ownership bypass in `X43-0036-01` stems from the missing page reference in `gnttab_acquire_resource` combined with x86 `set_foreign_p2m_entry` ignoring `fd`).

## l. Chunk's own XSA history
- Reviewed `xsa-history.tsv` and git history (`git log -L`) for `xen/common/grant_table.c:4066-4452`:
  - `XSA-255` (`9d2f8f9c65d4`), `XSA-379` (`1b78d4c63687`), `XSA-384` (`eb6bbf7b30da`), and `XSA-486` (`02708d3b51b0`) addressed status-frame unpopulation races in `gnttab_map_frame` -> `gnttab_map_frame_begin`/`gnttab_map_frame_end`, but left `gnttab_acquire_resource` releasing `grant_write_lock` without holding a page reference on v2 status frames (`X43-0036-01`). Note: `xsa-history.tsv` records later `XSA-540` (`d2cb35d1b1cc`) which stops freeing v2 status frames before domain destruction; that commit is not present in `r43`, `r44`, or `/srv/qubes-lab/repos/xen` `dev-qubes` HEAD `119f9b8f47`.
  - `XSA-295` (`a62776332c`, `07e136202e`) added `block_speculation()` and `array_index_nospec()` to `gnttab_get_status_frame_mfn` (`4159,4186`) and `gnttab_get_shared_frame_mfn` (`4217`), and `evaluate_nospec()` to `gnttab_map_frame_begin` (`4322`), but commit `52531c734e` (`xen/gnttab: Rework resource acquisition`) subsequently introduced `vaddrs[frame + i]` in `gnttab_acquire_resource` (`4296`) without `block_speculation()` or `array_index_nospec()` (`X43-0036-02`).
  - `XSA-380` (`b1ee10be5625`), `XSA-501` (`96dfeb41774a`), and `XSA-523` (Qubes patches `501`, `502`) touched grant teardown/version changes outside lines `4066-4452`; checked interactions with `grant_table_destroy` and `gnttab_unpopulate_status_frames`.
- Leads produced: `X43-0036-01`, `X43-0036-02`.
