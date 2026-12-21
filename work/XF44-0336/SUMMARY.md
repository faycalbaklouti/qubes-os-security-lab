# Summary for XF44-0336 (`X44-0336`)

- **Chunk**: `X44-0336` | tree `r44` | initial class `BOOT` | `xen/arch/x86/include/asm/io_apic.h:1-219` (219 lines, 5 functions)
- **Hosts / Boot IDs**:
  - `qubes-lab-aws2` (`e8ad5338-df7d-4ce8-b79d-67546ebeb636`)
  - `aws` (`<cloud-host>`, `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`)

## Counts

- **Functions reviewed**: 5
  - `clean`: 2 (`__io_apic_read`, `__io_apic_write`)
  - `lead`: 1 (`io_apic_read` — dom0-only `code-note`, clean on G-class paths)
  - `unreachable`: 0
  - `not-built`: 2 (`io_apic_write`, `io_apic_modify`)
- **Class changes**: 3 (`BOOT -> G`: `__io_apic_read`, `io_apic_read`, `__io_apic_write`; see `CLASS.md`)
- **Leads**: 1 total (0 security leads, 1 dom0-only `code-note` lead)
  - High confidence (1): `X44-0336-01` (`xen/arch/x86/include/asm/io_apic.h:152`, `code-note`, dom0-only) — `ioapic_reg_remapped(reg)` (`:140`) omits an upper bound `< 0x10 + 2 * nr_ioapic_entries[apic]`, so `io_apic_read()` routes out-of-range PV dom0 register numbers from `PHYSDEVOP_apic_read`/`write` into `iommu_read_apic_from_ire()`, causing heap OOB reads in VT-d `apic_pin_2_ir_idx` and AMD-Vi `pin_2_idx`. Overlaps tracker items `X44-0282-01`, `X44-0282-02`, `V-017-01`, and `X44-0156-03`.
- **Ledger gate**: `python3 /srv/lanes/xenwave/ledger_check.py X44-0336 LEDGER.tsv` -> `OK X44-0336 rows=5`

## Model Record (from session transcript)

- **Class check, source review, bug-class checklist, duplicate/variant search, and deliverables**: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no refusal fallback occurred).
