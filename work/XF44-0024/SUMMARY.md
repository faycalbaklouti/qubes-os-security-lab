# Summary: XF44-0024 (`X44-0024` — `xen/common/version.c:1-247`, tree `r44`)

## Counts

| Metric | Count |
|---|---:|
| Functions | 17 |
| clean | 10 |
| lead | 0 |
| unreachable | 6 |
| not-built | 1 |

`ledger_check.py X44-0024 LEDGER.tsv`: `OK X44-0024 rows=17` (exit 0).

## Leads by Confidence

None (0 leads).

## Scope Note Check

`scope.tsv` classifies `xen/common/version.c` as `G` with the shared G01 note ("hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers"). In `r44`, the `do_xen_version()` hypercall handler lives in `xen/common/kernel.c`, while `xen/common/version.c` provides compile-time version/build-info getters (`clean`, 10 functions reachable via `do_xen_version()`, `cpuid_hypervisor_leaves()`, or `print_xen_info()`), plus 6 boot-only/dom0-only/unused functions (`unreachable`: `xen_compile_time`, `xen_compile_host`, `xen_banner`, `print_version`, `xen_build_id_check`, `xen_build_init`) and 1 elided compile-time assertion function (`not-built`: `build_assertions`). No guest input enters any function in this chunk.

## Model Record (from session transcript)

- Source reading, caller tracing, ledger authoring, bug-class audit, r43/upstream comparison, and deliverable writing: `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; 100% of assistant turns in session transcript, no refusal fallback triggered).
- No fix code, upstream prose, or public tracker documentation was written.
