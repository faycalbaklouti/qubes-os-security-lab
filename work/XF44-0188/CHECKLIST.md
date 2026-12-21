# Chunk X44-0188 Bug-Class Checklist

Chunk: `X44-0188` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | File: `xen/arch/x86/time.c:2931-3075` (145 lines, 3 functions: `tsc_set_info`, `dump_softtsc`, `setup_dump_softtsc`).

## Reachability Note Check (`scope.tsv`)

`scope.tsv` classifies `xen/arch/x86/time.c` as class `G` ("core services every hypercall and exit path uses..."). That file-level classification holds for other functions in `xen/arch/x86/time.c` outside this chunk (such as `update_vcpu_system_time`, `gtime_to_gtsc`, and PV/HVM TSC helpers). Within chunk `X44-0188` (`2931-3075`), none of the three functions is reachable by an untrusted HVM/PVH qube, PV stub domain, or driver domain under Qubes OS defaults (`CONFIG_XSM` unset, `CONFIG_MEM_SHARING` unset):

- `tsc_set_info` (`2940-3011`): called only from `arch_domain_create` (`xen/arch/x86/domain.c:920`, boot or `XEN_DOMCTL_createdomain` under `XSM_PRIV`, with hardcoded `(DEFAULT, 0, 0, 0)`) and `arch_do_domctl` `XEN_DOMCTL_settscinfo` (`xen/arch/x86/domctl.c:904`, gated by `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:550` -> `is_control_domain()` in `xen/include/xsm/dummy.h:98`). The third reference (`xen/arch/x86/mm/mem_sharing.c:1776`) is not built (`# CONFIG_MEM_SHARING is not set`).
- `dump_softtsc` (`3014-3058`): registered as debug keyhandler `'s'` (`irq_callback=0`, `diagnostic=1`) at `time.c:3062`; invoked only via `handle_keypress` (`xen/common/keyhandler.c:93`) or `run_all_nonirq_keyhandlers` (`keyhandler.c:474`) from `XEN_SYSCTL_debug_keys` (`xen/common/sysctl.c:133`, gated by `xsm_sysctl(XSM_PRIV, op)` at `sysctl.c:45` -> `is_control_domain()`), host serial console `__serial_rx` (`xen/drivers/char/console.c:624`), or `crash-debug-*` boot/runtime parameters (`keyhandler.c:573`).
- `setup_dump_softtsc` (`3060-3064`): `__init` function invoked once during Xen boot via `__initcall(setup_dump_softtsc)` (`time.c:3065`) -> `do_initcalls()` (`xen/common/kernel.c:427`, from `xen/arch/x86/setup.c:2173`), then freed.

## Bug-Class Pass

### a. Sizes, counts, and indices from a guest
- Checked `tsc_set_info` (`time.c:2940-3011`): parameters `tsc_mode`, `elapsed_nsec`, `gtsc_khz`, `incarnation` are dom0-only (`XSM_PRIV`). Verified internal arithmetic regardless: `d->arch.tsc_khz = gtsc_khz ?: cpu_khz` (`time.c:2957`) guarantees non-zero `uint32_t` frequency; `d->arch.tsc_khz * 1000UL` (`time.c:2958`) promotes to 64-bit unsigned long (max `4.29e12`, no overflow); `set_time_scale` (`time.c:257-280`) normalizes `tps64` into `(10^9, 2*10^9]` so `div_frac` (`time.c:107-116`) and `scale_reciprocal` (`time.c:156-176`) cannot trigger `#DE`; `hvm_get_tsc_scaling_ratio` (`xen/arch/x86/hvm/hvm.c:349-377`) checks `gtsc_khz / cpu_khz > (max_ratio >> ratio_frac_bits)` before `divq` and checks `ratio > max_ratio` after; `get_s_time() - elapsed_nsec` (`time.c:2956`) is unsigned 64-bit arithmetic; `incarnation + 1` (`time.c:2986`) is an informational counter only; `d->vcpu[0]` (`time.c:2994, 3005-3006`) is in bounds because `sanitise_domain_config` enforces `config->max_vcpus >= 1` (`xen/common/domain.c:822`) prior to `d->vcpu = xzalloc_array(..., config->max_vcpus)` (`domain.c:983`).
- Checked `dump_softtsc` (`time.c:3014-3058`): `key` parameter is unused; `domcnt` only counts loop iterations for a log line (`time.c:3051, 3056`); all `printk` format specifiers match field types (`%lu` for `unsigned long tsc_max_warp`/`tsc_check_count`, `%u` for `domid_t`, `%d` for `int tsc_mode`, `%#PRIx64` for `uint64_t vtsc_offset`, `PRIu32` for `uint32_t tsc_khz`/`incarnation`).
- Checked `setup_dump_softtsc` (`time.c:3060-3064`): takes `void`, passes constant `'s'` (`115 < 128 = ARRAY_SIZE(key_table)`).
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array subscript in `time.c:2931-3075`: only `d->vcpu[0]` at `time.c:2994, 3005-3006` (compile-time constant `0`, dom0-only caller). Checked `key_table[key]` in `handle_keypress` (`xen/common/keyhandler.c:87`), also dom0/serial-only. No guest-controlled array index exists in this chunk.
- Leads: none.

### c. Guest memory read twice (double fetch) or unchecked guest handles
- Checked `time.c:2931-3075`: no `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or guest pointer dereference appears anywhere in the chunk.
- Checked callers: `do_domctl` (`xen/common/domctl.c:322`) copies `xen_domctl` once into stack storage `curop` before dispatching `XEN_DOMCTL_settscinfo`; `do_sysctl` (`xen/common/sysctl.c:39, 131`) copies `xen_sysctl` once and reads each debug key byte once via `copy_from_guest_offset`.
- Leads: none.

### d. Locking, RCU, races with vCPU or domain teardown, use-after-free
- Checked `tsc_set_info` (`time.c:2940-3011`): from `arch_domain_create` (`xen/arch/x86/domain.c:920`), `d` is private to domain construction with no vCPUs created; from `XEN_DOMCTL_settscinfo` (`xen/common/domctl.c:370, 591` and `xen/arch/x86/domctl.c:899-909`), `d` is RCU-locked via `rcu_lock_domain_by_id`, serialized under `domctl_lock_acquire()`, checked against `d == currd`, and paused with `domain_pause(d)` across `tsc_set_info()` before `domain_unpause(d)`. VMX callees (`vmx_set_rdtsc_exiting`, `vmx_set_tsc_offset` at `xen/arch/x86/hvm/vmx/vmx.c:1527-1549`) bracket VMCS access with `vmx_vmcs_enter`/`vmx_vmcs_exit`.
- Checked `dump_softtsc` (`time.c:3014-3058`): runs in non-IRQ tasklet or sysctl context (`irq_callback=0` at `time.c:3062`, enforced by `keyhandler.c:90-100, 471-474`); `tsc_check_reliability()` (`time.c:2139-2156`) serializes via its local spinlock; `for_each_domain(d)` (`time.c:3037-3052`) is wrapped in `rcu_read_lock(&domlist_read_lock)` / `rcu_read_unlock(&domlist_read_lock)` (`time.c:3035, 3054`) with no domain pointer escaping the critical section.
- Checked `setup_dump_softtsc` (`time.c:3060-3064`): runs single-threaded during boot in `do_initcalls()` before `key_table` (`__ro_after_init`) is write-protected.
- Leads: none.

### e. Reference counts (pages, domains, RCU, grants)
- Checked `time.c:2931-3075`: no page, domain, or grant reference counts are taken or dropped inside the chunk.
- Checked caller balance: `do_domctl` pairs `rcu_lock_domain_by_id` with `rcu_unlock_domain`; `arch_do_domctl` (`xen/arch/x86/domctl.c:903, 908`) pairs `domain_pause(d)` with `domain_unpause(d)` regardless of `tsc_set_info()`'s return code; `dump_softtsc` pairs `rcu_read_lock(&domlist_read_lock)` (`time.c:3035`) and `rcu_read_unlock(&domlist_read_lock)` (`time.c:3054`) with no early returns.
- Leads: none.

### f. Error paths that leave state half-updated
- Checked `tsc_set_info` (`time.c:2940-3011`): the sole error return is `default: return -EINVAL;` (`time.c:2980-2981`), reached before any field of `d->arch` is written.
- Checked state-transition edge case (dom0-only, not an error return): `case XEN_CPUID_TSC_MODE_NEVER_EMULATE:` (`time.c:2972-2974`) sets `d->arch.vtsc = 0` without resetting `d->arch.tsc_khz` to `cpu_khz`. If dom0 first called `XEN_DOMCTL_settscinfo` with an unscalable `gtsc_khz` (forcing `vtsc = 1`) and later called `XEN_DOMCTL_settscinfo` on the same HVM domain with `NEVER_EMULATE`, `time.c:2990-2991` would write `d->arch.hvm.tsc_scaling_ratio = hvm_get_tsc_scaling_ratio(d->arch.tsc_khz)` (`0`), which causes VM-entry failure on VMX (`TSC_MULTIPLIER = 0` with `SECONDARY_EXEC_TSC_SCALING`). Standard creation (`arch_domain_create` sets `tsc_khz = cpu_khz`) and Qubes toolstack flows never issue that conflicting sequence, and only dom0 can call `XEN_DOMCTL_settscinfo`.
- Checked `dump_softtsc` (`void`, no error path) and `setup_dump_softtsc` (always returns `0`).
- Leads: none.

### g. Hypercall continuations and preemption
- Checked `time.c:2931-3075`: no hypercall continuations or guest-controlled iteration counts. `hvm_set_rdtsc_exiting` (`time.c:2993` -> `hvm.c:290`) loops over `d->max_vcpus` (dom0-only). `dump_softtsc` (`time.c:3037`) iterates over `domain_list` (dom0/serial-only; `run_all_nonirq_keyhandlers` calls `process_pending_softirqs()` between handlers at `keyhandler.c:469`).
- Leads: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked `tsc_set_info` (`time.c:2944`): `ASSERT(!is_system_domain(d))` is compiled out in release builds (`# CONFIG_DEBUG is not set`), and callers cannot pass system domains (`domain_create` exits at `xen/common/domain.c:1003` before `arch_domain_create`; `rcu_lock_domain_by_id` searches `domain_hash`, which excludes system domains). Callee assertions in `set_time_scale` (`time.c:263`), `div_frac` (`time.c:110`), and `scale_reciprocal` (`time.c:161`) are upheld by `gtsc_khz ?: cpu_khz` and shift normalization.
- Checked `dump_softtsc` (`time.c:3014-3058`): contains no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.
- Checked `setup_dump_softtsc` (`time.c:3060-3064`): `register_keyhandler('s', ...)` checks `BUG_ON(key >= ARRAY_SIZE(key_table))` (`115 < 128`) and `ASSERT(!key_table[key].fn)` (key `'s'` is registered nowhere else in `r44/xen/`).
- Leads: none.

### i. Uninitialized data copied to a guest
- Checked `time.c:2931-3075`: none of the three functions copy structures to guest memory. `XEN_DOMCTL_settscinfo` (`xen/arch/x86/domctl.c:898-910`) leaves `copyback = false`. `dump_softtsc` emits only `printk` output to the Xen console. `setup_dump_softtsc` writes only to `key_table['s']`.
- Leads: none.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs
- Checked `xen/include/hypercall-defs.c:195, 201, 275, 278`: `domctl` and `sysctl` use native `do_domctl`/`do_sysctl` without 32-bit compat shims; `CONFIG_PV32` is unset in Qubes `.config`, and `struct xen_domctl_tsc_info` (`xen/include/public/domctl.h:787-794`) uses explicit 32-bit fields, `uint32_t pad`, and `uint64_aligned_t`.
- Checked PV vs HVM/PVH handling in `tsc_set_info`: PV hardware domain returns early at `time.c:2946-2950` (`d->arch.vtsc = 0`); HVM and PVH (`is_hvm_domain(d)` at `time.c:2969, 2987`) configure hardware TSC scaling (`time.c:2989-2991`), update RDTSC exiting across all vCPUs (`time.c:2993`), and refresh BSP (`d->vcpu[0]`) `sync_tsc` and `hvm_set_tsc_offset` when `incarnation == 0` (`time.c:2994-3007`), while APs synchronize via `hvm_vcpu_reset_state` (`hvm.c:4026`) and restore updates each vCPU in `hvm_load_cpu_ctxt` (`hvm.c:1128`). PV64 stub domains skip the HVM block and use `d->arch.vtsc` in `pv/domain.c:218` and `pv/emul-priv-op.c:940`.
- Checked `dump_softtsc`: only logs `"(hvm)"` for HVM/PVH domains (`time.c:3043`), touching no per-vCPU state.
- Leads: none.

### k. XSM checks (stub domain and driver domain boundaries)
- Checked `XEN_DOMCTL_settscinfo` and `XEN_DOMCTL_createdomain` (`xen/common/domctl.c:550`): both invoke `xsm_domctl(XSM_PRIV, d, op)`. With `# CONFIG_XSM is not set`, `xsm_default_action(XSM_PRIV, current->domain, d)` (`xen/include/xsm/dummy.h:97-100`) allows only `is_control_domain(current->domain)` (dom0); `XSM_DM_PRIV` (stub domain) and non-privileged driver domains are rejected with `-EPERM`.
- Checked `XEN_SYSCTL_debug_keys` (`xen/common/sysctl.c:45`): invokes `xsm_sysctl(XSM_PRIV, op)` -> `is_control_domain(current->domain)` (`xen/include/xsm/dummy.h:181, 97-100`), rejecting all guests, stub domains, and driver domains with `-EPERM`.
- Checked `setup_dump_softtsc`: boot-time `__init` only.
- Leads: none.

### l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: `xen/arch/x86/time.c` has no recorded XSA entries (`-`).
- Checked upstream history (`git log -L :tsc_set_info:xen/arch/x86/time.c` in `/srv/qubes-lab/repos/xen`): the relevant past bug fix in this chunk is commit `ad15a0a8ca` ("x86/time: prevent overflow with high frequency TSCs"), changing `d->arch.tsc_khz * 1000` to `d->arch.tsc_khz * 1000UL` (`time.c:2958`). Verified the `1000UL` promotion is present in `r44` (`time.c:2958`) and `r43` (`time.c:2824`), with no remaining 32-bit frequency overflow in the chunk.
- Verified `earlier-reviews.tsv` hits for `xen/arch/x86/time.c` cover `stime2tsc` and `update_vcpu_system_time` / `vcpu_time_area`, outside lines `2931-3075`.
- Leads: none.
