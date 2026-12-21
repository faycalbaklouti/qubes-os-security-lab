# Summary — Chunk X44-0015 (Lane XF44-0015)

Chunk: `X44-0015` | Tree: `r44` | Class: `G` | Priority: `G01 hypercall handlers` | 292 lines | 5 functions  
Files: `xen/common/compat/domain.c:1-148`, `xen/common/compat/multicall.c:1-55`, `xen/common/compat/xlat.c:1-89`

## Counts

| Metric | Count |
|---|---:|
| Total functions | 5 |
| clean | 3 |
| lead | 0 |
| unreachable | 1 |
| not-built | 1 |

Per-function breakdown:
- `xen/common/compat/domain.c:compat_common_vcpu_op` (41–138): `clean`
- `xen/common/compat/multicall.c:xlat_multicall_entry` (15–24): `clean`
- `xen/common/compat/multicall.c:__trace_multicall_call` (34–43): `not-built` (`CONFIG_TRACEBUFFER` unset in Qubes `xen/.config:108`)
- `xen/common/compat/xlat.c:xlat_start_info` (12–19): `unreachable` (32-bit PV dom0/shim boot-only; `CONFIG_PV32` unset in Qubes `xen/.config`)
- `xen/common/compat/xlat.c:xlat_vcpu_runstate_info` (21–27): `clean`

## Leads by confidence

None (0 leads).

## Reachability note check (`scope.tsv`)

All three files are listed as class `G` in `scope.tsv`, which is accurate at the file level because `compat_common_vcpu_op`, `xlat_multicall_entry`, and `xlat_vcpu_runstate_info` are reachable from non-64-bit HVM/PVH guests. Under Qubes defaults (`CONFIG_PV32=n`, `CONFIG_TRACEBUFFER=n`), PV64 stub domains and dom0 cannot reach any function in these three files, the PV branch of `compat_common_vcpu_op(VCPUOP_initialise)` (`compat/domain.c:69-86`) is unreachable, `xlat_start_info` is unreachable (boot-only 32-bit PV dom0/shim), and `__trace_multicall_call` is not compiled into `xen-syms`.

## Gate check

`python3 /srv/lanes/xenwave/ledger_check.py X44-0015 LEDGER.tsv`: `OK X44-0015 rows=5` (exit 0).

## Models used

- Source audit, caller tracing, bug-class checklist, ledger, and findings: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred in this session's transcript).
