# Summary: Chunk X44-0181 (`XF44-0181`)

Chunk: `X44-0181` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | Class: `G` (`G10 other guest-reachable core code`) | 406 lines across:
- `xen/arch/x86/include/asm/system.h:1-259`
- `xen/arch/x86/include/asm/time.h:1-98`
- `xen/arch/x86/include/asm/tsc.h:1-49`

## Counts
- Functions reviewed (`LEDGER.tsv`): 13
- `clean`: 13
- `lead` (function rows): 0 (2 macro-level defects recorded in `FINDINGS.md` inside `system.h:1-259`)
- `unreachable`: 0
- `not-built`: 0
- Total leads in `FINDINGS.md`: 2 (`X44-0181-01`, `X44-0181-02`)
- Ledger gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-0181 LEDGER.tsv` -> `OK X44-0181 rows=13` (`LEDGER.times` records 13 incremental UTC timestamps in source order)

## Leads by Confidence

### Medium defect / Low trigger under Qubes defaults (2 leads)
1. `X44-0181-01` — `xen/arch/x86/include/asm/system.h:238` (`local_irq_restore()`): omits the `"memory"` clobber (accidentally dropped in commit `e5fc6434d710`), allowing GCC `-O2` to sink critical-section stores past `popfq` or reuse pre-`popfq` loads after interrupts are re-enabled. Present identically in `r43` (`system.h:245-254`) and upstream `dev-qubes` (`119f9b8f47`). Trigger rated `low` because disassembly of the shipped Fedora 41 GCC 14.3.1 `build-r44/xen/xen-syms` binary showed stores staying before `popfq` at the inspected guest-reachable call sites.
2. `X44-0181-02` — `xen/arch/x86/include/asm/system.h:217` (`smp_mb__before_atomic()` / `smp_mb__after_atomic()`): defined as `do { } while (0)` instead of `barrier()`, even though Xen's x86 `atomic_add`, `atomic_sub`, `atomic_inc`, `atomic_dec`, and `atomic_and` (`asm/atomic.h`) omit `"memory"` clobbers. Present identically in `r43` (`system.h:224-225`) and upstream `dev-qubes` (`119f9b8f47`). Trigger rated `low` because the only two callers in `r44` (`sched/core.c:1427` `vcpu_block` after `set_bit`, and `rcupdate.c:203` `rcu_barrier_action` after external calls/`asm volatile`) are currently masked.

## Scope Reachability Check (`scope.tsv`)
- `xen/arch/x86/include/asm/system.h` (`G`): accurate. Cache-flush inlines (`wbinvd`, `wbnoinvd`, `clflush`, `clflushopt`, `clwb`) are reachable from PCI passthrough driver domains (`cache_flush_permitted(d)` / IOMMU + passthrough caps); atomic and IRQ helpers (`__xchg`, `__cmpxchg`, `cmpxchg_local_`, `__xadd`, `local_irq_is_enabled`, `local_irq_restore`, `smp_mb__*_atomic`) are reachable from all domain types (HVM, PVH, PV64 stub domains, driver domains).
- `xen/arch/x86/include/asm/time.h` (`G`): partially conditional. The single inline function `get_cycles()` has one `G` compile-unit caller (`xen/drivers/char/console.c:989`, `printk_start_of_line`), which executes `get_cycles()` only when `opt_con_timestamp_mode == TSM_RAW` (default is `TSM_NONE` at `console.c:104`; `CONFIG_TRACEBUFFER` is disabled, compiling out `irq.c` and `trace.c` uses). Under default Qubes boot options, guests do not execute `get_cycles()`.
- `xen/arch/x86/include/asm/tsc.h` (`G`): accurate. Both `rdtsc()` and `rdtsc_ordered()` are reachable from HVM, PVH, PV64 stub domains, and driver domains (`hvm_get_guest_tsc_fixed`, `hvm_set_guest_tsc_fixed`, `pv/emul-priv-op.c:read_msr`, `get_s_time_fixed` / `NOW()`, `udelay`). Note: `rdtsc_ordered()` lost its `"memory"` clobber when commit `3a38cc2bd753` switched to `alternative_io_2()`, but the only caller relying on it as a load fence (`read_hyperv_timer` at `time.c:889`) is compiled out under Qubes (`# CONFIG_HYPERV_GUEST is not set`).

## Model Record (from session transcript)
- All steps (intake, source-order function review, caller/disassembly inspection, bug-class checklist, duplicate/r43/variant checks, findings and summary writing): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallback triggered; no subagents started).
