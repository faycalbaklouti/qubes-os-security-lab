# Summary for XF44-0335 (Chunk X44-0335)

- **Chunk:** `X44-0335` (`tree r44`, initial class `BOOT`, 358 lines, 22 functions)
- **Files:** `xen/arch/x86/include/asm/guest/hyperv.h:1-75`, `xen/arch/x86/include/asm/guest/hypervisor.h:1-74`, `xen/arch/x86/include/asm/guest/xen-hcall.h:1-209`
- **Upstream sync checked:** `ssh aws` `/srv/qubes-lab/repos/xen` HEAD `119f9b8f47` (all three headers are byte-identical to `r44`)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 22 |
| `clean` | 2 |
| `lead` | 0 |
| `unreachable` | 5 |
| `not-built` | 15 |
| Class changes | 3 (`2` `BOOT -> G`, `1` `BOOT -> D0`) |

## Class changes

1. `xen/arch/x86/include/asm/guest/hyperv.h:hv_scale_tsc` (26-42): `BOOT` -> `G` (inlined into `xen/arch/x86/hvm/viridian/time.c:88`; reached by every default Qubes HVM qube via `<viridian/>` and `RDMSR HV_X64_MSR_TIME_REF_COUNT` with guest-controlled `tsc` via `WRMSR MSR_IA32_TSC`). Verdict: `clean`.
2. `xen/arch/x86/include/asm/guest/hypervisor.h:hypervisor_flush_tlb` (56-60): `BOOT` -> `G` (inlined into `xen/arch/x86/smp.c:281` `flush_area_mask()`, reached by guest multi-CPU TLB flushes when `cpu_has_hypervisor` is set; skipped on bare metal and compiled as a constant `-EOPNOTSUPP` stub ignoring all arguments). Verdict: `clean`.
3. `xen/arch/x86/include/asm/guest/xen-hcall.h:xen_hypercall_shutdown` (192-196): `BOOT` -> `D0` (inlined into `xen/arch/x86/shutdown.c:126,641`, D0-class shutdown/reboot code; unreachable even from dom0 because `CONFIG_XEN_GUEST` is unset so `xen_guest == 0` prevents `reboot_type == BOOT_XEN`). Verdict: `unreachable`.

## Leads

- None (`0` security leads, `0` code-notes). Full bug-class review (items a-l) is in `CHECKLIST.md` and `FINDINGS.md`.

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0335 LEDGER.tsv`: `OK X44-0335 rows=22` (exit 0)
- `LEDGER.times`: 22 rows, appended per function in source order.

## Model record (from session transcript)

- **Model observed in transcript:** ai-gateway/gemini/gemini-4-neon (15 assistant turns) (reasoning level: `xhigh`; no refusal fallback occurred).
- **Per-step attribution:**
  - Source reading, caller/config/upstream tracing, and class verification: `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
  - Bug-class audit (items a-l) and XSA-466/469 verification: `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
  - Internal lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
  - Patches / public prose / lab tests: none (source-review-only lane).
