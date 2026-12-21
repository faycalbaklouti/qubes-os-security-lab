# Summary — XF44-0064 (Chunk X44-0064)

- Chunk: `X44-0064` (`r44`, class `G`, 1,249 lines, 44 functions: `xen/arch/x86/hvm/vpic.c:1-576` and `xen/arch/x86/hvm/vpt.c:1-673`).
- Gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-0064 LEDGER.tsv` -> `OK X44-0064 rows=44`.
- Scope correction (`scope.tsv`): `scope.tsv` lists both files as reached by every HVM or PVH qube. Under Qubes defaults (`tools/libs/light/libxl_x86.c:11,16`), PVH qubes have `emulation_flags = XEN_X86_EMU_LAPIC` (`has_vpic(d) == false`), so PVH qubes never reach `vpic.c` and reach only the `PTSRC_lapic` and guest-time subset of `vpt.c`. All 7 leads require HVM qubes (or an HVM stub domain for `X44-0064-02`).

## Function Verdict Counts

| Verdict | Count | Notes |
|---|---:|---|
| Total functions | 44 | 18 in `vpic.c`, 26 in `vpt.c` |
| `clean` | 29 | 10 in `vpic.c`, 19 in `vpt.c` |
| `lead` | 9 | 2 in `vpic.c` (`vpic_ioport_read`, `vpic_reset`), 7 in `vpt.c` (`pt_irq_vector`, `pt_timer_fn`, `pt_update_irq`, `is_pt_irq`, `destroy_periodic_time`, `pt_adjust_global_vcpu_target`, `pt_resume`) covering 7 distinct defects |
| `unreachable` | 6 | 5 in `vpic.c` (`vpic_save`, `vpic_check`, `vpic_load`, `__hvm_register_PIC_save_and_restore`, `vpic_init`), 1 in `vpt.c` (`hvm_init_guest_time`); dom0-only or boot-only |
| `not-built` | 0 | All 44 functions are compiled into Qubes release `xen-syms` (`built=yes`) |

## Leads by Confidence

### High defect / High trigger under Qubes defaults

1. **`LEAD X44-0064-04`** (`xen/arch/x86/hvm/vpt.c:628`, **novel, unfixed upstream in r43/r44/4.23-unstable**): AB-BA spinlock deadlock (2-pCPU host hang / NMI watchdog panic) from any default 2-vCPU HVM qube. `vioapic_write_redirent()` (`vioapic.c:233,258`) holds `d->arch.hvm.irq_lock` while calling `vlapic_adjust_i8259_target()` -> `pt_adjust_global_vcpu_target()` -> `pl_time->vrtc.lock` (`vpt.c:628`) and `pl_time->vhpet.lock` (`vpt.c:632`), inverting `rtc_ioport_read()`/`rtc_update_irq()` (`vrtc.lock` -> `irq_lock`) and `hpet_write()` (`vhpet.lock` -> `irq_lock`).
2. **`LEAD X44-0064-03`** (`xen/arch/x86/hvm/vpt.c:80`, **previously noted in tracker Advisory 45 `0004` only as UBSan without security impact; unfixed upstream; incomplete XSA-261 fix**): Unconditional single-vCPU HVM out-of-bounds read `vpic[2].irq_base` in `pt_irq_vector()` (called from `is_pt_irq()` on `hvm_intsrc_pic` for a `PTSRC_ioapic` HPET timer on GSI `20..23`), reading byte 3 (bits 24..31) of the adjacent Xen heap pointer `d->arch.hvm.vioapic`, with a guest-observable delivery oracle in `pt_intr_post()`.
3. **`LEAD X44-0064-01`** (`xen/arch/x86/hvm/vpic.c:337`, **duplicate of tracker Advisory 45 `0001` / `XEN-KITS-PUBLIC`; unfixed upstream**): Unlocked bitfield RMW write `vpic->poll = 0` in `vpic_ioport_read()` races on byte 5 against `vpic_ioport_write()` (`special_mask_mode`/`special_fully_nested_mode`), violating `int_output` consistency and reaching `BUG_ON(irq < 0)` in `vpic_intack()` (`vpic.c:168`, host crash).

### High defect / Medium trigger under Qubes defaults

4. **`LEAD X44-0064-02`** (`xen/arch/x86/hvm/vpic.c:491`, **novel, unfixed upstream in r43/r44/4.23-unstable**): Lockless `vpic_reset()` called during `hvm_s3_suspend()` (`hvm.c:4064`, repeatedly callable by an HVM stub domain via `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE, 3/0)` without `d->arch.hvm.irq_lock` and before timer resets) races with concurrent IRQ assertions (`rtc`/`pmtimer` softirqs, passthrough `dpci` IRQs, `evtchn` callbacks). Transiently zeroes `vpic[0].is_master` (confirmed with `gcc -O2` reordering `vpic[1]` zeroing before restoring `is_master`), causing `(--vpic)` in `vpic_update_int_output()` to corrupt `d->arch.hvm.irq` and walk backwards through `struct hvm_domain`, and also desynchronizing master/slave PIC state to hit `BUG_ON(irq < 0)` at `vpic.c:168,175`. (Sibling variant outside chunk noted in `vioapic_reset()` at `vioapic.c:652-669`.)
5. **`LEAD X44-0064-05`** (`xen/arch/x86/hvm/vpt.c:571`, **novel, unfixed upstream in r43/r44/4.23-unstable**): `destroy_periodic_time()` unlocks `pt_lock(pt)` before `kill_timer()` while `pt_timer_fn()` increments `pt->pending_intr_nr++` without checking `pt->on_list`. Concurrent `pt_may_unmask_irq()` -> `pt_resume()` (no device lock) re-adds `pt` onto `tm_list` between `create_periodic_time()`'s `destroy_periodic_time()` (`vpt.c:503`) and `write_lock(&pt_migrate)` (`vpt.c:505`), causing unconditional duplicate `list_add(&pt->list, &v->arch.hvm.tm_list)` (`vpt.c:554`) -> self-loop cycle on `tm_list` -> permanent infinite loop under `tm_lock` (host hang) or cross-vCPU list splicing.

### Medium defect / Low trigger under Qubes defaults

6. **`LEAD X44-0064-06`** (`xen/arch/x86/hvm/vpt.c:364`, **novel, unfixed upstream in r43/r44/4.23-unstable; XSA-261 regression**): `pt_update_irq()` reads `earliest_pt->source` after `pt_vcpu_unlock(v)`, racing with `hpet_set_timer()` toggling `PTSRC_ioapic`/`PTSRC_isa` and passing `irq` `20..23` into `hvm_isa_irq_deassert()`/`hvm_isa_irq_assert()` (`ASSERT(isa_irq < NR_ISA_IRQS)` crash in debug builds; guest-local IRQ bitmap/count corruption only in Qubes release builds).
7. **`LEAD X44-0064-07`** (`xen/arch/x86/hvm/vpt.c:412`, **duplicate of tracker `EXP-U4-03`; partially fixed in Xen 4.23-unstable by `ad987b59ba`, still present in r43/r44**): `pt_update_irq()` re-locks `tm_list` and matches `pt == earliest_pt` without generation/state verification, allowing `pt_irq_fired()` to underflow `pending_intr_nr` (`0 -> 0xffffffff`) on a newly re-armed periodic timer or double-invoke `hpet_timer_fired()` (`ASSERT_UNREACHABLE()` in debug builds; guest-local only in Qubes release builds).

## Dom0-Only Note (Not a Security Lead)

- `vpic_check()` (`xen/arch/x86/hvm/vpic.c:446-452`, reachable only by dom0 via `XEN_DOMCTL_sethvmcontext`) does not check `s->priority_add <= 7` (4-bit field `0..15`, where `>= 8` triggers undefined shift in `ror8()` inside `vpic_get_priority()`) or verify that `s->int_output == 1` agrees with `vpic_get_highest_priority_irq(s) >= 0`.

## Model Record (from session transcript)

- Source review, ledger construction, bug-class checklist, duplicate/variant checks, and report authoring: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript `/root/.omo/agent/sessions/--srv-lanes-XF44-0064--/2026-12-21T00-54-45-252Z_01a29618-0104-7e78-9a7c-2e8a49665eef.jsonl`, no refusal fallbacks). No patches, upstream submissions, or user-facing docs were written.
