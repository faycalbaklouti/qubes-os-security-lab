# Bug-Class Checklist: X44-0127 (`xen/arch/x86/mm/shadow/none.c:1-77`)

Chunk scope: `xen/arch/x86/mm/shadow/none.c:1-77` (9 functions, compiled when `CONFIG_SHADOW_PAGING=n`).
Qubes `r44` `xen/.config`: `CONFIG_SHADOW_PAGING` unset, `CONFIG_HVM=y`, `CONFIG_PV=y`, `CONFIG_PV32` unset, `CONFIG_XSM` unset, `CONFIG_DEBUG` unset, `CONFIG_MEM_PAGING` unset, `CONFIG_MEM_SHARING` unset.

## a. Sizes, counts, and indices from a guest
- Checked all 9 functions (`none.c:4-77`) and static structs `sh_none_ops` (`none.c:23-27`) and `sh_paging_none` (`none.c:64-71`).
- No arithmetic, buffer sizing, loops, or array indexing exist anywhere in the file. Parameters `va` (`none.c:37,51`) and `linear` (`none.c:43`) are ignored.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `none.c:1-77`: zero array indexing or table lookups.
- Checked domain/type checks in callers: `is_hvm_domain()` and `hap_enabled()` (`xen/include/xen/sched.h:1216-1232`) use `evaluate_nospec()`; `xsm_default_action()` (`xen/include/xsm/dummy.h:85-95`) uses `evaluate_nospec()`.
- Leads: none.

## c. Guest memory reads (double fetch, `copy_from_guest` / `copy_to_guest`, `guest_handle_okay`)
- Checked `none.c:1-77`: no guest memory access, guest handle dereference, or pointer dereference of guest-supplied addresses (`va`, `linear`, `pfec` are never dereferenced).
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `shadow_domain_init` (`none.c:20-34`) and `shadow_vcpu_init` (`none.c:73-77`): both write pointers to immutable `static const` structures (`sh_none_ops`, `sh_paging_none`) during single-threaded domain/vCPU construction (`arch_domain_create`, `arch_vcpu_create`) before the domain or vCPU is visible or scheduled.
- Checked `paging_log_dirty_enable` (`paging.c:220-222`), `paging_log_dirty_disable` (`paging.c:233-239`), and `paging_log_dirty_op` (`paging.c:572-578`): all invoke `log_dirty.ops` while `d` is paused and without holding the paging lock.
- Checked uninitialized fields left `NULL`/zero by `none.c` (`d->arch.paging.alloc_page`, `free_page`, `flush_tlb`, `sh_paging_none.p2m_ga_to_gfn`, `guest_levels`, `shadow.shadow_levels`):
  - `alloc_page`/`free_page` (`p2m.c:462,488,1423`, `p2m-basic.c:179`, `paging.c:49,99`, `vmcs.c:1662,1697`) are called only for HAP/translated domains or when `log_dirty.top != INVALID_MFN` (never true for PV domains when `!CONFIG_SHADOW_PAGING`).
  - `flush_tlb` (`asm/paging.h:271`) is called only by `hvmop_flush_tlb_all` (`hvm.c:4090`, gated by `is_hvm_domain`) and `viridian.c:727,779` (HVM-only).
  - `p2m_ga_to_gfn` (`asm/paging.h:264`) is called only by `nestedsvm.c:1135` (HVM+HAP+nested-virt).
  - `guest_levels`/`shadow_levels` (`paging.c:923-927`) are gated by `paging_mode_enabled(v->domain)` and zero-initialized in `sh_paging_none`.
- Leads: none.

## e. Reference counts
- Checked `none.c:1-77`: no calls to `get_page`, `put_page`, `get_domain`, `put_domain`, `rcu_lock_domain_by_id`, or grant map refcounts.
- Checked `shadow_domain_init` (`none.c:33`) returning `-EOPNOTSUPP` for HVM: `arch_sanitise_domain_config` (`arch/x86/domain.c:630`) rejects `hvm && !hap && !IS_ENABLED(CONFIG_SHADOW_PAGING)` before `domain_create` allocates `d`.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked `shadow_domain_init` (`none.c:22-33`): explicitly installs `sh_none_ops` and `_update_paging_modes` before returning `-EOPNOTSUPP` for HVM so teardown cannot observe NULL pointers.
- Checked `_toggle_log_dirty` (`none.c:4-8`): returns `-EOPNOTSUPP` without modifying `d->arch.paging.mode` or any domain state.
- Checked `_page_fault` (`none.c:40`), `_invlpg` (`none.c:46`), `_gva_to_gfn` (`none.c:54`), `_update_cr3` (`none.c:61`): pure constant returns (`0`, `true`, `gfn_x(INVALID_GFN)`, `pagetable_null()`) with no state mutation.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked `none.c:1-77`: all 9 functions execute in constant time with no loops or continuation state.
- Checked `do_paging_domctl_cont` (`paging.c:728-772`): repeats `xsm_domctl(XSM_PRIV, d, &op)` at line 746 before calling `paging_domctl`.
- Leads: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked all 9 functions: zero `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls.
- `ASSERT(is_pv_domain(d))` at `none.c:6,12` and `ASSERT(is_pv_vcpu(v))` at `none.c:75` compile out in Qubes release builds (`CONFIG_DEBUG` unset, `xen/include/xen/bug.h:145`), and the invariant holds at every caller (`arch/x86/domain.c:630`, `common/domain.c:828`, `paging.c:635,646`).
- `ASSERT_UNREACHABLE()` at `none.c:17,39,45,53,60` compiles out in release builds (`xen/include/xen/bug.h:146`), and all 5 callbacks are guarded against invocation on PV domains (`d->arch.paging.mode == 0` permanently when `!CONFIG_SHADOW_PAGING`) and never installed on HVM/PVH domains.
- Leads: none.

## i. Uninitialized data copied to a guest
- Checked `none.c:1-77`: no data is copied to any guest and no stack structures are returned to guest memory.
- Leads: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Checked `CONFIG_PV32` (unset in Qubes) and `CONFIG_HVM=y` (`_gva_to_gfn` at `none.c:49-56` and `.gva_to_gfn` at `none.c:67-69` are compiled in).
- Checked domain-type split across all callers:
  - `sanitise_domain_config` (`common/domain.c:828`) rejects `hap && !hvm`.
  - `arch_sanitise_domain_config` (`arch/x86/domain.c:630`) and dom0 setup (`arch/x86/setup.c:1059-1062`) reject `hvm && !hap && !IS_ENABLED(CONFIG_SHADOW_PAGING)`.
  - Every HVM/PVH domain uses HAP (`hap_domain_init`/`hap_vcpu_init`); only PV domains (dom0 and PV64 stub domains) use `shadow_domain_init`/`shadow_vcpu_init` from `none.c`, and no built code path can set any bit in `d->arch.paging.mode` for a PV domain (`hap.c:188,207,536,636` require `hap_enabled(d)`; `shadow_enable` at `asm/shadow.h:105-106` and `_toggle_log_dirty` at `none.c:7` return `-EOPNOTSUPP`; `pv_l1tf_check_pte` at `asm/shadow.h:208-212` crashes the domain instead of enabling shadow mode).
- Checked cross-vCPU callers (`paging_dump_vcpu_info` at `paging.c:918`, `hvm_set_param` at `hvm.c:4260-4261` guarded by `is_hvm_domain` at `hvm.c:4404`, `dbg_hvm_va2mfn` at `gdbsx.c:37` guarded by `is_hvm_domain` at `gdbsx.c:126`): none invoke `none.c` callbacks on another vCPU.
- Leads: none.

## k. XSM checks for stub domains and driver domains
- Checked `do_domctl` (`common/domctl.c:550`) and `do_paging_domctl_cont` (`paging.c:746`): both call `xsm_domctl(XSM_PRIV, d, op)`.
- Checked `xsm_domctl` and `xsm_default_action` (`xen/include/xsm/dummy.h:97-100,151-175`) under `CONFIG_XSM=n`: `XSM_PRIV` allows only `is_control_domain(src)` (dom0). Neither a stub domain (`XSM_DM_PRIV`, `src->target == target`) nor a driver domain nor an HVM/PVH qube can pass `XSM_PRIV` to reach `shadow_domain_init`, `shadow_vcpu_init`, `_toggle_log_dirty`, or `_clean_dirty_bitmap`.
- Leads: none.

## l. Chunk XSA history (`xsa-history.tsv`)
- `xsa-history.tsv` records two XSAs touching `xen/arch/x86/mm/shadow/none.c`:
  - **XSA-397** (`82417e0fd8da`, follow-up cleanup): dropped the `bool log_global` parameter from `log_dirty_ops.enable` and merged `_enable_log_dirty` / `_disable_log_dirty` into `_toggle_log_dirty` (`none.c:4-8,24-25`). The underlying vulnerability was in log-dirty tracking (`paging.c`/`hap.c`/`shadow/common.c`), not `none.c`; the stub still unconditionally returns `-EOPNOTSUPP`.
  - **XSA-438** (`fb0ff49fe9f7`, CVE-2023-34322, followed by `e71157d1ac2a`): changed `paging_mode.update_cr3` to return `pagetable_t` so real shadow mode could defer releasing top-level shadow references, then dropped the unused `do_locking` parameter. `none.c` only updated `_update_cr3` (`none.c:58-62`) to return `pagetable_null()`. Real shadow code is not built (`CONFIG_SHADOW_PAGING=n`), and all 7 indirect callbacks carry `cf_check` (`5ea891766280`, `82081d6ef72b`).
- Leads: none.
