# Bug-Class Checklist: X44-0274

Chunk: `xen/arch/x86/cpu/mtrr/generic.c:1-593`, `xen/arch/x86/cpu/mtrr/main.c:1-626` (tree `r44`, 42 functions).

Reachability summary checked against `scope.tsv`:
- `scope.tsv` accurately classifies `generic.c` as `G` solely via `is_var_mtrr_overlapped()` (called from `xen/arch/x86/hvm/mtrr.c:470` via `mtrr_var_range_msr_set()` on HVM/PVH WRMSR to `MSR_IA32_MTRR_PHYSBASE/PHYSMASK`) and `main.c` as `D0`.
- All other 41 functions in this chunk are either `__init` boot routines (12 functions), host CPU bringup/AP-sync/ACPI S3 resume paths (14 functions), or host MTRR management routines reachable only from `do_platform_op()` (`XENPF_add_memtype`, `XENPF_del_memtype`, `XENPF_read_memtype` in `xen/arch/x86/platform_hypercall.c:285-331`), which is gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at line 254 (`is_control_domain(src)` in `xen/include/xsm/dummy.h:97-100`).

## Per-Class Audit

### a. Sizes, counts, and indices from a guest
- Checked `is_var_mtrr_overlapped()` (`generic.c:55-85`): `num_var_ranges = MASK_EXTR(m->mtrr_cap, MTRRcap_VCNT)` (8-bit field, set to `MTRR_VCNT = 8` for non-hardware domains in `hvm/mtrr.c:108-127`, immutable by guests). Both loop indices `i` (`0..num_var_ranges-1`) and `seg` (`i+1..num_var_ranges-1`) stay strictly within `m->var_ranges[num_var_ranges]`. Shift operations `>> PAGE_SHIFT` on `uint64_t` base/mask have no overflow or signedness bug.
- Checked host/dom0 routines for completeness: `mtrr_get()` (`generic.c:312-336`), `mtrr_set()` (`generic.c:525-567`), `mtrr_validate_add_page()` (`generic.c:569-585`), `mtrr_add_page()` (`main.c:300-394`), `mtrr_del_page()` (`main.c:470-516`), and `get_fixed_ranges()`/`set_fixed_ranges()` (`generic.c:39-53,342-354`). Note on dom0-only code (outside threat model): `mtrr_attrib_to_str()` in `main.c:76-79` checks `x <= 6` on signed `int` without `x >= 0`, though its only callers pass `u8 ltype` or `unsigned int type < MTRR_NUM_TYPES`; `mtrr_get()` (`generic.c:333`) truncates `-(uint32_t)_mask` to 32-bit page count (only affecting dom0 `XENPF_read_memtype` / host MTRR >= 16 TiB).
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `is_var_mtrr_overlapped()` (`generic.c:55-85`): array indexing `m->var_ranges[i]` and `m->var_ranges[seg]` uses sequential loop counters bounded by `VCNT` (not guest-controlled indices). The guest-controlled MSR index is validated with `array_index_nospec` on RDMSR in `hvm/hvm.c:3613` and checked before calling `mtrr_var_range_msr_set()` in `hvm/hvm.c:3745` (outside this chunk).
- Checked all other array accesses in `generic.c` and `main.c`: `fixed_range_blocks`, `mtrr_state.var_ranges`, `mtrr_state.fixed_ranges`, `usage_table`, `strings`/`mtrr_strings`. None are indexed by untrusted guest input.
- Leads produced: none.

### c. Guest memory read twice (double fetch) / unchecked guest handles
- Checked both `generic.c` and `main.c`: zero `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_*` calls exist in this chunk.
- `is_var_mtrr_overlapped()` reads only Xen-owned `v->arch.hvm.mtrr.var_ranges[]` on the current vCPU.
- Leads produced: none.

### d. Locking, RCU, teardown races, and use-after-free
- Checked `is_var_mtrr_overlapped()` (`generic.c:55-85`): called from `mtrr_var_range_msr_set()` on `current`'s own `v->arch.hvm.mtrr` during WRMSR interception, or during vCPU init (`hvm_vcpu_cacheattr_init`) / paused domain restore (`hvm_load_mtrr_msr`). Concurrent readers of `v->arch.hvm.mtrr` (such as `epte_get_entry_emt()` reading `d->vcpu[0]->arch.hvm.mtrr` via `mtrr_get_type()` in `hvm/mtrr.c`) live outside this chunk; inside `is_var_mtrr_overlapped()` only `m->var_ranges` (allocated once at vCPU init and freed only at vCPU destroy) is read.
- Checked host MTRR locking: `mtrr_mutex` (`main.c:55`, defined as a spinlock) serializes `mtrr_add_page()` and `mtrr_del_page()`, and `set_atomicity_lock` (`generic.c:433`) serializes `prepare_set()`/`post_set()` with local IRQs disabled. `set_mtrr()` (`main.c:199-262`) uses a three-phase atomic barrier (`data.count` / `data.gate`) so stack-allocated `struct set_mtrr_data data` stays alive until all remote CPUs exit `ipi_handler()`. Dom0-only/host-only paths; not reachable by untrusted domains.
- Leads produced: none.

### e. Reference counts
- Checked both files for page/domain/grant refcounts: none are acquired or released in `generic.c` or `main.c`.
- Checked `usage_table[]` in `main.c:371,380-385,506-511`: tracks host MTRR slot usage for dom0 `XENPF_add_memtype`/`XENPF_del_memtype` only, protected by `mtrr_mutex`. (Out-of-chunk observation: `platform_hypercall.c:295-298` overwrites `ret` with `-EFAULT` before passing it to rollback `mtrr_del_page(ret, 0, 0)` on copy-to-guest failure, which is dom0-only and outside this chunk.)
- Leads produced: none.

### f. Error paths leaving state half-updated
- Checked `is_var_mtrr_overlapped()`: pure read-only function with no state mutations or error paths.
- Checked host boot/dom0 error paths: `get_mtrr_state()` (`generic.c:102`) returns early on `xmalloc_array` failure leaving `mtrr_state` zeroed/disabled; `init_table()` (`main.c:95-98`) returns on OOM without clearing `mtrr_if` (boot-only OOM, unreachable post-boot); `mtrr_add_page()`/`mtrr_del_page()` unlock `mtrr_mutex` on all paths (`main.c:391-393,513-515`).
- Leads produced: none.

### g. Hypercall continuations and preemption
- Checked `is_var_mtrr_overlapped()`: bounded $O(VCNT^2)$ with $VCNT = 8$ for untrusted HVM/PVH domains (at most 28 pair comparisons per WRMSR, no unbounded work).
- Checked `generic.c` and `main.c`: no hypercall continuations; host `set_mtrr()` IPI spin-waits are dom0/boot-only.
- Leads produced: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Searched `generic.c` and `main.c` for `ASSERT`, `BUG`, `domain_crash`, `panic`: none present in either file.
- Checked `wrmsr_safe` in `mtrr_wrmsr()` (`generic.c:260`): uses safe MSR write helper that logs rather than panicking on `#GP` (host/dom0-only path).
- Leads produced: none.

### i. Uninitialised data copied to a guest
- Checked `generic.c` and `main.c`: neither file copies structures to guest memory. `mtrr_get()` (`generic.c:312-336`) initializes `*base`, `*size`, and `*type` on both invalid and valid branches before returning to dom0-only `XENPF_read_memtype`.
- Leads produced: none.

### j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs' state
- Checked compat paths: `xen/arch/x86/x86_64/platform_hypercall.c` aliases `compat_platform_op` to `do_platform_op`, which still enforces `xsm_platform_op(XSM_PRIV, op->cmd)` before calling `mtrr_*`, and `CONFIG_PV32` is disabled in Qubes `xen/.config`.
- Checked PV vs HVM/PVH: PV domains (including PV64 stub domains) cannot invoke `is_var_mtrr_overlapped()` because PV MSR emulation does not virtualize MTRRs; HVM and PVH domains reach only `is_var_mtrr_overlapped()` via `hvm_msr_write_intercept()` -> `mtrr_var_range_msr_set()`.
- Leads produced: none.

### k. XSM checks for stub domains and driver domains
- Checked all hypercall entry points reaching `generic.c`/`main.c`: `XENPF_add_memtype`, `XENPF_del_memtype`, `XENPF_read_memtype` in `xen/arch/x86/platform_hypercall.c:254` require `xsm_platform_op(XSM_PRIV, op->cmd)`. With `CONFIG_XSM` disabled under Qubes defaults, `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:97-100`) allows only `is_control_domain(src)` (dom0). Stub domains (`XSM_DM_PRIV`) and driver domains (`sys-net`/`sys-usb`) are rejected with `-EPERM`.
- Checked host CPU hotplug (`do_boot_cpu` -> `mtrr_save_state`/`mtrr_ap_init`) and ACPI sleep (`enter_state` -> `mtrr_aps_sync_*`/`mtrr_bp_restore`): likewise gated behind `XSM_PRIV` (`XENPF_cpu_online`, `XENPF_enter_acpi_sleep`).
- Leads produced: none.

### l. Chunk's own XSA history
- Checked `xsa-history.tsv`: neither `xen/arch/x86/cpu/mtrr/generic.c` nor `xen/arch/x86/cpu/mtrr/main.c` has any historical XSAs (`-`).
- Cross-checked adjacent `xen/arch/x86/hvm/mtrr.c` XSAs (`XSA-60`, `XSA-154`, `XSA-428`, covering MTRR cache flush/p2m/virtual MTRR validation) against `is_var_mtrr_overlapped()` in `generic.c:55-85`: none of those defect classes recur in `is_var_mtrr_overlapped()`, which performs a pure bounded bitwise overlap check over validated guest `base`/`mask` pairs.
- Leads produced: none.
