# Summary - XF43-0107

- **Chunk:** `X43-0107` | tree `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9) | original class `BOOT`
- **Files:** `xen/arch/x86/genapic/delivery.c:1-50` (6 functions), `xen/arch/x86/genapic/probe.c:1-78` (3 functions) — 128 lines, 9 functions total (all `built=yes`, 0 Qubes patches, 0 XSAs in `xsa-history.tsv`)

## Counts

- **Functions reviewed:** 9
- **Verdicts:**
  - `clean`: 4 (`vector_allocation_cpumask_flat`, `cpu_mask_to_apicid_flat`, `vector_allocation_cpumask_phys`, `cpu_mask_to_apicid_phys`)
  - `unreachable`: 5 (`init_apic_ldr_flat`, `init_apic_ldr_phys`, `generic_bigsmp_probe`, `genapic_apic_force`, `generic_apic_probe`)
  - `lead`: 0
  - `not-built`: 0
- **Class changes:** 4 (`BOOT -> G` for `vector_allocation_cpumask_flat`, `cpu_mask_to_apicid_flat`, `vector_allocation_cpumask_phys`, and `cpu_mask_to_apicid_phys`, reached via `struct genapic` from `irq.c` and `msi.c` under `PHYSDEVOP_map_pirq`, `EVTCHNOP_bind_vcpu`, `XEN_DOMCTL_bind_pt_irq`, and vCPU migration; 5 functions stay `BOOT`)
- **Leads:** 0 (high: 0, medium: 0, low: 0)
- **Ledger check:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0107 LEDGER.tsv` -> `OK X43-0107 rows=9`

## Model Record (from session transcript)

- Source review, class check, bug-class pass, ledger and lane documentation: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), 100% of assistant turns (no refusal fallback).
