# Summary for XF44-0281 (`X44-0281`)

- **Chunk:** `X44-0281` | tree `r44` (Xen `4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`) | initial class `D0` | `xen/arch/x86/io_apic.c:1-1476` | 1,476 lines | 50 functions.
- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0281 LEDGER.tsv` -> `OK X44-0281 rows=50` (exit 0).

## Counts

| Metric | Count |
|---|---:|
| Total functions | 50 |
| `clean` (moved `D0` -> `G`) | 17 |
| `lead` | 0 |
| `unreachable` (18 `D0` + 15 `BOOT`) | 33 |
| `not-built` | 0 |
| Class changes (`D0` -> `G`) | 17 |

## Key Findings

- **Class corrections (`CLASS.md`):** 17 functions move from `D0` to `G`:
  - 3 functions (`gsi_2_irq`, `find_irq_entry`, `pin_2_irq`) are reachable pre-XSM from **any** unprivileged PVH, HVM, or PV64 guest via `__HYPERVISOR_domctl(XEN_DOMCTL_gsi_permission)` (`xen/common/domctl.c:538-542` -> `xen/arch/x86/domctl.c:302` before `xsm_irq_permission()` at `:309`).
  - 14 functions (`pin_list_next`, `__ioapic_read_entry`, `__ioapic_write_entry`, `__io_apic_eoi`, `modify_IO_APIC_irq`, `__mask_IO_APIC_irq`, `__unmask_IO_APIC_irq`, `__edge_IO_APIC_irq`, `__level_IO_APIC_irq`, `mask_IO_APIC_irq`, `unmask_IO_APIC_irq`, `__eoi_IO_APIC_irq`, `eoi_IO_APIC_irq`, `set_ioapic_affinity_irq`) are reachable by PV64 stub domains (`XEN_DOMCTL_bind_pt_irq`/`unbind_pt_irq`, `XSM_DM_PRIV`) and HVM/PV driver domains (`sys-net`, `sys-usb`) handling passthrough PCI legacy GSI interrupts (vIO-APIC/vPIC `hvm_dpci_eoi`, `PHYSDEVOP_eoi`, `EVTCHNOP_bind_vcpu`, `do_IRQ` ratelimit, and directed EOI under default `APIC_LVR_DIRECTED_EOI` per `xen/arch/x86/apic.c:350-361`).
- **Leads (`FINDINGS.md`):** 0 leads inside chunk `X44-0281`. All 17 G-class functions passed the full bug-class checklist (items a–l in `CHECKLIST.md`), and the 33 `D0`/`BOOT` functions showed no clear memory-safety bugs in `io_apic.c:1-1476`. Related out-of-chunk defects in callers/callees (`XF44-0005-04`/`XV-001B`, `XF44-0153-01`, `XV-015`/`X44-0144-04`, `X44-0282-01`/`02`) are cross-referenced in `FINDINGS.md`.

## Model Record (from session transcript)

- **All steps** (class check, caller tracing, bug-class audit a–l, ledger/checklist/findings/summary authoring, `ledger_check.py` validation): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), 100% of assistant turns; no refusal fallbacks occurred.
