# Summary — XF43-0002 (Chunk X43-0002)

- **Chunk**: `X43-0002` | tree `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9 patch queue) | class `G` | `xen/arch/x86/domain.c:1079-2576` (1,498 lines)
- **Ledger verification**: `python3 /srv/lanes/xenwave/ledger_check.py X43-0002 LEDGER.tsv` -> `OK X43-0002 rows=26`

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 26 |
| `clean` | 23 |
| `lead` | 1 (`arch_set_info_guest`, producing 2 leads) |
| `unreachable` | 2 (`arch_dump_domain_info`, `arch_dump_vcpu_info`) |
| `not-built` | 0 |

## Leads by Confidence

1. **`X43-0002-01`** (`xen/arch/x86/domain.c:1414`, `arch_set_info_guest`): PV64 `arch_set_info_guest()` reuses `v->arch.old_guest_table` as active `v->arch.guest_table` (CR3) without checking `!v->arch.old_guest_table_partial`, allowing a partially-demoted `PGT_partial` L4 table with dropped child page-table refs to become active CR3 (triggers `BUG_ON` host crash on teardown/switch and dangling L4 PTEs).
   - Ratings: `defect: high`, `trigger under Qubes defaults: low` (requires multi-vCPU PV64 guest; default Qubes PV64 stubdoms have `max_vcpus = 1` hardcoded in `libxl_dm.c:2329`, default AppVMs are PVH, and default driver domains are HVM).
   - Duplicate status: same unfixed defect in `r44` (`xen/arch/x86/domain.c:1509`, tracked as `X44-0003-01` / `XV-001B` / `XV-011`) and upstream `QubesOS/xen` `dev-qubes` HEAD (`119f9b8f47`).
2. **`X43-0002-02`** (`xen/arch/x86/domain.c:1447`, `arch_set_info_guest`): PV64 `arch_set_info_guest()` installs `ctrlreg[3]` into `v->arch.guest_table` before validating non-zero `ctrlreg[1]`, and fails to clear or move `v->arch.guest_table` on non-restart errors (`-EINVAL`, etc.) while leaving `v->is_initialised == 0`, so a subsequent `VCPUOP_initialise` overwrites `v->arch.guest_table` and permanently leaks general + `PGT_root_page_table` type references (permanent zombie domain / host memory leak).
   - Ratings: `defect: high`, `trigger under Qubes defaults: low` (same multi-vCPU PV64 precondition).
   - Duplicate status: same unfixed defect in `r44` (`xen/arch/x86/domain.c:1543`, tracked as `X44-0003-02` / `XV-011`) and upstream `QubesOS/xen` `dev-qubes` HEAD (`119f9b8f47`).

## Notable `r43` Delta & `scope.tsv` Verification

- **XSA-552 (`0513-xsa552-4.19-1.patch`, `0514-xsa552-4.19-2.patch`)**: both patches are applied in `r43` (`update_vcpu_time_handle()` at 1585-1608 and `do_vcpu_op()` at 1640-1643, 1655-1658). Both functions were audited and found clean (unlike unpatched `r44`, which produced `X44-0003-03`).
- **`scope.tsv` reachability note**: class `G` is accurate, but the generic G01 reachability note lists `sched_op`, `physdev_op`, `xen_version`, `multicall`, hypercall entry/dispatch, `XSM_DM_PRIV` domctls, and guest-memory copy helpers, none of which reside in `xen/arch/x86/domain.c`. Guest reachability in this chunk is specifically via `do_vcpu_op()` (`__HYPERVISOR_vcpu_op`), HVM vLAPIC INIT/reset (`arch_vcpu_reset()`), and vCPU context switching / kicking.

## Model Record

- Session model (from transcript / environment `PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`): **`ai-gateway/gemini/gemini-4-neon` (xhigh)** performed every step (chunk metadata inspection, sequential source audit of all 26 functions, incremental `LEDGER.tsv` + `LEDGER.times`, bug-class checklist pass, `r44`/upstream/tracker duplicate checks, `xenidx.py` variant checks, and writing internal lane artifacts `LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, and `STATUS`).
- Refusal fallbacks: none.
- No fix code, PoC/exploit code, or user-facing public prose was written.
