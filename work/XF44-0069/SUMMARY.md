# Summary — Chunk X44-0069 (Lane XF44-0069)

## Scope
- Chunk: `X44-0069` | tree `r44` | class `G` | 1,350 lines | 29 functions
- Files:
  - `xen/arch/x86/include/asm/hvm/vmx/vmcs.h:1-767` (5 functions)
  - `xen/arch/x86/include/asm/hvm/vmx/vmx.h:1-583` (24 functions)

## Ledger Counts
- Total functions: 29
- `clean`: 19
- `lead`: 1
- `unreachable`: 7 (`vmx_add_host_load_msr`, `pi_test_and_set_on`, `pi_get_pir`, `pi_set_sn`, `pi_clear_sn`, `vmwrite_safe`, `ept_sync_all`)
- `not-built`: 2 (`vmx_pi_hooks_assign`, `vmx_pi_hooks_deassign`, `#else` stubs for `!CONFIG_INTEL_VMX`)
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0069 LEDGER.tsv` -> `OK X44-0069 rows=29` (exit 0)

## Leads by Confidence / Rating
- **Defect high / Trigger under Qubes defaults low** (1 lead):
  - `LEAD X44-0069-01` (`xen/arch/x86/include/asm/hvm/vmx/vmx.h:476`, `vpid_sync_vcpu_gva`): Missing `v->arch.hvm.n1asid.asid != 0` check before `__invvpid(INVVPID_INDIVIDUAL_ADDR/SINGLE_CONTEXT, v->arch.hvm.n1asid.asid, gva)`. When `n1asid.asid == 0` (under non-default Xen cmdline `asid=0`, or before a vCPU's first `vmx_vmenter_helper()` in `vmx_realmode` on hosts lacking `unrestricted_guest`), hardware rejects `VPID == 0` with `VMfailValid` (error 28) and `__invvpid()` executes `BUG()` (`vmx.h:445`), crashing the host. Reachable by an unprivileged HVM or PVH guest kernel via `INVPCID` with an MMIO descriptor (e.g., vLAPIC `0xfee00000`) under `asid=0`, or via real-mode `INVLPG` when `!vmx_unrestricted_guest(v)`. Present in both `r44`, `r43`, and newest upstream `QubesOS/xen` (`119f9b8f47`). Also invalidates `n1asid.asid` instead of `nv_n2asid.asid` in nested VMX L2 mode (`nestedhvm` off by default under Qubes).

## Scope Note Verification
- `scope.tsv`'s reachability note for `vmcs.h` and `vmx.h` is accurate for Intel VMX hosts (HVM and PVH guests reach both headers; nested virtualization and vPMU are off by default). Additionally, VT-d posted interrupts (`iommu_intpost`) default to `false` under Qubes, leaving `pi_set_sn` and `pi_clear_sn` unreachable under defaults, while CPU posted interrupts (`pi_test_and_set_pir`, `pi_test_pir`, `pi_set_on`, `pi_test_and_clear_on`, `pi_test_on`, `pi_test_sn`) remain active.

## Model Record (from session transcript)
- Source review, caller/input tracing, 12-class checklist, duplicate/variant/r43 checks, and deliverable authoring (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant messages in session transcript, no refusal fallback occurred).
- No submitted patches, PRs, issues, or user-facing docs were authored (source-audit finder lane only).
