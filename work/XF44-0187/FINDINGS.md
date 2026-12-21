# Findings: X44-0187 (`xen/arch/x86/time.c:1491-2930`, tree `r44`)

## LEAD X44-0187-01 | xen/arch/x86/time.c:1807 | Unsynchronized read of `v->arch.time_guest_area.map` during remote `force_update_vcpu_system_time()` races with `map_guest_area()` unmap and `put_page_and_type()`

### Path from attacker to the line

An unprivileged multi-vCPU guest (PVH AppVM, HVM qube, or PCI driver domain) has two concurrent hypercall paths that enter `update_secondary_system_time()` for a remote vCPU `v != current` while another vCPU unmaps or replaces `v->arch.time_guest_area`:

**Path 1 (2 vCPUs, repeatable arbitrarily):**
- **Reader vCPU (`v0`)** calls `__HYPERVISOR_vcpu_op(VCPUOP_register_vcpu_time_memory_area, vcpuid=1, arg)`:
  1. `xen/include/hypercall-defs.c:260` dispatches `vcpu_op` to `do_vcpu_op()` (64-bit PV/PVH/HVM) or `compat_vcpu_op()` (32-bit HVM/PVH).
  2. `xen/arch/x86/domain.c:1678` (`do_vcpu_op`) or `xen/arch/x86/x86_64/domain.c:38` (`compat_vcpu_op`) resolves `v = domain_vcpu(d, vcpuid)` with no `v == current` check.
  3. `xen/arch/x86/domain.c:1705` (or `xen/arch/x86/x86_64/domain.c:111`) calls `force_update_vcpu_system_time(v)` without pausing `v` and without acquiring `domain_lock(d)`.
  4. `xen/arch/x86/time.c:1845-1848` (`force_update_vcpu_system_time`) calls `__update_vcpu_system_time(v, 1)`.
  5. `xen/arch/x86/time.c:1783` (`__update_vcpu_system_time`) calls `update_secondary_system_time(v, &_u)`.
  6. `xen/arch/x86/time.c:1807` loads `struct vcpu_time_info *map = v->arch.time_guest_area.map;` and `xen/arch/x86/time.c:1812` calls `write_time_guest_area(map, u)` (`time.c:1788-1801`).
- **Concurrent unmapper vCPU (`v1`, where `v1 == current`):**
  1. `v1` calls `__HYPERVISOR_vcpu_op(VCPUOP_register_vcpu_time_phys_area, vcpuid=1, &gaddr)` with `gaddr = ~0ULL` (unmap) or a replacement guest physical address.
  2. `xen/arch/x86/domain.c:1722` (and `xen/arch/x86/x86_64/domain.c:119` -> `do_vcpu_op`) calls `map_guest_area(v, area.addr.p, sizeof(vcpu_time_info_t), &v->arch.time_guest_area, time_area_populate)`.
  3. `xen/common/domain.c:1894` skips `vcpu_pause(v)` because `v == current`, takes `domain_lock(d)` (`line 1907`), swaps `v->arch.time_guest_area.pg` and `.map` (`lines 1915-1916`), unlocks `domain_lock(d)` (`line 1921`), and executes `unmap_domain_page_global()` and `put_page_and_type(pg)` (`lines 1953-1954`).

**Path 2 (3 vCPUs, via `VCPUOP_register_vcpu_info`):**
- **Reader vCPU (`v0`)** calls `VCPUOP_register_vcpu_info(vcpuid=1, ...)`:
  1. `xen/common/domain.c:2309` calls `map_guest_area(v1, gaddr, sizeof(vcpu_info_t), &v1->vcpu_info_area, vcpu_info_populate)`.
  2. `xen/common/domain.c:1902` pauses `v1`, lines 1907-1921 swap `vcpu_info_area` under `domain_lock(d)` and **release `domain_lock(d)`**.
  3. `xen/common/domain.c:1944` calls `force_update_vcpu_system_time(v1)` -> `__update_vcpu_system_time(v1, 1)` -> `update_secondary_system_time(v1, &_u)` (`xen/arch/x86/time.c:1807,1812`) with `domain_lock(d)` unlocked.
- **Concurrent unmapper vCPU (`v2`)** calls `VCPUOP_register_vcpu_time_phys_area(vcpuid=1, ~0ULL)`:
  1. `xen/common/domain.c:1902` calls `vcpu_pause(v1)`, which increments `pause_count` and returns immediately because `v1` is already paused by `v0`.
  2. `v2` acquires `domain_lock(d)`, swaps out `v1->arch.time_guest_area.map`/`.pg`, unlocks `domain_lock(d)`, and executes `unmap_domain_page_global()` and `put_page_and_type(pg)` (`lines 1953-1954`) while `v0` is inside `update_secondary_system_time(v1)` / `write_time_guest_area(map, u)`.

### What the attacker controls and what goes wrong

Quoted code in `xen/arch/x86/time.c:1788-1815` and `1845-1848`:
```c
static void write_time_guest_area(struct vcpu_time_info *map,
                                  const struct vcpu_time_info *src)
{
    /* 1. Update userspace version. */
    write_atomic(&map->version, src->version);
    smp_wmb();

    /* 2. Update all other userspace fields. */
    *map = *src;

    /* 3. Update userspace version again. */
    smp_wmb();
    write_atomic(&map->version, version_update_end(src->version));
}

bool update_secondary_system_time(struct vcpu *v,
                                  struct vcpu_time_info *u)
{
    XEN_GUEST_HANDLE(vcpu_time_info_t) user_u = v->arch.time_info_guest;
    struct vcpu_time_info *map = v->arch.time_guest_area.map;
    struct guest_memory_policy policy = { .nested_guest_mode = false };

    if ( map )
    {
        write_time_guest_area(map, u);
        return true;
    }
...
void force_update_vcpu_system_time(struct vcpu *v)
{
    __update_vcpu_system_time(v, 1);
}
```

And the unguarded caller in `xen/arch/x86/domain.c:1691-1708`:
```c
    case VCPUOP_register_vcpu_time_memory_area:
    {
        struct vcpu_register_time_memory_area area;

        rc = -EFAULT;
        if ( copy_from_guest(&area, arg, 1) )
            break;

        if ( !guest_handle_okay(area.addr.h, 1) )
            break;

        rc = 0;
        v->arch.time_info_guest = area.addr.h;

        force_update_vcpu_system_time(v);

        break;
    }
```

And the release path in `xen/common/domain.c:1950-1955`:
```c
 unmap:
    if ( pg )
    {
        unmap_domain_page_global((void *)((unsigned long)map & PAGE_MASK));
        put_page_and_type(pg);
    }
```

The attacker controls:
- Which target `vcpuid` is passed to `VCPUOP_register_vcpu_time_memory_area` and `VCPUOP_register_vcpu_time_phys_area`.
- The guest physical page and 8-byte-aligned page offset (`gaddr`) mapped into `v->arch.time_guest_area.map`.
- The timing of the concurrent unmap/re-registration (`gaddr = ~0ULL` or a new page) and subsequent page disposal (`XENMEM_decrease_reservation` or page-type change).
- Partial contents of the 32-byte `struct vcpu_time_info` written by `write_time_guest_area(map, u)`: `src->version` (4 bytes at offset 0, derived from guest-writable `vcpu_info->time.version` at `time.c:1775`) and, for HVM domains, `src->tsc_timestamp` (8 bytes at offset 8, offset by `v->arch.hvm.cache_tsc_offset` at `time.c:1754` which the guest writes via `MSR_IA32_TSC` / `MSR_IA32_TSC_ADJUST`).

Consequences:
1. **Write to page after `put_page_and_type(pg)` in release builds (`shown`):** In Qubes release builds (`# CONFIG_DEBUG is not set`, i.e. `NDEBUG`), `map_domain_page_global()` (`xen/arch/x86/domain_page.c:304-306`) returns a directmap VA (`mfn_to_virt(mfn_x(mfn))`) for all RAM inside the directmap, and `unmap_domain_page_global()` (`domain_page.c:316-317`) is a no-op. After `map_guest_area()` drops the `PGT_writable_page` type reference and page reference via `put_page_and_type(pg)` (`xen/common/domain.c:1954`), the racing vCPU still holds the stale directmap pointer `map` and writes 32 bytes through it in `write_time_guest_area(map, u)`.
2. **Cross-domain or Xen heap memory corruption after page release (`inferred`):** Because `put_page_and_type(pg)` has already completed, the guest can immediately free `pg` via `XENMEM_decrease_reservation` (or in a multi-vCPU PV64 guest retype it to a read-only page table `PGT_l1_page_table`..`PGT_l4_page_table`). If `pg` is reallocated to Xen or another domain (or retyped) before `write_time_guest_area(map, u)` executes, the stale 32-byte directmap write corrupts memory no longer owned as a writable guest page.
3. **Hypervisor `#PF` crash (DoS) or vmap-reuse corruption in debug builds or above directmap (`shown` for `#PF`, `inferred` for vmap reuse):** When `map_domain_page_global()` uses `vmap()` (`!NDEBUG` or `mfn > PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))` at `xen/arch/x86/domain_page.c:305-309`), `unmap_domain_page_global()` calls `vunmap(ptr)` (`domain_page.c:321`). `write_time_guest_area(map, u)` then writes to an unmapped Xen virtual address (fatal supervisor `#PF` panic) or to a page newly mapped at the recycled vmap VA.
4. **Wrong address space and unlocked remote nested-HVM state toggle on the legacy `time_info_guest` path (`shown`):** When `map == NULL` and `v != current`, `update_secondary_system_time(v, &_u)` copies into `current`'s guest virtual address space rather than `v`'s (`time.c:1822,1829,1833`), calls `update_guest_memory_policy(v, &policy)` (`time.c:1819,1824,1835`) on a running remote vCPU without pausing it (only has an effect if `nested_hvm` is enabled), and `__update_vcpu_system_time()` (`time.c:1785`) writes `v->arch.pv.pending_system_time` concurrently with `v` executing `_toggle_guest_pt()`.

### Preconditions under Qubes defaults

- **Domain type:** Any PVH AppVM, HVM qube, or PCI driver domain (`sys-net`, `sys-usb`) with at least 2 vCPUs (Path 1) or 3 vCPUs (Path 2). PV64 stub domains default to 1 vCPU (`libxl_dm.c:2085`) and therefore cannot trigger the 2-vCPU race by themselves.
- **Config:** Qubes `r44` `xen/.config` has `CONFIG_HVM=y`, `CONFIG_PV=y`, `CONFIG_COMPAT=y`, `# CONFIG_DEBUG is not set`, `# CONFIG_XSM is not set`. `VCPUOP_register_vcpu_time_phys_area` is unconditionally enabled (`xen/arch/x86/domain.c:1715`: `if ( 0 ... )`).
- **XSM:** No special privilege required; `__HYPERVISOR_vcpu_op` is available to all unprivileged domains for their own vCPUs.
- **What could not be established from source review alone:** The practical race-window hit rate for completing `put_page_and_type(pg)` plus `XENMEM_decrease_reservation` and page reallocation within the few instructions between `time.c:1807` (`map = v->arch.time_guest_area.map`) and `time.c:1800` (`write_atomic(&map->version, ...)`), in a release (`NDEBUG`) build without instrumentation.

### Decisive observation for a lab test

- **Debug build (`CONFIG_DEBUG=y`, where `map_domain_page_global` uses `vmap`/`vunmap`):** On a 2-vCPU guest concurrently invoking `VCPUOP_register_vcpu_time_memory_area(vcpuid=1)` on vCPU 0 and toggling `VCPUOP_register_vcpu_time_phys_area(vcpuid=1)` between a valid GFN and `~0ULL` on vCPU 1, observe a hypervisor `FATAL PAGE FAULT` with `RIP` inside `update_secondary_system_time` / `write_time_guest_area` on the unmapped vmap address (absent after applying XSA-552).
- **Release build (`NDEBUG`, directmap path):** Observe a non-zero write landing in the old page's 32-byte slot *after* `VCPUOP_register_vcpu_time_phys_area(vcpuid=1, ~0ULL)` has returned and the guest has zeroed the slot on vCPU 1 (or observe Xen detecting a write/dirtying to a page whose `PGT_writable_page` refcount reached 0 after unmap), which should drop to zero post-fix.

### Duplicate search

- **`git log -L` on `/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47a2`, 2026-11-22):**
  - `update_secondary_system_time()` was last changed by `c2e285ea0e` ("x86: update GADDR based secondary time area"), which added the unlocked `map = v->arch.time_guest_area.map; if ( map ) write_time_guest_area(map, u);` path.
  - `dev-qubes` HEAD (`119f9b8f47a2`) still has the unpatched code in `xen/arch/x86/time.c:1877-1922`, `xen/arch/x86/domain.c:1696-1713`, and `xen/common/domain.c:1944` (it predates XSA-552).
- **`xsa-history.tsv`:** Lists `-` for `xen/arch/x86/time.c` (XSA-552's patches touch `xen/arch/x86/domain.c`, `xen/arch/x86/x86_64/domain.c`, `xen/common/domain.c`, and headers rather than `time.c`).
- **Tracker grep (`/srv/qubes-lab/tracker`):** **Known duplicate of XSA-552** (and earlier independent audit finding `XK-e2e2`):
  - `/srv/qubes-lab/tracker/work/XK-e2e2/kits/02-vcpu-time-remote-update/0001-x86-don-t-update-secondary-system-time-for-a-remote-.patch` (confirmed `FATAL PAGE FAULT` in `update_secondary_system_time()` on debug Xen, 2/2 runs via `compat_vcpu_op`; no late write observed in release builds during `XK-e2e2`).
  - `/srv/qubes-lab/tracker/work/EXP-U67/covered-clean.md:37,55` (notes 4.22.0 vulnerable to XSA-552; `s4.22`/`staging` fixed by XSA-552).
  - `/srv/qubes-lab/tracker/work/EXP-U67-ver/logs/xsa552/xsa552-4.22-2.patch` (upstream XSA-552 patch for Xen 4.22).
  - **Actionable gap in `r44`:** `qubes-vmm-xen` `main` (`9b0525df4bcc`, 4.22.0-1, `meta/r44/patches.tsv`) does **not** yet include the XSA-552 patches, whereas `release4.3` (`r43`) does.

### Comparison with `r43`

- `r43/xen/arch/x86/time.c:1676-1720` has the **same** `update_secondary_system_time()` and `force_update_vcpu_system_time()` code as `r44`.
- However, `r43` (`qubes-vmm-xen` `release4.3`, 4.19.6-9) **already fixes the race** via `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch` (`meta/r43/patches.tsv`):
  - `r43/xen/arch/x86/domain.c:1640` and `r43/xen/arch/x86/x86_64/domain.c:114` replace direct `v->arch.time_info_guest = ...; force_update_vcpu_system_time(v);` with `update_vcpu_time_handle(v, h)`, which pauses remote `v` before updating the handle and only calls `force_update_vcpu_system_time(v)` when `v == current`.
  - `r43/xen/arch/x86/domain.c:1655-1657` (`VCPUOP_register_vcpu_time_phys_area`) rejects `v != current` with `-EXDEV`.
  - `r43/xen/common/domain.c:1641-1642` (`map_guest_area`) guards `force_update_vcpu_system_time(v)` with `if ( v == current )`.

### Variants checked (`xenidx.py`)

Ran `xenidx.py similar r44:xen/arch/x86/time.c:update_secondary_system_time -k 15` and `xenidx.py query --tree r44 "read guest_area map pointer without domain_lock or vcpu_pause racing with map_guest_area unmap" -k 15`:

- `xen/arch/x86/time.c:force_update_secondary_system_time` (similar #2) / `xen/arch/x86/domain.c:time_area_populate` (similar #5): Safe — invoked only from `map_guest_area()` while `domain_lock(d)` is held on a private newly pinned `map` pointer before publication.
- `xen/arch/x86/time.c:update_vcpu_system_time` (similar #6): Safe — all callers (`context_switch`, `hvm_set_guest_tsc_msr`, `hvm_set_guest_tsc_adjust`, `hvm_set_guest_time`, `cpu_frequency_change`, `local_time_calibration`, `time_resume`) execute strictly for `v == current`, serialized against remote `map_guest_area()` by `vcpu_pause(v)`.
- `xen/common/domain.c:update_runstate_area` (similar #10): Checked all callers (`arch/x86/domain.c:2187,2233` in `context_switch` and `arch/x86/pv/domain.c:507` in `_toggle_guest_pt`); unlike `VCPUOP_register_vcpu_time_memory_area`, `VCPUOP_register_runstate_memory_area` (`xen/common/domain.c:2318-2344`) does not call `update_runstate_area(v)` and instead writes directly to `runstate_guest(v)`. Note that `VCPUOP_register_runstate_phys_area` (`xen/common/domain.c:2346`, `xen/arch/x86/x86_64/domain.c:77`) is also missing XSA-552 part 1's `v != current -> -EXDEV` check in `r44` (outside this chunk).
- `xen/common/domain.c:map_guest_area` (query #2) / `unmap_guest_area` (query #1): `map_guest_area` line 1944 (`force_update_vcpu_system_time(v)` after dropping `domain_lock(d)`) is Path 2 of `X44-0187-01`; `unmap_guest_area` is called only during domain teardown with vCPUs paused.
- `xen/common/event_fifo.c:map_guest_page` / `unmap_guest_page` (query #3, #6): Safe — `unmap_guest_page()` is only invoked during `evtchn_fifo_destroy()` teardown (`cleanup_control_block`, `cleanup_event_array`), not concurrently with live guest hypercalls.
- `xen/arch/x86/hvm/viridian/viridian.c:viridian_map_guest_page` / `viridian_unmap_guest_page` (query #7, #11): `HV_X64_MSR_REFERENCE_TSC` holds `spin_lock(&vd->lock)` across unmap/map (`viridian/time.c:344-350`); `vp_assist`/`simp` are per-vCPU MSRs modified only by `current` (and Viridian is disabled by default for Qubes Linux VMs).

### Optional features, modes, and Qubes defaults

- **`vcpus` (multi-vCPU guest):** Qubes default is `vcpus = 2` (`qubes-core-admin/qubes/vm/qubesvm.py:899-903`, rendered via `templates/libvirt/xen.xml:20`), which satisfies Path 1. Guests cannot raise their own vCPU count. Path 2 requires `vcpus >= 3` (user-configurable per qube). PV64 stub domains default to `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`), so stubdoms cannot trigger it.
- **`VCPUOP_register_vcpu_time_phys_area`:** Enabled unconditionally in Xen 4.22.0 (`xen/arch/x86/domain.c:1715`); any guest can invoke it directly without toolstack opt-in.
- **`CONFIG_DEBUG` (`NDEBUG`):** Disabled in Qubes `r44` `xen/.config` (`# CONFIG_DEBUG is not set`), so `map_domain_page_global()` uses the directmap fast path rather than `vmap()` for RAM below `HYPERVISOR_VIRT_END`. Guests cannot change this.
- **`nested_hvm`:** Disabled by default (`tools/libs/light/libxl_create.c:468`: `libxl_defbool_setdefault(&b_info->nested_hvm, false)`). Guests cannot enable it. Only affects consequence 4 (`update_guest_memory_policy`), not the main UAF race.

### Ratings

- `defect: high` — Unsynchronized dereference of `v->arch.time_guest_area.map` in `update_secondary_system_time()` / `write_time_guest_area()` after concurrent `unmap_domain_page_global()` and `put_page_and_type(pg)` is a confirmed use-after-free / post-release write defect (upstream XSA-552) still unpatched in `r44`.
- `trigger under Qubes defaults: high` — Any default 2-vCPU Qubes PVH AppVM, HVM qube, or PCI driver domain can invoke the racing `VCPUOP_register_vcpu_time_memory_area` and `VCPUOP_register_vcpu_time_phys_area` hypercalls concurrently with zero special privileges or configuration; note that under Qubes's release `NDEBUG` build, directmap mappings avoid an immediate `vunmap` `#PF` and instead produce a narrow-window post-`put_page_and_type` write.
