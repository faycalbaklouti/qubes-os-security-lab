# Summary — XF44-0060 (`X44-0060`, `xen/arch/x86/hvm/vmx/vmx.c:2952-4174`, tree r44)

## Function counts
- Total functions reviewed: 33 (`ledger_check.py X44-0060 LEDGER.tsv` -> `OK X44-0060 rows=33`)
- `clean`: 22
- `lead`: 2
- `unreachable`: 9
- `not-built`: 0

## Leads by confidence
1. **High confidence (defect: high, trigger under Qubes defaults: high)**
   - `LEAD X44-0060-01` | `xen/arch/x86/hvm/vmx/vmx.c:3209` | Release-build host `BUG_ON(len < 1)` in `get_instruction_length()` reachable via stubdom `XEN_DMOP_inject_event` with `insn_len=0` and an IDT task gate (`EXIT_REASON_TASK_SWITCH`). Present in `r44`, `r43`, and newest upstream `dev-qubes` (`119f9b8f47`). Related prior tracker entries (`EXP-U19-05`, `X44-0035-01`) only identified `CONFIG_DEBUG=y` `ASSERT()` panics and omitted `data->insn_len` validation; this path triggers a release-build `BUG_ON` host panic on Intel CPUs with `IA32_VMX_MISC[30] == 1` (Haswell+).
2. **Medium/low Qubes-default trigger (defect: high, trigger under Qubes defaults: low)**
   - `LEAD X44-0060-02` | `xen/arch/x86/hvm/vmx/vmx.c:3255` | `vmx_invlpg()` checks only `cpu_has_vmx_vpid` without verifying `v->arch.hvm.n1asid.asid != 0`, causing `vpid_sync_vcpu_gva()` -> `__invvpid()` (`vmx.h:445`) to execute `INVVPID` with `VPID=0` and hit host `BUG()` when Xen is booted with `asid=0` (guest emulated `INVPCID`) or in `vmx_realmode` before first VM-entry when `unrestricted_guest=0` / unsupported. Present in `r44`, `r43`, and newest upstream `dev-qubes` (`119f9b8f47`); not in tracker.

## `scope.tsv` reachability check
- `scope.tsv` correctly classifies `xen/arch/x86/hvm/vmx/vmx.c` as `G` (reached by every HVM/PVH qube; nested virt and vPMU off by default).
- Refinement for lines `2952-4174`: a PV64 Linux stub domain (`<qube>-dm`) can also reach `get_instruction_length()` indirectly via `XEN_DMOP_inject_event` (`dm.c:302-323`) -> `vmx_inject_event()` -> `EXIT_REASON_TASK_SWITCH`; conversely, 9 functions in this chunk (`has_if_pschange_mc`, `start_vmx`, `vmx_fill_funcs`, `lbr_tsx_fixup_check`, `ler_to_fixup_check`, `vmx_alloc_vlapic_mapping`, `vmx_install_vlapic_mapping`, `vmx_invlpg_intercept`, `vmx_handle_descriptor_access`) are boot-only, dom0-creation-only, shadow/nested-only, or `vm_event`-only under Qubes defaults.

## Model record (from session transcript)
- All steps (chunk audit, caller/callee tracing, bug-class checklist, duplicate/r43/variant checks, findings write-up, ledger validation): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred).
- Source review only (no fix code written, no lab tests run, no public posts/queues created).
