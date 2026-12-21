# Summary — Chunk X44-0057 (`xen/arch/x86/hvm/vmx/vmcs.c:1460-2207`)

## Counts
- Total functions: 25
- `clean`: 17
- `lead`: 1 (`vmx_domain_flush_pml_buffers`)
- `unreachable`: 6 (`vmx_domain_disable_pml`, `vmx_create_vmcs`, `vmx_destroy_vmcs`, `vmx_update_debug_state`, `vmcs_dump`, `vmx_vmcs_init`)
- `not-built`: 1 (`build_assertions`, `built=no` in `chunks/X44-0057.tsv`)

## Leads by Confidence
- **Defect: high / Trigger under Qubes defaults: low** — `LEAD X44-0057-01` (`xen/arch/x86/hvm/vmx/vmcs.c:1764`, `vmx_domain_flush_pml_buffers`): AB-BA lock inversion between `v->arch.hvm.vmx.vmcs_lock` and `hostp2m->lock` (plus unlocked `VMX_DOMAIN_PML_ENABLED` teardown check against `vmx_domain_disable_pml`). Present in `r43`, `r44`, and upstream `HEAD` (`119f9b8f47`). Triggerable by a compromised stub domain via `XEN_DMOP_track_dirty_vram` if racing with a concurrent dom0 `XEN_DOMCTL_SHADOW_OP_*` call (or debug-key `'0'` dump), or autonomously if a stubdom has `>= 2` vCPUs (`libxl_dm.c:2085` hardcodes Qubes stubdoms to 1 vCPU).

## Scope Note (`scope.tsv`) Correction
`scope.tsv` notes HVM/PVH qube reachability for `vmcs.c` (with nested virtualization and vPMU off by default), omitting that:
- PV64 stub domains reach the PML and EPTP helpers (`vmcs.c:1657–1799`, excluding dom0-only `vmx_domain_disable_pml`) via `XEN_DMOP_track_dirty_vram`.
- Driver domains with PCI passthrough (`has_arch_pdevs`) additionally execute the non-snoop cache-eviction path in `vmx_do_resume` (`vmcs.c:1886–1892`).

## Latent Non-Security Notes
- `vmx_add_msr` (`vmcs.c:1532`) and `vmx_del_msr` (`vmcs.c:1611`) compare `ent` against `end` (`start + total`) instead of `start + subend` on `VMX_MSR_GUEST`, reading `start[msr_save_count].index` from `VMX_MSR_GUEST_LOADONLY` when `msr_save_count < msr_load_count`; all call sites pass hardcoded MSR indices from disjoint sets, so no runtime collision or count underflow can occur.

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0057 LEDGER.tsv`: `OK X44-0057 rows=25`.
- `LEDGER.times`: 25 incremental entries in source order (`2026-12-21T00:55:55Z` to `2026-12-21T01:07:18Z`).

## Model Record
- Source review, bug-class audit, upstream/r43/tracker duplicate verification, variant search, and report generation: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of transcript turns, no refusal fallbacks).
- No fix code or public/submitted prose was written in this lane (internal analysis deliverables only).
