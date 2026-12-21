# Summary: XF44-0034 (Chunk X44-0034)

- **Chunk**: `X44-0034` (`r44`, class `G`, `xen/arch/x86/hvm/hpet.c:1-789`, 789 lines, 19 functions, all `built=yes`)
- **Comparison tree (`r43`)**: `xen/arch/x86/hvm/hpet.c` is byte-identical (`031b940b095a46d955ded4eabef411d7af419c20e4c2b22519c79a82e31962cb`) between `r44` and `r43`, and identical to upstream `dev-qubes` HEAD (`119f9b8f47`).
- **Scope note correction**: `scope.tsv` states "reached by every HVM or PVH qube". Under Qubes/libxl defaults (`libxl_x86.c:10-17`), `XEN_X86_EMU_HPET` (`has_vhpet(d)`) is enabled only for HVM qubes (including default PCI driver domains `sys-net` and `sys-usb`, and HVM standalones) and not for PVH AppVMs (`XEN_X86_EMU_LAPIC` only). An HVM qube's PV stub domain can also invoke `hpet_reset()` on its target domain via `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE, 3)`.

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 19 |
| `clean` | 14 |
| `lead` | 3 (`hpet_timer_fired`, `hpet_set_timer`, `hpet_write`) |
| `unreachable` | 2 (`hpet_load` [dom0-only `XSM_PRIV`], `__hvm_register_HPET_save_and_restore` [boot `__init`]) |
| `not-built` | 0 |

`ledger_check.py X44-0034 LEDGER.tsv`: `OK X44-0034 rows=19`.

## Leads by Confidence

6 leads across the 3 `lead` functions (1 high-priority Qubes release-build host DoS deadlock, 4 new lower/debug/guest-local/hardening defects, and 1 duplicate of prior audit `EXP-U4-03`):

### High defect / High trigger under Qubes defaults (release builds)
1. **X44-0034-01** (`xen/arch/x86/hvm/hpet.c:431`) — **AB-BA deadlock (`vhpet.lock` vs `d->arch.hvm.irq_lock`)**: `hpet_write()` (`HPET_STATUS`) calls `hvm_ioapic_deassert()` (`spin_lock(&d->arch.hvm.irq_lock)`) while holding `write_lock(&h->lock)` (`vhpet.lock`), whereas `vioapic_write_redirent()` (`vioapic.c:233,258`) for `gsi == 0` calls `vlapic_adjust_i8259_target()` -> `pt_adjust_global_vcpu_target()` (`vpt.c:632`, `write_lock(&pl_time->vhpet.lock)`) while holding `spin_lock(&d->arch.hvm.irq_lock)`. Triggerable by any default 2-vCPU HVM qube (`sys-net`, `sys-usb`) on release Qubes Xen (`CONFIG_DEBUG=n`); permanently wedges host pCPUs / hangs or watchdog-panics the host. Sibling variant also noted in `xen/arch/x86/hvm/rtc.c` (`vrtc.lock` vs `irq_lock`).

### High defect / Medium trigger under Qubes defaults
2. **X44-0034-02** (`xen/arch/x86/hvm/hpet.c:287`) — **Unsynchronized `h->pt[tn].source` mutation race (incomplete XSA-261 fix)**: `hpet_set_timer()` mutates `h->pt[tn].source` between `PTSRC_ioapic` and `PTSRC_isa` without synchronizing against `pt_update_irq()` (`vpt.c:362-364`), which reads `earliest_pt->source` unlocked after latching `irq` (`20..23`). Hits `ASSERT(isa_irq < NR_ISA_IRQS)` in `irq.c:212,234` and `vpic.c:519,537` on debug builds; on Qubes release builds (`CONFIG_DEBUG=n`), causes guest-local `isa_irq.i` / `gsi_assert_count` / `vpic` corruption (no host OOB corruption because `isa_irq.i` is 64-bit, `vpic` uses `!!(irq & 8)`, and `vpt.c:378` guards `vpic[irq >> 3]` with `platform_legacy_irq(irq)`).

### High defect / Low trigger under Qubes defaults (`CONFIG_DEBUG=y` only for host crash)
3. **X44-0034-03** (`xen/arch/x86/hvm/hpet.c:313`) — **Single-vCPU `HPET_CFG_LEGACY` + `HPET_TN_LEVEL` hits `ASSERT_UNREACHABLE()` in `create_periodic_time()` (`vpt.c:499`)**: deterministic 2-write host panic on `CONFIG_DEBUG=y` Xen builds; silently drops the timer on Qubes release builds (`CONFIG_DEBUG=n`).
4. **X44-0034-05** (`xen/arch/x86/hvm/hpet.c:220`) — **2-vCPU race in `hpet_timer_fired()` hits `ASSERT_UNREACHABLE()`** — **duplicate of `EXP-U4-03` / `proofs/xenproject__xen__hpet-isr-race/README.md` (`xen-devel` `2026-12/msg00936`)**. Crashes `CONFIG_DEBUG=y` builds; leaks `gsi_assert_count` on release builds.

### Medium defect / Low trigger under Qubes defaults
5. **X44-0034-04** (`xen/arch/x86/hvm/hpet.c:431`) — **`HPET_STATUS` deasserts current `timer_int_route(h, i)` instead of asserted GSI**: changing `HPET_TN_ROUTE` or enabling `HPET_CFG_LEGACY` (relaxed by `fb0e37df71`) before clearing `HPET_STATUS` leaks `gsi_assert_count[20..23]` and underflows `gsi_assert_count[0..31]` (`u8`), confined to guest-local virtual IRQ state (`31 < 48`).
6. **X44-0034-06** (`xen/arch/x86/hvm/hpet.c:425`) — **Missing `array_index_nospec()` on guest bit index `i` (`0..63`) in `HPET_STATUS`**: inconsistent with the other 6 hardened `h->hpet.timers[]` sites (`73e1fb1aec`), though speculative impact is strongly limited by `active == 0` for `i >= 3` and `CONFIG_SPECULATIVE_HARDEN_LOCK=y` inside `hvm_ioapic_deassert()`.

## Non-Security / Dom0-Only Observations
- `hpet_load()` (`hpet.c:648-704`, dom0-only `XSM_PRIV`): has no `check` handler (`NULL` at line 706), does not validate restored `capability`/`period`/`isr` or stop running timers when `HPET_CFG_ENABLE == 0` is loaded, and `hpet_set_timer()` calls `pit_stop_channel0_irq()` (`emul-i8254.c:404`) which checks `has_vpit(current->domain)` (dom0) instead of target domain `d`.

## Model Record (from transcript)
- **Source review, function ledger, bug-class checklist, duplicate/variant analysis, and findings write-up**: `ai-gateway/gemini/gemini-4-neon` (xhigh reasoning; 100% of assistant turns in session transcript; no refusal fallbacks; no fix code or external submission prose written).
