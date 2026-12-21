# Summary — XF44-0270 (`X44-0270`)

## Chunk

- **Chunk ID:** `X44-0270` (`r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue `9b0525df4bcc`, class `G`, priority `G02 HVM emulation`)
- **File:** `xen/arch/x86/cpu/mcheck/mce_intel.c:1-1050` (1,050 lines, 39 built functions, 0 Qubes patches, 0 historical XSAs)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 39 |
| `clean` | 0 |
| `lead` | 2 (`vmce_intel_wrmsr`, `vmce_intel_rdmsr` — 1 defect lead) |
| `unreachable` | 37 |
| `not-built` | 0 |
| Defect leads (`FINDINGS.md`) | 1 (`X44-0270-01`) |

Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0270 LEDGER.tsv` -> `OK X44-0270 rows=39`.

## Leads by confidence

- **Medium defect / low trigger under Qubes defaults:**
  - **`X44-0270-01`** (`xen/arch/x86/cpu/mcheck/mce_intel.c:1010`, also `1042`) — Missing `array_index_nospec(bank, GUEST_MC_BANK_NUM)` on guest-controlled `bank = msr - MSR_IA32_MC0_CTL2` indexing `v->arch.vmce.bank[bank].mci_ctl2` in `vmce_intel_wrmsr()` (arbitrary 64-bit guest `val` speculative out-of-bounds store) and `vmce_intel_rdmsr()` (speculative out-of-bounds read), after `spin_lock(&cur->arch.vmce.lock)` and gated by `mce_vendor_bank_msr()` (`mce.h:143`) without `evaluate_nospec()`. Present identically in `r43` (Xen 4.19.6-9) and upstream `dev-qubes` (4.23-unstable). Sibling to `XF44-0026` (`LEAD X44-0026-01` in `vmce.c` for `0x400..0x47f`).

## Scope note check

`scope.tsv` class `G` is accurate: `vmce_intel_wrmsr()` (`1006-1017`) and `vmce_intel_rdmsr()` (`1019-1049`) are guest-reachable from HVM, PVH, driver-domain, and PV64 stub-domain `RDMSR`/`WRMSR`. The remaining 37 functions (`59-1003`) are unreachable from untrusted domains (host boot/AP bringup/S3 resume, physical CPU hotplug, direct-APIC thermal/CMCI hardware interrupts, and hardware `#MC` or dom0-only `do_mca` handlers). Note that `scope.tsv`'s shared note text also mentions `vmce_amd_rdmsr()/vmce_amd_wrmsr()`, which reside in `mce_amd.c`.

## Model record

- **All steps (sequential source audit, caller tracing, 12-class checklist, duplicate/variant checks, findings and summary notes):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), verified from session transcript (`100%` of assistant turns, no refusal fallback). No patches, PRs, issues, or user-facing docs were written.
