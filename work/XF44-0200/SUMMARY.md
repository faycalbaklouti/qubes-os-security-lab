# Summary — XF44-0200 (Chunk X44-0200)

## Counts

- **Chunk:** `X44-0200` (`r44`, class G, `xen/common/vsprintf.c:1-826`, `xen/common/wait.c:1-293`)
- **Total functions:** 25
- **clean:** 14 (`xen/common/vsprintf.c`: 13; `xen/common/wait.c`: 1)
- **lead:** 2 function rows (`__prepare_to_wait`, `check_wakeup_from_wait`) covering 1 unique defect (`LEAD X44-0200-01`)
- **unreachable:** 9 (`xen/common/vsprintf.c`: 2 [`vscnprintf`, `scnprintf`]; `xen/common/wait.c`: 7 [`init_waitqueue_vcpu`, `init_waitqueue_head`, `destroy_waitqueue_head`, `wake_up_nr`, `__finish_wait`, `prepare_to_wait`, `finish_wait`])
- **not-built:** 0

## Leads by Confidence

1. **`LEAD X44-0200-01`** (`xen/common/wait.c:243`, paired with `__prepare_to_wait` at `wait.c:148-167`): `defect: high` | `trigger under Qubes defaults: low` — `check_wakeup_from_wait()` and `__prepare_to_wait()` save and restore only the regular stack (`%rsp`) and omit CET Supervisor Shadow Stack state (`SSP`/frames) under `CONFIG_XEN_SHSTK=y`, causing an unconditional supervisor `#CP[0001] near ret` panic in `do_entry_CP()` upon wakeup once `vm_event` is enabled by dom0 (not enabled under Qubes OS defaults).

## `scope.tsv` Reachability Check

- `xen/common/vsprintf.c`: Generally accurate (guest error/debug/console/ioreq paths reach `vsnprintf`, `snprintf`, `pointer`, `number`, `string`, `xasprintf`, `xvasprintf`), except `vscnprintf` has zero callers in `r44/xen/` and `scnprintf`'s only built caller (`read_scaling_available_governors`) is restricted to dom0 via `xsm_sysctl(XSM_PRIV)`.
- `xen/common/wait.c`: `scope.tsv` describes it as a core service every hypercall/exit path uses. In `r44`, only `check_wakeup_from_wait()` runs on every HVM/PV vCPU resume (returning immediately on `wqv->esp == NULL` under Qubes defaults); `init_waitqueue_vcpu`/`destroy_waitqueue_vcpu` run on vCPU creation/teardown; all remaining 7 functions are exclusively called by `vm_event` (`xen/common/vm_event.c`), which requires dom0 `XEN_DOMCTL_vm_event_op` (`xsm_domctl(XSM_PRIV)`) and is unused under Qubes defaults.

## Model Record

Verified from session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0200--/2026-12-21T03-44-38-054Z_01a296b3-88a6-7e5f-b9f0-95aae9481994.jsonl`):
- Source review, caller/variant analysis, duplicate search, checklist, findings, summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; no refusal fallbacks).
