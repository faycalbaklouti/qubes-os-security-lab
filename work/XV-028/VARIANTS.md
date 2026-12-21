# XV-028 variant search

Method: for each of the 30 leads not refuted, one `xenidx.py similar` run on the lead's function and two `query` runs that describe the code pattern, all on tree r43 with 12 hits each. The runs were driven from one process with the index and model of `/srv/lanes/xenwave` (`variants/vardrv.py`; queries in `variants/leadsq.json`; all 1,080 hit rows in `variants/variants-raw.tsv`). Hits that could carry the pattern were read in the source, and two patterns were also checked with grep over both trees: every `page_set_owner(..., NULL)` site, and every early `return` inside `do_domctl()`'s locked switch. Three new locations follow, then the per-lead record of what was checked.

## LEAD V-028-01 | xen/common/grant_table.c:1902 | gnttab_unpopulate_status_frames() reads count_info after dropping the allocation reference and resets the owner without excluding a concurrent final put_page()
VERDICT V-028-01: code-note

This has the same shape as X43-0013-01. When a domain switches from grant table v2 to v1, `gnttab_unpopulate_status_frames()` (r43 `grant_table.c:1844-1915`) works through each status frame. It drops the frame's allocation reference (`put_page_alloc_ref()`, 1880), reads `pg->count_info` with no lock or cmpxchg (1882), and when no references are left sets the owner to NULL (1902). After the loop it frees the frames with `free_xenheap_page()` (1907).

A reference held by someone else can reach 0 on another pCPU between those steps. For example, a second vCPU of a PV guest unmaps its own read-only mapping of the frame, or a device model of an HVM guest drops a foreign mapping of it. That `put_page()` then runs `cleanup_page_mappings()` and `free_domheap_page()`, which reads the owner and unlinks the page from `d->xenpage_list`. Three outcomes are possible: the owner is NULL in `free_domheap_pages()` (hypervisor page fault); the page is unlinked while `free_xenheap_page()` hands it to the heap; or the page is freed to the heap twice.

Reach under Qubes defaults: none. Qubes patch 1015 ("disable grant tables v2 by default") is in both queues, and EXP-U67 saw `GNTTABOP_set_version(2)` return -38 live, so status frames never exist. The same code is in r44 (1881-1908) and dev-qubes (1894-1916). It is a code-note for Qubes. The orchestrator may still want it as an upstream note: upstream allows grant table v2 unless an administrator limits it, so there the window can be reached by a PV guest with two vCPUs, or by an HVM guest and its device model. Whether the window can be hit would need a non-Qubes configuration to test.

## LEAD V-028-02 | xen/arch/x86/hvm/hvm.c:3428 | __hvm_copy() steps a linear address across 4 GiB without the 32-bit wrap; the instruction prefetch of hvm_emulate_init_per_insn() can cross it in compatibility mode
VERDICT V-028-02: code-note

`__hvm_copy()` advances `addr += count` per page (r43 `hvm.c:3428`, r44 3401) for `HVMCOPY_linear` copies, with no 32-bit truncation. `hvm_emulate_init_per_insn()` prefetches 16 instruction bytes with `hvm_copy_from_guest_linear()` (`emulate.c:3039-3050`) after `hvm_virtual_to_linear_addr()` has truncated only the start address (`(uint32_t)(addr + reg->base)`) and checked the range against the segment limit by offset. So with a non-zero CS base in compatibility mode, the prefetch range can cross 4 GiB linear, and the bytes beyond it are read at `0x1_0000_0000` through the guest's own 4-level page tables instead of at 0. The effect is guest-local: the emulator may decode different instruction bytes than the CPU would, under the guest's own page permissions. It is the same class as X44-0031-07 / X43-0014-06, whose record lists only the `emulate.c` sites. The emulator's own reads go through `linear_read()`, which splits at the page boundary first, so `__hvm_copy()`'s step matters for this direct prefetch.

## LEAD V-028-03 | xen/common/xenoprof.c:257 | alloc_xenoprof_struct() prints with an unprefixed printk() on allocation failure, reachable from XENOPROF_get_buffer
VERDICT V-028-03: refuted

These are the same kind of unprefixed `printk()` as X43-0013-02 (`xenoprof.c:257` and 266, `XENLOG_DEFAULT`, not rate limited), reached from `XENOPROF_get_buffer` by any PV64 domain. They print only when `xzalloc()` or `xzalloc_array()` fails, which a guest cannot cause at will, so it cannot repeat the message. The `XENLOG_G_INFO` message in `share_xenoprof_page_with_guest()` (195) is below the release guest threshold and not printed. The code is removed with xenoprof in r44.

## What was checked per lead

| Lead | Hits and greps read | Result |
|---|---|---|
| X43-0011-01 | `compat_common_vcpu_op`, `compat_vcpu_op`, `do_vcpu_op` (dispatch to the same handler); `do_set_timer_op` (clamps); `stime2tsc`/`scale_delta`/`set_time_scale` (the sink); `do_poll` (`SCHEDOP_poll` sets the guest's absolute timeout unbounded, `sched/core.c:1491-1492`); vHPET `hpet_set_timer` | `SCHEDOP_poll` reaches the same sink and is already in the earlier report's list of untested paths. vHPET saturates at about 2^54 ns (`hpet_tick_to_ns()`, `hpet.c:41-43`), inside the conversion range. No new location. |
| X43-0011-02 | `variable_test_bit` and the other bitops, `viridian_apic_assist_set` | No other guest-indexed bit test in the hits. |
| X43-0012-01 | `arch_do_domctl`, `iommu_do_domctl`, `gdbsx_domctl`, `paging_domctl`; grep of `return` in `do_domctl()` 572-960 | Only 576 (before the lock) and the three patch-1011 returns. No new location. |
| X43-0012-02 | `vm_event_domctl`, `monitor_domctl`, `paging_domctl`, `xsm_domctl`; `evtchn_bind_interdomain` | The callees run after XSM except those in the lead. Domid existence is visible through event channels anyway. No new location. |
| X43-0013-01 | `unshare_xenoprof_page_with_guest`, `share_xen_page_with_guest`, `share_xen_page_with_privileged_guests` (dom0 only), `guest_remove_page`, `get_page`, mem-sharing helpers (off); grep of `page_set_owner(..., NULL)` in both trees | V-028-01. The other sites (hap pool, shadow, `steal_page()` under `page_alloc_lock` with cmpxchg, allocator internals) do not read a guest-shared count without a lock. |
| X43-0013-02 | Other `printk()` calls in `xenoprof.c`, console helpers | V-028-03 (refuted). |
| X43-0013-03 | xenheap allocator, `vmtrace_alloc_buffer` (size set by dom0), `xenoprof_arch_*` | No new location. |
| X43-0013-04 to -10 | xenoprof helpers and callers (`reset_*`, `add_*_list`, `is_active`/`is_passive`, `xenoprof_add_sample`, oprofile NMI code) | All behind the primary profiler (dom0) or inside the profiled domain's buffer. No new location. |
| X43-0014-01 | `hvm_process_io_intercept`, `hvm_io_intercept`, `handle_pio`, `x86_emulate_wrapper`, `_hvm_emulate_one`, `hvm_emulate_one_vm_event` | They pass RETRY on or handle it. No other switch with a `BUG()` default. |
| X43-0014-02 | `hvmemul_do_mmio_addr`, `hvmemul_do_pio_addr`, `hvmemul_rep_ins`/`outs`/`movs` | All reach the count in `hvmemul_do_io_addr()`. No separate copy of the arithmetic. |
| X43-0014-03, X43-0015-01 | `hvmemul_rep_stos_discard`, `hvmemul_rep_movs`, `rep_ins`/`rep_outs` (PV), `x86_emulate` | CLZERO is the only non-string user of `rep_stos`. The discard variant is used only for dom0 introspection. No new location. |
| X43-0014-04, -05 | MMIO cache helpers, `hpet_check_access_length` (alignment and size check only), `mtrr_validate_add_page` (dom0 platform op), `livepatch_verify_distance` (not guest-reachable) | No other wrapping linear-address guard. |
| X43-0014-06 | `pv_emul_virt_to_linear` (32-bit PV off), `hvm_copy_*_guest_linear` | V-028-02. |
| X43-0014-07 | `check_get_page_from_gfn` callers: `hvm_translate_get_page`, `get_paged_frame` (tracker item 11327-09) | Already recorded. |
| X43-0015-02 | `read_cr` (PV, known as X44-0087-04), `hvmemul_read_xcr`, `hvm_mov_from_cr` (uses `array_access_nospec()`) | No new location. |
| X43-0015-03 | PV `cache_op` (WBINVD only), `hvmemul_cache_op_discard`, `hvmemul_tlb_op` (resets the event on purpose) | No new location. |
| X43-0015-04, X43-0018-01 | `mmio_ro_do_page_fault`, `pv_ro_page_fault` (hardware domain only), `subpage_mmio_write_accept`/`emulate` | The PV path is dom0-only and shares the tracker record. |
| X43-0016-02 | Cache helpers | No new location. |
| X43-0017-01, X43-0018-02 | `vmx_inject_event`, `svm_inject_event`, `get_instruction_length`, nested VMX paths (nested virt off), `pv_inject_event` | No other source of an unchecked instruction length. |
| X43-0018-03, -04 | `viridian_map_guest_page`, `map_guest_area`, `event_fifo` `map_guest_page` | No `write_map` list and no owner lookup there. No new location. |
