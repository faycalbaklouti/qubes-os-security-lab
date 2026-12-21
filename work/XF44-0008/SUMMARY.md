# Summary: XF44-0008 (`X44-0008`, `xen/arch/x86/hypercall.c:1-241`, tree `r44`)

## Counts
- Total functions: 4
- `clean`: 2 (`hypercall_xlat_continuation`, `arch_do_multicall_call`)
- `lead`: 1 (`hypercall_create_continuation`)
- `unreachable`: 1 (`arch_hypercall_tasklet_result`)
- `not-built`: 0

## `scope.tsv` Reachability Check
`scope.tsv` assigns `xen/arch/x86/hypercall.c` to class `G`. That classification is accurate for the file as a whole: HVM64, HVM32, PVH, PV64 stub domains, and driver domains all reach `hypercall_create_continuation()` and `arch_do_multicall_call()`, and 32-bit/16-bit/real-mode HVM/PVH guests reach `hypercall_xlat_continuation()` (`CONFIG_COMPAT=y`, `CONFIG_HVM=y`, `# CONFIG_PV32 is not set`). One function in the file, `arch_hypercall_tasklet_result()`, is dom0-only (`unreachable` by guests under Qubes OS defaults) because every compiled caller of `continue_hypercall_on_cpu()` requires `XSM_PRIV` (`CONFIG_KEXEC` and `pv_shim` are off).

## Leads by Confidence
- **defect: medium / trigger under Qubes defaults: low (dom0-only functional bug, not a guest-triggerable security issue)**
  - `X44-0008-01` (`xen/arch/x86/hypercall.c:41`): `hypercall_create_continuation()` updates `mcs->call.args[]` when `MCSF_in_multicall` is set but ignores its `op` parameter (unlike `regs->rax = op` at line 54 for direct hypercalls). If dom0 invokes `XEN_DOMCTL_shadow_op` (`XEN_DOMCTL_SHADOW_OP_CLEAN`/`PEEK`/`OFF`) inside `HYPERVISOR_multicall` and it preempts, `arch_do_domctl()` (`xen/arch/x86/domctl.c:229`) requests continuation under `__HYPERVISOR_paging_domctl_cont`, but `mcs->call.op` stays `__HYPERVISOR_domctl`; resuming re-enters `paging_domctl(..., resuming=0)`, fails with `-EBUSY`, and leaves the target domain paused with `d->arch.paging.preempt.dom` stuck set. Present in `r43`, `r44`, and newest `dev-qubes` `HEAD`. Not reachable by untrusted qubes, stub domains, or driver domains (`XSM_PRIV`).

## Verification
- `ledger_check.py X44-0008 LEDGER.tsv`: `OK X44-0008 rows=4` (exit 0), with sequential per-function timestamps recorded in `LEDGER.times`.
- `FINDINGS.md` `## LEAD` heading checked against `wave_status.py` `LEAD_RE`.

## Model Record
- Source review, bug-class checklist, duplicate/variant checks, and deliverable authoring: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), verified from session transcript `/root/.omo/agent/sessions/--srv-lanes-XF44-0008--/2026-12-20T23-48-40-459Z_01a295db-818b-7c74-bb5c-82d7b6cb2e66.jsonl` (single model throughout; no refusal fallback triggered; no fix code or external prose written).
