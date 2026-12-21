# XV-028: second review of the leads of XF43-0009 to XF43-0018

Verifier: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, all 58 assistant messages of this session). The ten finder lanes ran on Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, per their own model records), so this is a second model family. Trees: `/srv/lanes/xenwave/trees/r43` (Xen 4.19.6 + qubes-vmm-xen `release4.3` rel 9) and `r44` (Xen 4.22.0 + `main`); newer code: QubesOS/xen `dev-qubes` `119f9b8f47` on the lab host. Line numbers are r43 unless marked. The package is a release build (`# CONFIG_DEBUG is not set`), so `ASSERT()` is compiled out.

VERDICT X43-0011-01: duplicate XEN-KITS-stime2tsc (EXP-U19-ver-02, mailed to security@xenproject.org on 2026-12-16; r44 twin X44-0017-02, XV-002)
VERDICT X43-0011-02: code-note
VERDICT X43-0012-01: duplicate tracker advisory 02/37 (QubesOS/qubes-issues#11354, QubesOS/qubes-vmm-xen#226)
VERDICT X43-0012-02: code-note
VERDICT X43-0013-01: needs-lab
VERDICT X43-0013-02: duplicate tracker advisory 02/45, patch 0003
VERDICT X43-0013-03: duplicate tracker proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option
VERDICT X43-0013-04: code-note
VERDICT X43-0013-05: code-note
VERDICT X43-0013-06: code-note
VERDICT X43-0013-07: code-note
VERDICT X43-0013-08: refuted
VERDICT X43-0013-09: code-note
VERDICT X43-0013-10: code-note
VERDICT X43-0014-01: duplicate XSA-510 (CVE-2026-79602, upstream 62aff07326, stable-4.19 aabdb184bb; tracker work/ENTRY-XEN-20261217/reviews.md R17, EXP-U24 xsa-table row 510; XV-004 X44-0031-01)
VERDICT X43-0014-02: duplicate X44-0031-02 (XV-004 code-note; same code in r43)
VERDICT X43-0014-03: duplicate X44-0031-04 (XV-004 code-note; same code in r43)
VERDICT X43-0014-04: duplicate X44-0031-05 (XV-004 code-note; same code in r43)
VERDICT X43-0014-05: duplicate X44-0031-06 (XV-004 code-note; same code in r43)
VERDICT X43-0014-06: duplicate X44-0031-07 (XV-004 code-note; same code in r43)
VERDICT X43-0014-07: duplicate tracker work/XV-PILOT-C/VARIANTS.md V-PILOT-01 (kit work/XK-e2e2/kits/03-gnttab-eperm; XV-004 X44-0031-03)
VERDICT X43-0015-01: duplicate X44-0031-04 (the same CLZERO defect as X43-0014-03, seen from hvmemul_rep_stos(); XV-004 X44-0032-01)
VERDICT X43-0015-02: duplicate X44-0032-02 (XV-004 code-note; same code in r43)
VERDICT X43-0015-03: duplicate X44-0032-03 (XV-004 code-note; same code in r43)
VERDICT X43-0015-04: duplicate tracker proofs/QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm (audit C-01, advisory 02/08)
VERDICT X43-0016-01: refuted
VERDICT X43-0016-02: duplicate X44-0033-01 (XV-004 code-note; same code in r43)
VERDICT X43-0017-01: duplicate X44-0035-01 (XV-004 needs-lab; r43 has the same BUG_ON path at vmx.c:3087, so the lab run should include an r43 host; base record EXP-U19-05)
VERDICT X43-0018-01: duplicate tracker proofs/QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm (the hvm.c caller of the path in X43-0015-04)
VERDICT X43-0018-02: duplicate X44-0035-01 (the same defect as X43-0017-01)
VERDICT X43-0018-03: code-note
VERDICT X43-0018-04: code-note

XF43-0009 (`xen/common/compat/xenoprof.c`, no functions) and XF43-0010 (`xen/common/domain.c:1-1470`) have no LEAD lines.

## Reach facts used below

- Hypercall tables (`xen/include/hypercall-defs.c:229-299`): `vm_assist`, `vcpu_op` and `domctl` have `do` handlers in the hvm32 and hvm64 columns, so every HVM and PVH guest reaches `do_vm_assist()`, `common_vcpu_op()` and `do_domctl()`. `domctl` is `do` in all five columns in r43, r44 and dev-qubes, so XV-002's statement that HVM and PVH guests get `-ENOSYS` for domctl does not match the table (its verdict for X44-0018-01 is unaffected). `xenoprof_op` has handlers only in the pv32 and pv64 columns, and `CONFIG_PV32` is off, so only PV64 domains reach `do_xenoprof_op()`: dom0 and the device-model stub domains. libxl gives a stub domain one vCPU (`tools/libs/light/libxl_dm.c:2329`).
- XSM is off, so the dummy policy decides. `xsm_profile()` is `XSM_HOOK`, which every caller passes, so the `NONPRIV_OP` set (`XENOPROF_init`, `get_buffer`, `enable_virq`, `disable_virq`; `xenoprof.c:719-722`) is open to any PV64 domain. Every other xenoprof op needs the primary profiler, which only the hardware domain can become (`xenoprof.c:665-669`).
- r43 `.config`: `CONFIG_XENOPROF=y` (82), `# CONFIG_MEM_SHARING is not set` (40). Nested virtualisation is off unless the toolstack sets `XEN_DOMCTL_CDF_nested_virt`. Qubes patch 1015 ("disable grant tables v2 by default") is in both queues.

## X43-0011-01: far single-shot (and periodic) timer deadline wraps in `stime2tsc()`

`VCPUOP_set_singleshot_timer` (`common/domain.c:1951-1976`) copies the guest's `timeout_abs_ns` and checks only `< NOW()` (1961). Every later value goes to `set_timer()` (1973). `timer_softirq_action()` programs the earliest deadline through `reprogram_timer()` (`arch/x86/apic.c:1298-1320`), which on TSC-deadline hardware writes `stime2tsc(timeout)` to `MSR_IA32_TSC_DEADLINE` (1309). `stime2tsc()` (`arch/x86/time.c:1153-1167`) passes `stime - local_stime` to `scale_delta()` (134), which shifts the delta left by `sys_to_tsc.shift` before the multiply. `scale_reciprocal()` sets that shift to `1 - tsc_shift` or more, which is 2 on a host whose `tsc_shift` is -1 (as in the earlier evidence log). A delta of 2^62 ns or more then loses its top bits, the programmed deadline lies in the past, the timer fires, Xen finds the timer not yet due, and it reprograms the same wrapped deadline. The result is an interrupt storm on that pCPU. Values of 2^63 and above become negative `s_time_t`, fire once and stop.

The periodic timer accepts `period_ns` up to `STIME_DELTA_MAX` (2^62 - 1, 1939). `vcpu_periodic_timer_work_locked()` (`common/sched/core.c`) sets `periodic_last_event + period`, and `stime2tsc()` measures from the calibration stamp, so that delta can also pass 2^62.

Reach: any HVM, PVH or PV guest. r44 and dev-qubes have the same code (X44-0017-02). Already reported: EXP-U19-ver-02 / XEN-KITS-stime2tsc, with a live run on a release build of staging `e1b61f9f54f7` (tracker `work/XEN-KITS-PUBLIC/council/evidence-stime2tsc.md`), mailed to security@xenproject.org on 2026-12-16 (`ops/completion-2026-12-12/ACTIONS.md:859`). Its proposed fix saturates the conversion in `stime2tsc()`, which covers the periodic and `SCHEDOP_poll` deadlines as well.

## X43-0011-02: `do_vm_assist()` bit test without `array_index_nospec()`

`do_vm_assist()` (`common/domain.c:2080-2100`) checks `type >= BITS_PER_LONG || !test_bit(type, &valid)` and then runs `set_bit()`/`clear_bit()` on `currd->vm_assist`. That is correct architecturally: every committed path has `type < 64`.

The built hypervisors show the speculative shape (objdump of `do_vm_assist` in the setup lane's r43 and r44 `xen-syms`): `cmp $0x3f,%esi; ja` and then `bt %esi,(%rsp)`. This memory-form bit test takes its bit offset from a signed 32-bit register, so under a mispredicted `ja` a guest-chosen `type` reads one bit up to about ±256 MiB from the stack slot. The only work that depends on that bit is a branch to `lock bts/btr %esi,0x208(%rax)`, at a guest-chosen (not secret-dependent) offset from `struct domain`. No load depends on the bit.

Reach: every guest. The same code is in r44 (`domain.c:2383`) and dev-qubes (`domain.c:2392`). There is no earlier record. It is a code-note because this is a speculation-hardening gap of the kind Xen fixes as plain hardening, with no disclosure gadget. A test would mean building a side-channel probe, which this audit does not do.

## X43-0012-01: Qubes patch 1011 returns with `domctl_lock` held

In `XEN_DOMCTL_createdomain` (`common/domctl.c:655-687`), patch 1011 returns `-EINVAL` (662), `-ENOMEM` (667) or `-EEXIST` (672) from inside the switch that runs after `domctl_lock_acquire()` (572). The only release is at 955, so `domctl_lock` and the caller's `hypercall_deadlock_mutex` stay held, and every later domctl spins in trylock continuations. These are the only early returns after the lock in `do_domctl()`. Line 576 is the continuation taken before the lock is held.

Reach: createdomain needs `XSM_PRIV`, so only dom0's toolstack can call it. `-ENOMEM` is reached by design after 32,751 domain creations, which disposables make possible on a long-running system without any attacker. r44 reworked the patch around `domid_alloc()` and uses `ret = -EEXIST; break;` (r44 `domctl.c:676-682`), so it has no leak. dev-qubes `119f9b8f47` keeps the early returns (`domctl.c:698-699` onwards). Already recorded: tracker advisory 02/37, QubesOS/qubes-issues#11354 and QubesOS/qubes-vmm-xen#226.

## X43-0012-02: error codes before the XSM check describe other domains

Before `xsm_domctl()` (568), `do_domctl()` behaves as follows:

- It returns `-ESRCH` for a domid that does not exist (370-372).
- `set_target` looks up the second domain and returns `-ESRCH`, `-EINVAL` or `-EOPNOTSUPP` (513-522) before `xsm_set_target()`.
- `get_device_group` returns `-EOPNOTSUPP` from `iommu_do_domctl()` when the domain has no IOMMU context (`drivers/passthrough/iommu.c:633-634`), before its own XSM check.
- `memory_mapping` returns `-EINVAL` based on `paddr_bits` (429).

Any HVM, PVH or PV guest can use these codes to learn whether a domid exists, whether that domain is HVM/PVH or PV, and whether it has passthrough. No state changes and no memory is read. Domid existence is visible to any guest anyway: `evtchn_bind_interdomain()` (`common/event_channel.c`) returns `-ESRCH` before any permission check. `paddr_bits` is visible through CPUID.

Newer code: upstream `a89ca78901` (June 2026, in 4.22.0-rc3, so in r44 `domctl.c:372`) returns `-EPERM` instead of `-ESRCH` on the default lookup when the caller is not the control domain. r43 lacks it. `set_target` and `get_device_group` still answer before XSM in r44 and dev-qubes. The r44 twin is X44-0018-01 (XV-002, code-note). It is a code-note because the leak is metadata only; backporting `a89ca78901` to release4.3 is a small hardening step.

## X43-0013-01: `share_xenoprof_page_with_guest()` re-shares a page whose last reference is being dropped on another CPU

The defect. `share_xenoprof_page_with_guest()` (`common/xenoprof.c:183-206`) reads `page->count_info` with no lock and no cmpxchg (193). When `(PGC_allocated|PGC_count_mask)` is 0, it sets the owner to NULL (199), and when all pages pass it calls `share_xen_page_with_guest()` (203). That function (`arch/x86/mm.c`) sets the owner, sets `PGC_allocated|1` and adds the page to `d->xenpage_list` under `page_alloc_lock`. A count of 0 does not mean the page is idle. `put_page()` (`mm.c`) decrements with cmpxchg and only afterwards runs `cleanup_page_mappings()` and `free_domheap_page()`. `free_domheap_pages()` (`common/page_alloc.c`) reads `page_get_owner()` at entry, and for a xenheap page takes `d->page_alloc_lock` and unlinks the page from `d->xenpage_list`.

How a PV64 stub domain puts a page into that window:

1. `XENOPROF_get_buffer` (any PV64 domain; 755-762) shares up to 32 rawbuf xenheap pages with the caller.
2. The caller can drop the allocation reference of such a page with `XENMEM_decrease_reservation`. `guest_remove_page()` (`common/memory.c`) has no check for xenheap pages, and `put_page_alloc_ref()` (`include/xen/mm.h:631-649`) does not BUG for them, because `PGC_xen_heap` keeps the masked value above 1.
3. If another domain holds a reference at that moment, that domain's unmap performs the final `put_page()` on its own pCPU. The stub domain can grant its own page to dom0's blkback through its blkfront, or to its own HVM target.
4. A stub domain has one vCPU, so the grantee supplies the concurrency, while the stub domain calls `XENOPROF_get_buffer` in a loop.
5. The pages before the target page must be free for the loop at 189-200 to reach it. The stub domain frees them with `decrease_reservation` too.

Effect, by interleaving:

1. If the owner is set to NULL before `free_domheap_pages()` reads it, Xen runs `rspin_lock(&d->page_alloc_lock)` with `d == NULL`. That is a hypervisor page fault and a host crash.
2. If `share_xen_page_with_guest()` runs first, the page, still linked on `d->xenpage_list`, is added to the tail a second time, and the grantee's free path then unlinks it. The list is corrupted (lost entries, stale links; `relinquish_memory()` walks it at domain destruction), and the page ends with `PGC_allocated|1` while off the list.
3. If the free path completes first, nothing goes wrong.

Reach under Qubes defaults: `CONFIG_XENOPROF=y` in r43, every HVM qube's stub domain is PV64, and no dom0 profiling session is needed. The attacker is a compromised device model. The tracker probe (`proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option`) showed `get_buffer` `rc=0` from an unprivileged PV domain on the shipped 4.19.6-7, also when that domain was made a device model.

Newer code: xenoprof is gone from r44 and dev-qubes (upstream `69e8aaf9cc`), so this is r43 only. Earlier reports: the tracker's xenoprof note concludes "no security impact" and recommends `CONFIG_XENOPROF=n`. It covers the PMU flag and the buffer size, not this race. Advisory 02/45 patch 0003 covers only the printk (X43-0013-02).

What a test should observe (described only): run on a debug=n r43 hypervisor with two test domains on different pCPUs.

1. A PV64 test domain gets the buffer.
2. It frees the leading rawbuf pages with `decrease_reservation`.
3. It grants the next page to the second test domain, which maps the grant.
4. The first domain drops that page's allocation reference with `decrease_reservation`.
5. The first domain calls `XENOPROF_get_buffer` in a loop while the second domain unmaps.

On an affected build, Xen stops with a page fault whose call trace runs from `put_page()` into `free_domheap_pages()` (interleaving 1). Otherwise a later crash or hang comes when the first domain is destroyed and `relinquish_memory()` walks its `xenpage_list` (interleaving 2). Control: with `CONFIG_XENOPROF=n` the first call returns `-ENOSYS` (-38), as in the tracker's patched build.

## X43-0013-02: unrate-limited printk in `xenoprof_reset_buf()`

`XENOPROF_enable_virq` (NONPRIV) calls `xenoprof_reset_buf(current->domain)` (848) before `set_active()` fails with `-EPERM`. With no buffer yet, `xenoprof_reset_buf()` prints with a plain `printk()` (167). `XENLOG_DEFAULT` is 2 (`drivers/char/console.c:152`) and the release lower threshold is 3 (139), so `printk_prefix_check()` prints it without `printk_ratelimit()`. Any PV64 domain can loop on it. That is the class XSA-152 (`95e7415843`) fixed for the other xenoprof messages. The code is removed in r44 and dev-qubes. Already recorded: tracker advisory 02/45, patch 0003, with a live run.

## X43-0013-03: `XENOPROF_get_buffer` takes the global PMU owner and keeps it

`XENOPROF_get_buffer` takes `PMU_OWNER_XENOPROF` (`acquire_pmu_ownership()`, 100-119) for any PV64 caller. Only `XENOPROF_disable_virq` releases it (901), and only after `reset_active()` succeeds, which needs the primary profiler's active list. Nothing rolls it back when `xenoprof_op_get_buffer()` fails. The buffer is up to 32 xenheap pages per domain, kept until the domain dies (`free_xenoprof_pages()`). The effect is that a stub domain blocks vPMU (off in Qubes) and holds 128 KiB of xenheap. Already recorded in `proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option`.

## X43-0013-04: `BUG_ON()` in `unshare_xenoprof_page_with_guest()`

`unshare_xenoprof_page_with_guest()` has `BUG_ON(page_get_owner(page) != current->domain)` (218). The owner can differ in two cases. After a partial `-EBUSY` in `share_xenoprof_page_with_guest()`, the leading pages have owner NULL (199). For a domain that dom0 made passive, the rawbuf is owned by dom0 (`add_passive_list()`, 489-491).

`XENOPROF_disable_virq` reaches the unshare only after `reset_active()` succeeds (897). That needs the domain in `active_domains[]`, which only the primary profiler's `XENOPROF_set_active` fills (774-788). Qubes never starts xenoprof. Once dom0 has opted in, the profiled guest can stop Xen with `BUG()`. It is a code-note because it is real but sits behind a dom0 profiling session.

## X43-0013-05: `domain_type` cleared before a share that can fail

When a buffer already exists, `xenoprof_op_get_buffer()` sets `domain_type = XENOPROF_DOMAIN_IGNORED` (698) before `share_xenoprof_page_with_guest()` fails with `-EBUSY`, and leaves it there. A domain that dom0 made active can thus turn off its own sampling and pass the `PROFILING` check of `XENOPROF_disable_virq` (891-895). That path then releases `PMU_OWNER_XENOPROF` while dom0's session runs. This needs a dom0 session. The effect is on profiling bookkeeping, and PMU ownership only matters with vPMU, which is off.

## X43-0013-06: `activated` counter and leaked domain references

`set_active()` increments `activated` on every `XENOPROF_enable_virq` without checking `active_ready[ind]` (373-374). `reset_active()` decrements it without a check (395), and `activated` is unsigned, so it can wrap. `reset_active_list()` resets only ready entries (424-425), and `XENOPROF_shutdown` zeroes `adomains` (923). Entries that dom0 added but that never enabled keep the reference taken by `get_domain_by_id()` in `add_active_list()` (452), so those domains never finish destruction. This needs a dom0 session. The effect is on dom0's own profiling state, plus leaked domains after dom0 profiles.

## X43-0013-07: size clamp in `alloc_xenoprof_struct()` fails for very many vCPUs

`max_bufsize = (32 * PAGE_SIZE) / nvcpu` (282). The 64-byte `struct xenoprof_buf` header no longer fits once `nvcpu > 2048`. For `nvcpu >= 4096`, the signed `(max_bufsize - bufsize) / i + 1` is negative and wraps when stored in the unsigned `max_max_samples` (283). The clamp at 284-285 then no longer limits the guest's `max_samples`, and the `int` arithmetic for `bufsize` and `npages` (287-288) can overflow, leaving per-vCPU buffer pointers past the allocation. This needs a PV domain with 4096 or more vCPUs (for `get_buffer`), or dom0's `set_passive` on such a domain. vCPU counts come from the toolstack, and stub domains have one.

## X43-0013-08: free-before-NULL in `alloc_xenoprof_struct()` error paths

Refuted. Both error paths (264-265, 293-295) free a struct that `xzalloc()` created a few lines earlier. Its `domain_type` is still 0 (`XENOPROF_DOMAIN_IGNORED`), because it is set only at 305. `alloc_xenoprof_struct()` runs only when `d->xenoprof` was NULL, so the domain was not being profiled. A lockless reader (the oprofile NMI path, active only while dom0 runs a session) sees "not profiled" whether it reads the pointer before or after the free, unless another CPU reallocates and rewrites that block within the few instructions before the NULL store. `free_xenoprof_pages()` uses the same order (343-345), which is the usual Xen pattern.

## X43-0013-09: `add_passive_list()` error path leaves the rawbuf shared with dom0

`add_passive_list()` (`XENOPROF_set_passive`, primary profiler only) shares the target domain's rawbuf with dom0 (489-491). If `__copy_to_guest()` to dom0's own argument then fails (508), it drops the domain reference and returns. The rawbuf stays shared with dom0, `domain_type` stays `PASSIVE`, and the domain is not in `passive_domains[]`, so `reset_passive_list()` never unshares it. When that domain dies, `free_xenoprof_pages()` frees rawbuf pages that are still `PGC_allocated` and on dom0's `xenpage_list`. The trigger is dom0 passing a bad handle to its own profiling hypercall, so this is a dom0-only code-note.

## X43-0013-10: backtrace pre-check reads unchecked ring indexes

The backtrace pre-check (610-617) reads the guest-writable `event_head` and `event_tail` without the range check that `xenoprof_add_sample()` applies (540). `xenoprof_buf_space()` can therefore overflow `int`, but the result only decides whether a sample counts as lost. `xenoprof_backtrace()` (641) runs even when the sample at 625 was not added. Every write goes through `xenoprof_add_sample()`, which reads and range-checks the indexes itself, so the effects stay in the profiled domain's own buffer. This needs a dom0 session with backtrace enabled (`XENOPROF_set_backtrace`, primary profiler only).

## X43-0014-01: `hvmemul_do_io()` `BUG()` on `X86EMUL_RETRY`

The switch on `hvm_io_intercept()`'s result (`arch/x86/hvm/emulate.c:293-430`) has no `X86EMUL_RETRY` case, so a handler that returns RETRY reaches `BUG()` (429). In Qubes builds that handler is `g2m_portio_read()`/`write()` (`hvm/io.c:194`, 228), when the stub domain removes an I/O port mapping between accept and access. That needs an HVM qube with a passed-through device that has an I/O BAR. This is XSA-510 / CVE-2026-79602, fixed upstream by `62aff07326` and present in dev-qubes. r44 lacks it too (r44 `emulate.c:308-312`). Already recorded: tracker `work/ENTRY-XEN-20261217/reviews.md` R17 and EXP-U24 xsa-table row 510 (Qubes lists XSA-510 as DoS only, not included), and XV-004 X44-0031-01.

## X43-0014-02: backward string I/O counts and pins the wrong page

`hvmemul_do_io_addr()` (507-565) matches r44 (529-587) line for line. With DF=1 the count `((page_off + size - 1) & ~PAGE_MASK) / size` (528-529) is one less than the number of elements that fit when `page_off` is a multiple of `size`. It is 0 both when `page_off` is 0 and when the first element crosses the top of the page. The code then pins `ram_gmfn - 1` (541), although a straddling element touches `ram_gmfn + 1`. The data moves through `hvm_copy_*_guest_phys()` (own p2m checks) or the device model's own mapping, so the unpinned page gives no Xen access. The effect is extra repetitions or a needless pin in the guest's own emulation.

## X43-0014-03: CLZERO treated as a backward string operation

CLZERO (`arch/x86/x86_emulate/0f01.c:219-255`) calls `ops->rep_stos()` with 8 repetitions of 8 bytes and never looks at DF. `hvmemul_virtual_to_linear()` treats DF=1 with `reps > 1` as a backward string operation: `ASSERT(offset >= (reps - 1) * bytes_per_rep)` (971, compiled out) and a range check below the base (972-978). `hvmemul_rep_stos()` then stores downwards (2196-2198), so the guest's own `[base - 56, base + 8)` is zeroed instead of `[base, base + 64)`, with page permissions applied. CLZERO exists only on AMD and is emulated only for MMIO or write-protected targets. The effect is guest-local. The body is identical to r44 apart from the `x86_seg_sys` check.

## X43-0014-04: MMIO cache keyed by address and direction only

`hvmemul_find_mmio_cache()` (1103-1141) matches on `(gla, dir)`. A second access of the same instruction at the same linear address with a larger size finds the smaller entry. Debug builds stop at `ASSERT((offset + chunk) <= cache->size)` (1055). Release builds copy the rest from the zeroed cache buffer, which stays inside `cache->space` (checked at 1027), or, for a write, compare and crash the guest (1059-1060). The effect is guest-local.

## X43-0014-05: wrapping MMIO-cache guard in `linear_read()` / `linear_write()`

`addr + bytes <= start + cache->skip || addr >= start + cache->size` (1289-1291, 1349-1351) uses absolute unsigned sums, which wrap for an access split across the top of the address space. A replay can then choose the RAM path for a part that was handled as MMIO before, or the reverse. The worst case is the guest's own crash when the completed ioreq no longer matches (`hvmemul_do_io()` 236-244). The effect is guest-local.

## X43-0014-06: no 32-bit wrap after a page step

After a page step, `hvmemul_linear_to_phys()` (888) and `linear_read()`/`linear_write()` (1269, 1340) do not truncate the linear address to 32 bits. `hvmemul_map_linear_addr()` and `hvmemul_virtual_to_linear()` (977-978) do. In compatibility mode with a segment base that puts the range across 4 GiB, the second part is translated at `0x1_0000_0000` through the guest's own 4-level tables instead of at 0. Legacy 32-bit paging ignores the high bits. The effect is guest-local, under the guest's own permissions.

r43 also has a per-page loop in `hvmemul_linear_mmio_access()` (1187-1205) that r44 dropped. `linear_read()`/`linear_write()` split at page boundaries before they call it (1260-1272, 1331-1343), so the loop runs once. V-028-02 in VARIANTS.md adds one more site of this class.

## X43-0014-07: `ASSERT_UNREACHABLE()` on `-EPERM` in `hvmemul_acquire_page()`

`check_get_page_from_gfn()` (`common/memory.c`) returns `-EPERM` for a page whose type is not RAM, or is read-only when write access is wanted. `hvmemul_acquire_page()` (468-500) hits `ASSERT_UNREACHABLE()` (483) for it. Release builds compile that out and fall through to `X86EMUL_UNHANDLEABLE` (486-487), so the guest's own string I/O instruction is not emulated. Already recorded as V-PILOT-01 and kit 03-gnttab-eperm. The r44 twin is X44-0031-03.

## X43-0015-01: `hvmemul_rep_stos()` honours DF for CLZERO

This is the `rep_stos` side of X43-0014-03: `df` at 2123, the downward adjustment at 2196-2198. It is the same defect with the same effect.

## X43-0015-02: `hvmemul_read_cr()` without `array_access_nospec()`

`hvmemul_read_cr()` (2297-2327) reads `guest_cr[reg]` for `reg` 0, 2, 3 and 4 (2311) without `array_access_nospec()`. `reg` comes from the instruction encoding (0-15), so a mispredicted switch reads at most 120 bytes past `guest_cr[0]`, inside the same vCPU's structure, and the value is only stored to `*pval`. The direct MOV-from-CR path (`hvm_mov_from_cr()`) does use `array_access_nospec()`. This is speculation hardening only.

## X43-0015-03: `hvmemul_cache_op()` returns OKAY with an exception pending

For CLFLUSH, CLFLUSHOPT and CLWB, a failed `hvmemul_virtual_to_linear()` (2458-2463) raises #GP or #SS and returns `X86EMUL_EXCEPTION`. The function still returns `X86EMUL_OKAY` (2503) with `event_pending` set. Debug builds fail the wrapper's assertion that EXCEPTION and `event_pending` agree. Release builds complete the instruction without the fault. Only domains with `cache_flush_permitted()` (driver domains) get this far (2444). The effect is guest-local.

## X43-0015-04: Qubes patch 0301 sub-page read-only MMIO write path

`hvm_emulate_one_mmio()` (2872-2919) passes the faulting `gla` as `cr2` (2886) without checking `gla_valid`; on SVM it is `~0`. `mmio_ro_emulated_write()` (`arch/x86/mm.c:5233-5255`) compares the write's offset with it. `subpage_mmio_write_emulate()` then writes at the mapped page base without the offset (`mm.c:5188-5201`). The path is used only when Xen marks part of a page read-only. In r43 the only caller that does so is the XHCI debug console with `share=yes` (`drivers/char/xhci-dbc.c:1230`), which is off by default and documented as not security supported. Already recorded with live AMD and Intel runs in tracker `proofs/QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm` (backport 0308) and as audit C-01 / advisory 02/08. In r44 upstream `8f36bde2b2a1` replaced the path.

## X43-0016-01: INIT/SIPI tasklet against the freed emulation cache

Refuted. The finder's sequence needs the INIT/SIPI tasklet to run after `hvm_domain_relinquish_resources()` has freed the emulation cache (`hvm/hvm.c:748-749`). Three facts rule that out:

1. Only a running vCPU writing its ICR schedules the tasklet (`vlapic_ipi()`, `hvm/vlapic.c:507-518`). `domain_kill()` starts with `domain_pause()` (`common/domain.c:1019`), after which no vCPU of the domain runs.
2. The tasklet is queued on the sender's pCPU. That pCPU's next `schedule()` picks the idle vCPU because tasklet work is pending, so the tasklet runs as soon as the sender stops.
3. `hvm_domain_relinquish_resources()` is the last step of `domain_relinquish_resources()` (`arch/x86/domain.c:2540-2543`), after the preemptible release of all guest memory.

The cache is freed only there and on the vCPU-init error path (`hvm.c:1655`, before that vCPU ever ran). The tasklet is killed later, in `vlapic_destroy()` (`hvm.c:1682`, `vlapic.c:1705`). r44 and dev-qubes have the same structure.

## X43-0016-02: `hvmemul_write_cache()` overwrites a cached chunk

A read of more than 8 bytes is split into chunks. `hvmemul_read_cache()` gives up at the first chunk it misses (3185-3195), so `__hvm_copy()` reads all the bytes fresh and writes them back through `hvmemul_write_cache()` (3207-3247). That replaces any chunk cached earlier in the same instruction (3228-3233), for example a page-table entry from the walk. If another vCPU changed that memory in between, a replay after an ioreq sees a different value. The bounds hold (`max_ents` check at 3235). The effect is inconsistent emulation of the guest's own instruction.

## X43-0017-01: `XEN_DMOP_inject_event` values reach VM entry unchecked

`inject_event()` (`hvm/dm.c:301-322`) checks only the vCPU id, and stores the device model's type, vector, error code, `insn_len` and `cr2` as given. `hvm_do_resume()` injects them (`hvm.c:529-537`). On VMX, `vmx_inject_event()` writes `insn_len` into `VM_ENTRY_INSTRUCTION_LEN` (`hvm/vmx/vmx.c:2099`). A software interrupt with `insn_len` 0 is allowed on CPUs whose `IA32_VMX_MISC` bit 30 is set. If it is delivered through a task gate, the task-switch exit (4439-4457) calls `get_instruction_length()`, whose `BUG_ON(len < 1)` (3087) stops Xen in a release build.

This is the same as XV-004's needs-lab X44-0035-01. r43 has the same lines, and r43 is what Qubes 4.3 users run, so the lab run should use an r43 Intel host (perf3bm or perf2bm). The base record of the missing validation is EXP-U19-05 (tracker proof `xenproject__xen__hvm-s3-vioapic-dmop-hardening`). The attacker is the qube's stub domain, together with the guest it serves, since the target must run 32-bit protected-mode code with a task gate at the injected vector.

## X43-0018-01: `hvm_hap_nested_page_fault()` sub-page read-only MMIO branch

The hvm.c side of X43-0015-04: the `p2m_mmio_direct` write branch (2024-2030) accepts on `subpage_mmio_write_accept(mfn, gla)` without `npfec.gla_valid`. It is the same tracker record.

## X43-0018-02: `hvm_inject_event()` checks with ASSERT only

The error-code and vector checks in `hvm_inject_event()` (`hvm.c:1744`) are `ASSERT()`s, compiled out in release builds. The values come unchecked from `inject_event()`, as in X43-0017-01. It is the same defect and the same lab item.

## X43-0018-03: `_hvm_map_guest_frame()` leaves a stale tracking entry

For a permanent writable mapping, `_hvm_map_guest_frame()` adds a `hvm_write_map` entry to `d->arch.hvm.write_map.list` (2756-2769) before `__map_domain_page_global()` (2771). When that fails, it drops the page reference (2773) and returns NULL, but leaves the entry with its page pointer on the list. `hvm_mapped_guest_frames_mark_dirty()` (2824-2832) later marks that MFN dirty in the domain's own log-dirty bitmap. The leak is one small struct per failure.

The only callers with `permanent = 1` are nested virtualisation (`hvm/vmx/vvmx.c:798`, 823, 1794; `hvm/svm/nestedsvm.c:54`), which is off under Qubes defaults. dev-qubes has the same code. It is a code-note because the effect stays in the calling domain, behind a non-default feature.

## X43-0018-04: `hvm_unmap_guest_frame()` locks the page owner's list

`hvm_unmap_guest_frame()` takes `page_get_owner(page)` (2805) to find the `write_map` list, but `_hvm_map_guest_frame()` added the entry to `current->domain`'s list. For an ordinary RAM page these are the same domain. They differ only for a foreign page (`p2m_map_foreign`, which an HVM domain can hold only as the device model of another domain, a role dom0 assigns and Qubes never gives to an HVM domain) or a shared page (`CONFIG_MEM_SHARING` is off). In those cases a PV owner's `arch.pv` union member would be used as `arch.hvm`. The path also needs nested virtualisation (the only permanent mappers). dev-qubes has the same code. It is a code-note because it is real but reachable only with non-default features that dom0 configures.
