# Findings: X44-0127 (`xen/arch/x86/mm/shadow/none.c:1-77`)

No leads.

## Why the bug-class pass found nothing

`xen/arch/x86/mm/shadow/none.c` (77 lines, 9 functions) is the compile-time stub module built when `CONFIG_SHADOW_PAGING` is disabled (as in Qubes OS `r44` and `r43`). Its two exported functions (`shadow_domain_init` and `shadow_vcpu_init`) install immutable `static const` callback tables (`sh_none_ops` and `sh_paging_none`), and its seven static `cf_check` callbacks contain only `ASSERT`/`ASSERT_UNREACHABLE` statements and constant returns (`-EOPNOTSUPP`, `0`, `true`, `gfn_x(INVALID_GFN)`, `pagetable_null()`).

Across all twelve bug classes (a-l), no defect exists and no attacker in the threat model (HVM/PVH qube, PV64 stub domain, or driver domain) can invoke any function in this file under Qubes OS defaults (`CONFIG_SHADOW_PAGING=n`, `CONFIG_XSM=n`):

1. **Initialization functions (`shadow_domain_init`, `shadow_vcpu_init`)** are called only during `domain_create` / `vcpu_create` from boot (`setup.c:1076`, `dom0_build.c:262`, `sched/core.c:3494`) or `XSM_PRIV`-gated domctls (`XEN_DOMCTL_createdomain`, `XEN_DOMCTL_max_vcpus` in `common/domctl.c:550,684,718`). Under `CONFIG_XSM=n`, `XSM_PRIV` allows only `is_control_domain(current->domain)` (dom0).
2. **Log-dirty callbacks (`_toggle_log_dirty`, `_clean_dirty_bitmap`)** are called only via `d->arch.paging.log_dirty.ops` inside `paging_domctl` (`paging.c:221,237,576,707,710,718`), which is strictly gated by `xsm_domctl(XSM_PRIV)` (`common/domctl.c:550`, `paging.c:746`) for dom0 only.
3. **Paging mode callbacks (`_update_paging_modes`, `_page_fault`, `_invlpg`, `_gva_to_gfn`, `_update_cr3`)** are never installed on HVM or PVH domains because `arch_sanitise_domain_config` (`arch/x86/domain.c:630`) forbids HVM without HAP when `!CONFIG_SHADOW_PAGING`, so every HVM/PVH domain uses `hap_domain_init` / `hap_vcpu_init`. Only PV domains (dom0 and PV64 stub domains) install `sh_paging_none` and `_update_paging_modes`, and for PV domains `d->arch.paging.mode` remains `0` permanently (`sanitise_domain_config` at `common/domain.c:828` rejects `hap && !hvm`; `shadow_enable` and `_toggle_log_dirty` return `-EOPNOTSUPP`; `pv_l1tf_check_pte` at `asm/shadow.h:208-212` crashes the domain instead of enabling shadow mode). Every PV caller (`arch/x86/domain.c:1610`, `traps.c:1731`, `arch/x86/mm.c:563,6585`, `paging.c:918`) guards the callback with `paging_mode_enabled(d)`, and every `paging_gva_to_gfn` / `paging_ga_to_gfn_cr3` / `paging_flush_tlb` caller is HVM-only.
4. **Uninitialized fields in `struct paging_domain` / `struct paging_mode`** (`alloc_page`, `free_page`, `flush_tlb`, `p2m_ga_to_gfn`, `guest_levels`, `shadow.shadow_levels`) were traced across all callers in `r44` and are likewise unreachable for PV domains under `CONFIG_SHADOW_PAGING=n`.
5. **XSA history (XSA-397, XSA-438)**: both historical commits (`82417e0fd8da`, `fb0ff49fe9f7`, plus follow-up `e71157d1ac2a`) were signature adjustments to the stub callbacks for fixes in real shadow/log-dirty code, not bugs in `none.c`.

## `scope.tsv` class and reachability check

`scope.tsv` classifies `xen/arch/x86/mm/shadow/none.c` as class `G` with the directory-level `mm/` note (`memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured`). Against the code under Qubes defaults (`CONFIG_SHADOW_PAGING=n`, `CONFIG_XSM=n`), that note is overbroad and the effective class is **D0**: none of `XENMEM_*`, `XENMEM_access_op`, `p2m`, `HAP`, `altp2m`, `PoD`, or nested p2m invokes any function in `none.c`, and no untrusted domain (HVM/PVH qube, PV64 stub domain, or driver domain) can trigger any of its 9 functions.

## Tree comparison (`r43` and upstream)

`xen/arch/x86/mm/shadow/none.c` is byte-for-byte identical between `r44`, `r43`, and upstream HEAD (`e71157d1ac2a` in `/srv/qubes-lab/repos/xen` on `aws`).
