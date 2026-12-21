# Summary: XF44-0003 (Chunk X44-0003)

- **Chunk**: `X44-0003` | tree `r44` (Xen 4.22.0-1) | class `G` | `xen/arch/x86/domain.c:1111-2440` (1,330 lines, 21 functions)
- **Model used** (from session transcript `PI_SESSION_FILE`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`) for all steps (source review, bug-class audit, variant search, duplicate search, and notes). No submitted patches or public user-facing prose were written.

## Counts

- **Functions reviewed**: 21
- **clean**: 19
- **lead**: 2 functions (`arch_set_info_guest`, `do_vcpu_op`), producing **3** distinct leads in `FINDINGS.md`
- **unreachable**: 0
- **not-built**: 0
- **Gate check**: `ledger_check.py X44-0003 LEDGER.tsv` -> `OK X44-0003 rows=21`

## Leads by confidence

1. **X44-0003-03** (`xen/arch/x86/domain.c:1705`, `do_vcpu_op`) — `defect: high`, `trigger under Qubes defaults: high`
   - Remote `VCPUOP_register_vcpu_time_memory_area` calls `force_update_vcpu_system_time(v)` without `v == current`, pausing `v`, or `domain_lock(d)`, racing with `VCPUOP_register_vcpu_time_phys_area` (`unmap_domain_page_global` + `put_page_and_type`) for a ring-0 UAF / unmapped vmap write.
   - **Duplicate / patch status**: Known **XSA-552** (previously tracked in `H3-xen-boundary` / `EXP-U67`, already patched in `r43` 4.19.6-9 by `0513`/`0514-xsa552-4.19-*.patch`), **still unpatched** in `r44` (`qubes-vmm-xen main` 4.22.0-1) and `/srv/qubes-lab/repos/xen` `HEAD` (`6d59811c3e`).
2. **X44-0003-01** (`xen/arch/x86/domain.c:1509`, `arch_set_info_guest`) — `defect: high`, `trigger under Qubes defaults: low`
   - **New, unpatched in `r44`, `r43`, and upstream `HEAD` (`6d59811c3e`)**: incomplete XSA-299 (`c40b33d726`) fix. `else if ( cr3_page == v->arch.old_guest_table )` omits `!v->arch.old_guest_table_partial`. If `put_old_guest_table(v)` at line 1517 preempts (`-ERESTART`), `P1` is partially demoted (`PGT_partial` set, `PGT_validated` clear, upper L4 slots' L3/L2/L1 children released while L4Es remain live in `P1`); a subsequent retry passing `ctrlreg[3]=P1` installs `P1` directly into `v->arch.guest_table` / `CR3`, causing both a release-build host `BUG_ON(x & PGT_partial)` crash in `_put_page_type` (`mm.c:2814`) and hardware `CR3` pointing to an L4 table whose already-demoted L3/L2/L1 pages can be remapped writable.
   - `trigger under Qubes defaults: low` because default AppVMs are PVH, driver domains are HVM, and PV64 stub domains have `max_vcpus = 1` (`libxl_dm.c:2085`); requires a non-default multi-vCPU PV64 qube (`virt_mode=pv`, `vcpus >= 3` or `vcpus >= 2` with shared memory/DMA).
3. **X44-0003-02** (`xen/arch/x86/domain.c:1543`, `arch_set_info_guest`) — `defect: high`, `trigger under Qubes defaults: low`
   - **New, unpatched in `r44`, `r43`, and upstream `HEAD` (`6d59811c3e`)**: after storing the validated kernel L4 page in `v->arch.guest_table` at line 1543, any non-`-ERESTART` error validating `c.nat->ctrlreg[1]` (`1550` or `1571`) returns `-EINVAL` at lines 1594-1600 without releasing or saving `v->arch.guest_table` while leaving `v->is_initialised == 0`. Retrying `VCPUOP_initialise` overwrites `v->arch.guest_table`, deterministically leaking general and `PGT_l4_page_table` refs and leaving an indestructible zombie domain on destroy.
   - `trigger under Qubes defaults: low` because default Qubes domains are PVH/HVM or 1-vCPU PV64 stub domains; triggers deterministically in 2 hypercalls on any non-default `virt_mode=pv` qube (default `vcpus = 2`).

## Scope note (`scope.tsv`)

- Class `G` is accurate. The generic reachability note in `scope.tsv` mentions hypercalls not implemented in `xen/arch/x86/domain.c` (`sched_op`, `physdev_op`, `xen_version`, `multicall`, `domctl`, guest-memory copy helpers) and implies `XSM_DM_PRIV` reachability, whereas `XEN_DOMCTL_setvcpucontext` requires `XSM_PRIV` (dom0-only) and PV64 stub domains cannot reach `arch_set_info_guest` via `VCPUOP_initialise` under Qubes defaults because `libxl_dm.c:2085` sets `max_vcpus = 1`.
