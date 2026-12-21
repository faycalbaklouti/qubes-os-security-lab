# Summary — XF44-0067 (Chunk X44-0067)

Chunk: `X44-0067` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main`) | class `G` | 1468 lines | 76 functions across:
- `xen/arch/x86/include/asm/hvm/emulate.h:1-163`
- `xen/arch/x86/include/asm/hvm/hvm.h:1-995`
- `xen/arch/x86/include/asm/hvm/nestedhvm.h:1-89`
- `xen/arch/x86/include/asm/hvm/save.h:1-149`
- `xen/arch/x86/include/asm/hvm/svm.h:1-72`

## Counts
- Total functions: 76
- `clean`: 27
- `lead`: 2
- `unreachable`: 24
- `not-built`: 23

`ledger_check.py X44-0067 LEDGER.tsv`: `OK X44-0067 rows=76`.

## Leads by confidence
1. **High defect / Low trigger under Qubes defaults** — `X44-0067-01` (`xen/arch/x86/include/asm/hvm/hvm.h:736`, `altp2m_vcpu_emulate_ve`): uses `alternative_vcall` discarding `bool` return from `vmx_vcpu_emulate_ve()` and unconditionally returns `true`, causing `hvm_hap_nested_page_fault()` (`hvm.c:1971`) to skip `p2m_mem_access_check()` even when `#VE` was not injected (`!veinfo_pg` or guest-controlled `veinfo->semaphore != 0`). Present in `r43`, `r44`, and upstream `dev-qubes` (`119f9b8f47`). Requires dom0-enabled `altp2m` (off by default in Qubes) and `!cpu_has_vmx_virt_exceptions`.
2. **Medium defect / Low trigger under Qubes defaults** — `X44-0067-02` (`xen/arch/x86/include/asm/hvm/hvm.h:839`, `hvm_pi_update_irte`): invokes `alternative_call(hvm_funcs.pi_update_irte, ...)` without checking for NULL, while AMD SVM leaves `.pi_update_irte` NULL (patched to `ud2a` by `apply_alt_calls()`) and neither AMD IOMMU nor SVM clears `iommu_intpost`. Present in `r43`, `r44`, and upstream `dev-qubes` (`119f9b8f47`). Triggers `#UD` hypervisor crash on `XEN_DOMCTL_bind_pt_irq` (dom0 or stub domain) on AMD hosts if booted with non-default `iommu=intpost`.

## `scope.tsv` reachability check
- `xen/arch/x86/include/asm/hvm/save.h` is tagged class `G` with the HVM/PVH emulation note, but its sole function `hvm_load_instance` (and `hvm_load`) is only reachable via dom0-only `XEN_DOMCTL_sethvmcontext` under dummy XSM (`CONFIG_MEM_SHARING` is disabled).
- In `hvm.h` and `nestedhvm.h`, monitor/vmtrace/domctl/boot helpers (`hvm_has_set_descriptor_access_exiting`, `hvm_enable_msr_interception`, `hvm_domain_creation_finished`, `hvm_cpuid_policy_changed`, `hvm_cpu_up`, `hvm_cpu_down`, `hvm_is_singlestep_supported`, `hvm_hap_supported`, `hvm_nested_virt_supported`, `hvm_vmtrace_*`) are dom0- or boot-only, and `nhvm_*` / `vvmcx_valid` / `altp2m_vcpu_update_*` are gated behind dom0-configured features off by default in Qubes.

## Model record
- Source audit, caller tracing, bug-class checklist, duplicate/variant checks, and report drafting: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; verified from session transcript, no fallback models used).
- No fix code or public submission prose was written (source-review lane only).
