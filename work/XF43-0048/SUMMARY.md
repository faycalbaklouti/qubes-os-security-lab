# Summary — Lane XF43-0048 (Chunk `X43-0048`)

- **Chunk:** `X43-0048` | tree `r43` | class `G` (`G08 passthrough and IOMMU`) | `xen/arch/x86/include/asm/irq.h:1-235` (235 lines, 1 C function + macros, constants, and struct definitions)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0048 LEDGER.tsv` -> `OK X43-0048 rows=1`

## Function Counts

| Category | Count | Details |
|---|---:|---|
| Total functions | 1 | `arch_move_irqs` (`xen/arch/x86/include/asm/irq.h:228-228`) |
| `clean` | 1 | `arch_move_irqs` (intentional empty `static inline` stub on x86; PV/evtchn PIRQ affinity migration runs in `evtchn_move_pirqs` and HVM passthrough PIRQ migration in `hvm_migrate_pirqs`) |
| `lead` | 0 | (none on the C function; 1 lead found in the chunk's `domain_irq_to_pirq` macro at `asm/irq.h:211-214`) |
| `unreachable` | 0 | — |
| `not-built` | 0 | — |

- **Total leads in `FINDINGS.md`:** 1 (`X43-0048-01`, on macro `domain_irq_to_pirq` at `xen/arch/x86/include/asm/irq.h:211`)

## Leads by Confidence

| Lead ID | Location | Defect | Trigger under Qubes defaults | Summary | Duplicate / Sibling Status |
|---|---|---|---|---|---|
| `X43-0048-01` | `xen/arch/x86/include/asm/irq.h:211` | `high` | `high` | `domain_irq_to_pirq(d, irq)` returns `0` on lookup miss while `allocate_pirq()`, `map_domain_pirq()`, `unmap_domain_pirq()`, and `pt_irq_create_bind()` accept `pirq == 0` (`pirq < 0`) and negate `-pirq` (`-0 == 0`) on forced unbind, allowing a PV64 stub domain to alias two PIRQs (`0` and `P > 0`) onto one physical IRQ and trigger a fatal Xen ring-0 NULL pointer dereference in `clear_domain_irq_pirq()` (`radix_tree_replace_slot(NULL, ...)`) or `do_IRQ_guest()`. | Unfixed in `r43`, `r44`, and newest upstream Xen (`119f9b8f47`). Sibling `r44` lead `X44-0146-01` (`work/XF44-0146/FINDINGS.md`, verified in `work/XV-016/VERIFY.md:49-53`) and calibration note `C-0001-03`; not in `advisories/` or `docs/submissions.md`. |

## `scope.tsv` Reachability Check

`scope.tsv` marks `xen/arch/x86/include/asm/irq.h` as class `G` with the note: *"PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"*.
- Class `G` is accurate, and the passthrough / stub-domain / device-interrupt description matches the compiled uses of the macros in `asm/irq.h` (`domain_pirq_to_irq`, `domain_irq_to_pirq`, `domain_pirq_to_emuirq`, `domain_emuirq_to_pirq`, `pirq_dpci`, `dpci_pirq`).
- Two refinements from the code:
  1. The sole compiled `static inline` function in `asm/irq.h` (`arch_move_irqs` at line 228, inlined into `vcpu_move_irqs` in `xen/common/sched/core.c:636`) is reached by **every** guest domain (including ordinary PVH AppVMs without PCI passthrough) whenever a vCPU migrates across pCPUs (`sched_context_switch` at `core.c:2392`, `sched_move_irqs` at `core.c:645`).
  2. Even an HVM qube without PCI passthrough has a PV64 Linux stub domain that passes `xsm_map_domain_pirq(XSM_DM_PRIV, d)` and `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` on its target HVM domain (`physdev.c:108,141`), and any HVM/PV guest can reach `domain_pirq_to_irq` / `domain_pirq_to_emuirq` via `PHYSDEVOP_eoi` and `PHYSDEVOP_irq_status_query` (gated on `has_pirq(currd)` for HVM in `hvm_physdev_op` at `hvm/hypercall.c:79`, which is off by default in `libxl_x86.c:12-13`).

## Non-Security / Cleared Observations

- `map_domain_emuirq_pirq()` / `unmap_domain_pirq_emuirq()` (`xen/arch/x86/irq.c:2807,2823,2876`) skip inserting/deleting into `d->arch.hvm.emuirq_pirq` for `IRQ_PT (-2)` (`asm/irq.h:223`), but not for `IRQ_MSI_EMU (-3)` (`asm/irq.h:224`, passed by `hvm_inject_msi()` at `xen/arch/x86/hvm/irq.c:398` when `vector == 0`). Inserting `(unsigned long)-3` (`0xfffffffffffffffdUL`) allocates an 11-level path in `d->arch.hvm.emuirq_pirq` (safely bounded in `xen/common/radix-tree.c` and freed on domain destroy) and rejects mapping a second `IRQ_MSI_EMU` PIRQ on the same domain; no memory corruption or host crash occurs.
- `platform_legacy_irq(irq)` (`asm/irq.h:111`, `((irq) < 16)`) has no `>= 0` guard before `IO_APIC_IRQ(irq)` (`asm/irq.h:17-19`) evaluates `1 << (irq)`, but every caller in `r43` either passes an unsigned type or bounds-checks `irq >= 0` first.
- `XSA-453` (`197ecd838a2a`) added the non-speculation-safe warning on `lock_vector_lock()` / `unlock_vector_lock()` (`asm/irq.h:193-195`); verified its sole caller is AP bringup (`start_secondary()` in `xen/arch/x86/smpboot.c:414,417`).

## Model Record (from session transcript)

- **Finding, source reading, function ledger (`LEDGER.tsv` / `LEDGER.times`), caller/input tracing, 12-class checklist (`CHECKLIST.md`), duplicate search, `r44` comparison, `xenidx.py` variant search, and Qubes OS defaults verification:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, transcript assistant turns 14–144).
- **Report drafting (`FINDINGS.md`, `SUMMARY.md`), final `ledger_check.py` gate run, `STATUS`, and remote sync (retry fallback after `gemini-4-neon` failure):** `ai-gateway/gemini/gemini-4-carbon` (transcript assistant turns 149+).
