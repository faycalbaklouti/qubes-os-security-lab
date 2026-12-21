# Summary — Lane XF44-0190 (Chunk X44-0190)

## Scope and Counts
- Chunk: `X44-0190` (`r44`, class `G`, `xen/common/rangeset.c:1-618` and `xen/common/rcupdate.c:1-721`, 1,339 lines).
- Ledger gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-0190 LEDGER.tsv` -> `OK X44-0190 rows=57` (exit 0).
- Function verdict counts (57 functions total; all 57 `built=yes`):
  - `clean`: 32
  - `lead`: 3 (`rangeset_remove_range` -> `X44-0190-01`; `rcu_idle_enter` and `rcu_idle_exit` -> `X44-0190-02`)
  - `unreachable`: 22 (14 in `xen/common/rangeset.c`, 8 in `xen/common/rcupdate.c`)
  - `not-built`: 0
- Distinct leads in `FINDINGS.md`: 2.

## Leads by Confidence / Relevance Under Qubes Defaults
1. **X44-0190-02 (`xen/common/rcupdate.c:702`, also `rcupdate.c:716-721`) — `defect: high`, `trigger under Qubes defaults: medium` (unpatched upstream in `119f9b8f47`, present in both r44 and r43)**
   - `rcu_idle_enter()` sets `cpu` in `rcu_ctrlblk.idle_cpumask` (causing `rcu_start_batch()` at `rcupdate.c:368` to omit `cpu` from every new RCU grace period) while `cpu` continues to execute RCU read-side critical sections and lockless RCU traversals: inside `rcu_idle_enter()` (`713`, `set_timer` -> `timer_lock_unsafe` -> `rcu_read_lock(&timer_cpu_read_lock)`), inside `rcu_idle_exit()` (`718`, `stop_timer` before `cpumask_clear_cpu` at `720`), during `process_pending_softirqs()` immediately after `rcu_idle_enter()` (`mwait-idle.c:1085`, `cpu_idle.c:745`, executing `TIMER_SOFTIRQ` callbacks including `irq_guest_eoi_timer_fn`), and during waking hard IRQs after `local_irq_enable()` before `rcu_idle_exit()` (`mwait-idle.c:1127->1135`, `cpu_idle.c:794,871->889`, executing `do_IRQ()` -> `__do_IRQ_guest()`).
   - Because `irq_enter()` has no RCU hook and `__do_IRQ_guest()` (`xen/arch/x86/irq.c:1963`) and `irq_guest_eoi_timer_fn()` (`irq.c:1237`) perform lockless `radix_tree_lookup` on `d->arch.irq_pirq` and `d->pirq_tree` without `d->event_lock`, a compromised PV64 stub domain of `sys-net` or `sys-usb` (`XSM_DM_PRIV`) can loop `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MSI, index=-1, ...)` (`map_domain_pirq` inserts then deletes/shrinks the radix tree on its `-ENODEV` path) to free height-2 root `struct radix_tree_node`s via `call_rcu()` -> `_rcu_node_free()` while the idle-waking CPU is traversing them, resulting in a hypervisor heap use-after-free.
2. **X44-0190-01 (`xen/common/rangeset.c:242`) — `defect: high`, `trigger under Qubes defaults: low` (fixed upstream post-4.22.0 in `4e3c0eeac5` / `stable-4.22` `183547d69b`; still unpatched in Qubes r44 `4.22.0-1` and r43 `4.19.6-9`)**
   - In the `x != y` branch of `rangeset_remove_range()`, `x->s = e + 1; if ( x->s > x->e ) destroy_range(r, x);` wraps `e + 1` to `0UL` when `e == ~0UL`, leaving `x` alive as `[0, x->e]` and corrupting the rangeset instead of removing the trailing range.
   - No untrusted guest/stubdom/driver-domain caller reaches `x != y` with `e == ~0UL` (`ioreq_server_unmap_io_range` checks `rangeset_contains_range` first, forcing `x == y`), while `arch_iommu_hwdom_init()` (`xen/drivers/passthrough/x86/iommu.c:494`) passes `e = ~0UL` directly at dom0 boot. Related `~0UL` wraparound patterns were also noted in `rangeset_consume_ranges:376` (PVH dom0 `vpci` only) and `rangeset_claim_range:329` (`CONFIG_XEN_GUEST` unset).

## `scope.tsv` Reachability Check
- `scope.tsv` marks both files class `G` with the shared G10 note. Both files are genuinely class `G`, though 14 of 31 functions in `rangeset.c` and 8 of 26 functions in `rcupdate.c` are unreachable by untrusted domains under Qubes defaults (`CONFIG_XEN_GUEST=n`, `X86_EMU_VPCI` dom0-only, `HVM_PARAM_ALTP2M` disabled, `NDEBUG` defined, or dom0/boot/hotplug/debug-key only).

## Model Record (from session transcript)
- Source review, ledger generation, bug-class checklist, duplicate/variant checks, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallbacks occurred).
- No patches, PoC/exploit code, public prose, or judge queue items were created (source review lane only).
