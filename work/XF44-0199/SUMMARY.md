# Summary - Chunk X44-0199 (Lane XF44-0199)

- **Chunk:** `X44-0199` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | class `G` | 1,498 lines | 63 functions
- **Files reviewed:** `xen/common/time.c:1-175`, `xen/common/timer.c:1-712`, `xen/common/virtual_region.c:1-183`, `xen/common/vmap.c:1-428`

## Verdict Counts

| Category | Count |
|---|---:|
| Functions | 63 |
| clean | 42 |
| lead | 1 |
| unreachable | 16 |
| not-built | 4 |

Ledger verification: `python3 /srv/lanes/xenwave/ledger_check.py X44-0199 LEDGER.tsv` passed (`OK X44-0199 rows=63`).

## Leads by Confidence

### High defect / High trigger under Qubes defaults (Duplicate of existing report)
- **LEAD X44-0199-01** (`xen/common/timer.c:534`, `timer_softirq_action`): Uncapped guest timer deadline (`< STIME_MAX`) from `VCPUOP_set_singleshot_timer` (and sibling paths `SCHEDOP_poll`, `SCHEDOP_watchdog`, `vlapic_tdt_msr_set`, `start_stimer`) is passed to `reprogram_timer()` -> `stime2tsc()` -> `scale_delta()`, where unguarded left-shift and 64-bit wraparound program a past `MSR_IA32_TSC_DEADLINE`, causing a continuous APIC timer IRQ storm / host pCPU scheduling livelock on `tdt_enabled` x86_64 CPUs. Present identically in `r43` and upstream `dev-qubes`.
  - **Duplicate status:** `duplicate of XEN-KITS-stime2tsc` (`EXP-U19-ver-02-stime2tsc-saturate-rfc`, mailed to `security@xenproject.org` on 2026-12-16, proof at `proofs/xenproject__xen__kits-2026-12-15/`). Not queued again.

## Clear Latent / Non-Guest-Triggerable Bugs Noted
(Not filed as security leads under the threat model because no untrusted domain can trigger them under Qubes defaults.)
1. `xen/common/vmap.c:327,332` (`vzalloc`, `unreachable` by untrusted domains): loop index `int i` is signed 32-bit while `size` is 64-bit `size_t`. For `size > 2 GiB`, `i += PAGE_SIZE` overflows to `-2147483648` (`0xffffffff80000000ULL` when promoted to `size_t`), terminating the `clear_page()` loop early and leaving memory above 2 GiB unzeroed. All x86 callers of `vzalloc`/`_xvzalloc` are boot-only or dom0-only.
2. `xen/common/vmap.c:409,423` (`_xvrealloc`, `unreachable` - zero callers in `r44/xen/`): (a) when `size >= SIZE_MAX - PAGE_SIZE + 2`, `PFN_UP(size)` wraps 64-bit `size_t` to 0, `_xvmalloc()` returns `NULL`, and `else if ( pages > PFN_UP(size) )` evaluates true and returns the smaller existing buffer `va` instead of `NULL`; (b) line 409 `memcpy(ptr, va, PAGE_SIZE - PAGE_OFFSET(va))` copies tail bytes from the `xmalloc` slab page (including neighboring Xen heap objects) past the old allocation into the new `vmalloc` buffer.
3. `xen/common/timer.c:426-427` (`kill_timer`, `clean` under current callers): early `return` when `timer_lock_irqsave()` sees `TIMER_CPU_status_killed` skips the `for_each_online_cpu` `running == timer` wait loop (lines 439-441), violating the `timer.h:96-97` postcondition if two callers ever call `kill_timer()` concurrently without external serialization. All 22 callers in `r44` serialize externally or run during single-threaded teardown.

## `scope.tsv` Reachability Check
- `xen/common/time.c` (class `G`): accurate for `gmtime`, `update_domain_wallclock_time`, `get_localtime`, `get_localtime_us` (HVM RTC I/O ports 0x70-0x71 and `hvm_latch_shinfo_size`) and `wallclock_time` (console timestamps); `do_settime` (dom0 `XSM_PRIV`/boot/S3) and `get_sec` (S3/MCE) are unreachable by untrusted guests.
- `xen/common/timer.c` (class `G`): accurate for the core timer API and softirq path (`set_timer`, `stop_timer`, `migrate_timer`, `timer_softirq_action`, heap/list/lock helpers); `dump_timer`, `dump_timerq`, `migrate_timers_from_cpu`, `free_percpu_timers`, `cpu_callback`, and `timer_init` are unreachable (debug keyhandler, CPU hotplug, boot).
- `xen/common/virtual_region.c` (class `G`): overbroad except for `find_text_region()` (indirectly reachable via guest-triggered handled faults in `search_exception_table`, taking only Xen RIP and reading only the static `core` region when `!CONFIG_LIVEPATCH`). Four functions (`register_virtual_region`, `unregister_virtual_region`, `relax_virtual_region_perms`, `tighten_virtual_region_perms`) are not built (`# CONFIG_LIVEPATCH is not set`), and two (`remove_virtual_region`, `unregister_init_virtual_region`) are boot-only `__init`.
- `xen/common/vmap.c` (class `G`): accurate for `vmap`/`vunmap`/`__vmap`/`vm_alloc`/`vm_free`/`vm_index`/`vm_size`/`vmap_size` (via `hvmemul_map_linear_addr`, `map_domain_page_global`) and `vmalloc`/`vmalloc_type`/`vfree`/`_vfree`/`_xvmalloc`/`xvfree` (via `hvmemul_rep_movs`/`hvmemul_rep_stos` up to 32 KiB and `VCPUOP_initialise`). Overbroad for `vm_init_type` and `vmap_contig` (boot `__init`), `vmalloc_xen` (`!CONFIG_LIVEPATCH`), `vzalloc` and `_xvzalloc` (boot/dom0 only on x86), and `_xvrealloc` (zero callers in `r44`).

## Model Record
- **Source review, caller tracing, bug-class sweep, duplicate check, and deliverable writing:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallback occurred).
- **Proof folders for publish:** none (source review only; no public posting or judge queue items created).
