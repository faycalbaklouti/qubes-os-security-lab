# Summary — Lane XF44-0145 (Chunk X44-0145)

## Chunk Scope & Verdict Counts
- **Chunk:** `X44-0145` | tree `r44` (Xen 4.22.0 + Qubes `main` patch queue) | class `G` (`G08 passthrough and IOMMU`)
- **Range:** `xen/arch/x86/irq.c:1497-2975` (`1,479` lines, `25` functions)
- **Ledger gate:** `OK X44-0145 rows=25` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0145 LEDGER.tsv`)

| Metric | Count |
|---|---:|
| Total functions | 25 |
| `clean` | 17 |
| `lead` | 4 |
| `unreachable` | 4 |
| `not-built` | 0 |

Unreachable functions (`4`): `dump_irqs` (serial/dom0 `XEN_SYSCTL_debug_keys` keyhandler `'i'`), `setup_dump_irqs` (boot `__initcall`), `fixup_irqs`, and `fixup_eoi` (physical CPU offline helpers called only from `__cpu_disable`).

## `scope.tsv` Reachability Note Check
- `scope.tsv` records class `G` with note: `"PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"`.
- Class `G` is accurate: functions in this chunk are reached by PV64 device-model stub domains (`PHYSDEVOP_map_pirq`, `PHYSDEVOP_unmap_pirq`, `PHYSDEVOP_eoi`, `PHYSDEVOP_irq_status_query`, `PHYSDEVOP_get_free_pirq`, `PHYSDEVOP_IRQ_UNMASK_NOTIFY`, `XEN_DOMCTL_bind_pt_irq`, `XEN_DOMCTL_unbind_pt_irq`, `XEN_DMOP_inject_msi`), by HVM/PVH passthrough qubes (`hvm_dpci_msi_eoi` / `hvm_pirq_eoi` on virtual EOI, and `EVTCHNOP_bind_pirq` / `EVTCHNOP_close`), and by hardware device interrupts (`do_IRQ` -> `do_IRQ_guest`).
- Where `scope.tsv`'s note is inaccurate for `xen/arch/x86/irq.c`:
  1. IOMMU DMA page-table mappings and IOMMU DMA fault handlers do not live in `xen/arch/x86/irq.c` (they live under `xen/drivers/passthrough/`).
  2. Guest MSI-X table MMIO writes live in `xen/arch/x86/hvm/vmsi.c` and do not enter `xen/arch/x86/irq.c:1497-2975` (`vpci_msi_disable` in `vmsi.c` calls `unmap_domain_pirq` only when `has_vpci(d)` is enabled, which is off for domUs).
  3. The note omits direct `EVTCHNOP_bind_pirq` / `EVTCHNOP_close` and `PHYSDEVOP_IRQ_UNMASK_NOTIFY` hypercalls from PV64 stub domains and `EVTCHNOP_bind_pirq` from HVM/PVH qubes (not yet gated on `has_pirq(d)` in `r44`/`r43`; gated later in 4.23-unstable commit `e4956d5e6b`).

## Leads by Confidence

| Lead ID | Location | Function | Defect Rating | Trigger Under Qubes Defaults | Duplicate / Overlap Status |
|---|---|---|---|---|---|
| `X44-0145-03` | `xen/arch/x86/irq.c:2452` | `unmap_domain_pirq` | `high` | `high` | New (present in `r43`, `r44`, and 4.23-unstable `119f9b8f47a2`) |
| `X44-0145-04` | `xen/arch/x86/irq.c:2931` | `allocate_pirq` | `high` | `high` | Overlaps `EXP-U39-03` for `entry_nr = 0` `ZERO_BLOCK_PTR` `#GP` crash (not yet submitted upstream); adds new `(pirq + 1)->arch.irq` overwrite -> orphaned bound IRQ -> `struct domain` UAF consequence |
| `X44-0145-02` | `xen/arch/x86/irq.c:2367` | `map_domain_pirq` | `high` | `medium` | New (incomplete cleanup right below `XSA-458` in `r43`, `r44`, and 4.23-unstable `119f9b8f47a2`) |
| `X44-0145-01` | `xen/arch/x86/irq.c:1797` | `__pirq_guest_unbind` | `high` | `low` | New (present in `r43`, `r44`, and 4.23-unstable `119f9b8f47a2`; requires shared `ACKTYPE_EOI` IRQ) |

## Artifacts & Submissions
- Source review only (`proof-for-publish/`: none; `JUDGE-QUEUE` items: none).
- Deliverables written to `/srv/qubes-lab/runs/completion-20261212/XF44-0145/` on `aws`: `LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`.

## Models Used (from session transcript)
- Finding & per-function ledger audit (functions 1-15 and initial analysis of 16-17): `ai-gateway/gemini/gemini-4-neon` (43 assistant turns in transcript; also ran `attempt-1` before session resume).
- Retry/refusal-fallback completion of ledger audit (functions 16-25), bug-class checklist (`CHECKLIST.md`), duplicate/variant/r43 analysis (`FINDINGS.md`), and summary (`SUMMARY.md`): `ai-gateway/gemini/gemini-4-carbon`.
