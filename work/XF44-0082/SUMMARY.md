# Summary — XF44-0082 (Chunk X44-0082)

- **Chunk:** `X44-0082` | tree `r44` | class `G` | `xen/include/public/arch-x86/hvm/save.h:1-645`
- **Model used:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) for all steps (source review, caller/XSM tracing, struct layout check, checklist, and report writing; no refusal fallback occurred).

## Function Counts

| Metric | Count |
|---|---:|
| Total functions | 2 |
| clean | 0 |
| lead | 0 |
| unreachable | 2 |
| not-built | 0 |

## Leads by Confidence

- None (0 leads).

## Scope Note Correction

`scope.tsv` marks `xen/include/public/arch-x86/hvm/save.h` as class `G` because guest-reachable HVM emulation compile units include this header for its runtime device struct definitions (`hvm_hw_vpic`, `vioapic_redir_entry`, `hvm_hw_lapic`, `hvm_hw_pit`, `hvm_hw_rtc`, `hvm_hw_pmtimer`, `hvm_hw_pci_irqs`, `hvm_hw_isa_irqs`, `hvm_hw_pci_link`). However, both compiled functions in the header (`_hvm_hw_fix_cpu` and `__HVM_SAVE_FIX_COMPAT_CPU`) are only reached via `XEN_DOMCTL_sethvmcontext` (`xen/arch/x86/domctl.c:477`), which requires `xsm_domctl(XSM_PRIV)` (`xen/common/domctl.c:550`, dom0-only under Qubes defaults where `CONFIG_XSM` is disabled). `hvm_copy_context_and_params()` is compiled out (`CONFIG_MEM_SHARING` is disabled).

## Notable Non-Security / Dom0-Only Observations

- `struct hvm_msr` (`save.h:617-624`) has 4 bytes of unnamed padding at offsets 4..7 on x86_64 (and 32-bit/64-bit ABI mismatch: `offsetof(msr)` 4 vs 8); `hvm_save_cpu_msrs()` leaves those 4 bytes uninitialized when copying to dom0 (already recorded as a dom0-only bug in `XF44-0035/CHECKLIST.md`).
- `struct hvm_hw_lapic` (`save.h:392-398`) has 4 bytes of unnamed trailing padding on x86_64 (`sizeof` 32 vs 28 on 32-bit x86), violating the 8-byte-multiple rule in `public/hvm/save.h:15-18` (zero-initialized in `vlapic.hw`, dom0-only).
- `r43` and `r44` copies of `xen/include/public/arch-x86/hvm/save.h` are byte-identical.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0082 LEDGER.tsv`: `OK X44-0082 rows=2`
- `LEDGER.times` records incremental per-function timestamps for `_hvm_hw_fix_cpu` and `__HVM_SAVE_FIX_COMPAT_CPU`.
