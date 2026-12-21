# Summary — XF44-0053-R (Chunk X44-0053, r44)

Target: `xen/arch/x86/hvm/vlapic.c:1-1479` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main`).

## Counts
- functions: 46
- clean: 43
- lead: 1
- unreachable: 2 (`vlapic_set_ppr` — nested VMX only; `is_vlapic_lvtpc_enabled` — vPMU only)
- not-built: 0

`ledger_check.py`: `OK X44-0053 rows=46`.

## Scope Note Check (`scope.tsv`)
- Class `G` is accurate: HVM and PVH qubes reach `vlapic.c` (`X86_EMU_LAPIC`), while PV domains and PV64 stub domains do not.
- Nested virtualization and vPMU are off by default as stated, making `vlapic_set_ppr` and `is_vlapic_lvtpc_enabled` unreachable under Qubes defaults.
- Refinement: PIC/i8259 routing helpers (`__vlapic_accept_pic_intr`, `vlapic_accept_pic_intr`, `vlapic_adjust_i8259_target`) are reached only by HVM qubes (such as `sys-net`, `sys-usb`, and HVM AppVMs), not PVH AppVMs, which lack `X86_EMU_PIC`.

## Leads by Confidence
- **High defect / High trigger under Qubes defaults:**
  - `LEAD X44-0053R-01` (`xen/arch/x86/hvm/vlapic.c:1330`, `vlapic_adjust_i8259_target`): ABBA spinlock deadlock between `d->arch.hvm.irq_lock` (held by `vioapic_write_redirent` across `vlapic_adjust_i8259_target` -> `pt_adjust_global_vcpu_target`) and `pl_time->vrtc.lock` / `pl_time->vhpet.lock` (held in `rtc.c` and `hpet.c` across `hvm_isa_irq_*` / `hvm_ioapic_deassert`), plus unlocked `vlapic_reg_write` races on `redirtbl[0]` and `i8259_target`. Unpatched in upstream Xen `119f9b8f47` and identical in `r43`. Duplicate of same-wave tracker leads `work/XV-004` (`X44-0034-01`, `X44-0050-02`, `X44-0064-04`) and `work/XF44-0050`.

## Model Record
- Source review, bug-class audit, lead analysis, and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no refusal fallback occurred).
