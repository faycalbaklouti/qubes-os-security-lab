# Summary — X44-0058 (`xen/arch/x86/hvm/vmx/vmx.c:1-1475`)

## Counts
- Total functions: 47
- `clean`: 22
- `lead`: 2
- `unreachable`: 20
- `not-built`: 3 (`domain_exit_uc_mode`, `set_uc_mode`, `shadow_handle_cd` — compiled out because `# CONFIG_SHADOW_PAGING is not set`)

Ledger validation: `python3 /srv/lanes/xenwave/ledger_check.py X44-0058 LEDGER.tsv` -> `OK X44-0058 rows=47` (exit 0); `LEDGER.times` has 47 incremental UTC entries (`2026-12-21T00:53:27Z` to `2026-12-21T01:02:00Z`).

## Leads by confidence
1. **High defect / Low trigger under Qubes defaults** — `X44-0058-01` (`xen/arch/x86/hvm/vmx/vmx.c:121`, `vmx_vcpu_block`): Double insertion of `v->arch.hvm.vmx.pi_blocking.list` into `per_cpu(vmx_pi_blocking, v->processor).list` via two early-failing `SCHEDOP_poll` (or `SCHEDOP_poll` + `SCHEDOP_block`) subcalls in one `HYPERVISOR_multicall`, bypassing debug-only `ASSERT(old_lock == NULL)` and corrupting the per-CPU blocking list into a self-loop / dangling poisoned pointer (host crash/hard lockup in hard IRQ context or xenheap `struct vcpu` UAF write). Present in `r43`, `r44`, and upstream Xen `dev-qubes` HEAD (`119f9b8f47`). Requires `iommu=intpost` (off by default in Xen and Qubes) plus an HVM/PVH domain with a passed-through PCI device.
2. **Medium defect / Low trigger under Qubes defaults** — `X44-0058-02` (`xen/arch/x86/hvm/vmx/vmx.c:184`, `vmx_pi_unblock_vcpu`): Lockless read of `v->arch.hvm.vmx.pi_blocking.lock` followed by acquiring that lock and checking only `!= NULL` instead of `== pi_blocking_list_lock` (guarded only by debug-only `ASSERT` at line 186). When racing with `vmx_pi_desc_fixup()` migrating the blocked vCPU from `old_cpu` to `new_cpu` during dom0 live CPU offline (`CPU_DEAD`), `vmx_pi_unblock_vcpu` calls `list_del` on `new_cpu`'s list without holding `new_lock`. Present in `r43`, `r44`, and upstream Xen `dev-qubes` HEAD (`119f9b8f47`). Requires both `iommu=intpost` (off by default) and dom0-initiated live CPU offline.

## `scope.tsv` reachability assessment
`scope.tsv` classifies `xen/arch/x86/hvm/vmx/vmx.c` as class `G` ("HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"). Class `G` is accurate overall, with three refinements for lines 1-1475:
- `vmx.c` is Intel VMX-only (not SVM), and a PV64 stub domain can additionally reach `vmx_pi_update_irte` via `XEN_DOMCTL_bind_pt_irq`/`unbind_pt_irq` targeting its HVM domain when `iommu=intpost` is enabled.
- All nine VT-d posted-interrupt functions in this chunk (`vmx_vcpu_block`, `vmx_pi_switch_from`, `vmx_pi_switch_to`, `vmx_pi_unblock_vcpu`, `vmx_pi_do_resume`, `vmx_pi_desc_fixup`, `vmx_pi_hooks_assign`, `vmx_pi_hooks_deassign`, `vmx_pi_update_irte`) are gated off under Qubes defaults because `iommu_intpost` defaults to `false` (`xen/drivers/passthrough/x86/iommu.c:58`) and neither `xen/.config` nor `qubes-anaconda/qubesos.conf` passes `iommu=intpost`.
- `domain_exit_uc_mode`, `set_uc_mode`, and `shadow_handle_cd` are not compiled in Qubes (`# CONFIG_SHADOW_PAGING is not set`), and `vmx_init_ipt`'s body is compiled out (`# CONFIG_VMTRACE is not set`).

## Model record
- Source review, ledger authoring, bug-class checklist, duplicate/variant analysis, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, verified from session transcript `2026-12-21T00-49-04-727Z_01a29612-ced7-74f1-9aa5-c11a1bc26cb5.jsonl`; no refusal fallbacks occurred).
- Source review only: no fix code, no patches, no lab tests, no PoC/exploit code, no subagents, no GitHub/mail/Matrix actions.
