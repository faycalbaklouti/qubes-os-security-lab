# Bug-Class Audit Checklist: Chunk X43-0013 (`xen/common/xenoprof.c:1-977`, tree `r43`)

Scope reviewed: all 27 functions and surrounding definitions/macros in `/srv/lanes/xenwave/trees/r43/xen/common/xenoprof.c:1-977`, plus its compat re-inclusion wrapper `xen/common/compat/xenoprof.c:1-42`, headers (`xen/include/xen/xenoprof.h`, `xen/include/public/xenoprof.h`, `xen/arch/x86/include/asm/xenoprof.h`), hypercall dispatch table (`xen/include/hypercall-defs.c:269`), XSM dummy hook (`xen/include/xsm/dummy.h:268-273`), and direct callers/callees in `xen/arch/x86/mm.c`, `xen/common/memory.c`, `xen/common/page_alloc.c`, `xen/common/grant_table.c`, `xen/common/domain.c`, `xen/arch/x86/oprofile/`, and `xen/arch/x86/cpu/vpmu*.c`.

## a. Sizes, counts, and indices from a guest
- `alloc_xenoprof_struct()` (`xen/common/xenoprof.c:239-326`): Checked `nvcpu` count (lines 247-252), `max_bufsize = (MAX_OPROF_SHARED_PAGES * PAGE_SIZE) / nvcpu` (line 282), `max_max_samples = ((max_bufsize - bufsize) / i) + 1` (line 283), `(unsigned)max_samples > max_max_samples` clamp (line 284), `bufsize += (max_samples - 1) * i` (line 287), `npages = (nvcpu * bufsize - 1) / PAGE_SIZE + 1` (line 288), and `vcpu[v->vcpu_id]` indexing (lines 314-315, bounded by `d->max_vcpus` at line 261 and `i >= nvcpu` at line 321). Checked `max_samples == 0` (sets `event_size = 0` and shrinks `bufsize` to 48 bytes; `xenoprof_add_sample` line 540 rejects `head >= 0` for `size == 0`) and `nvcpu >= 4096` up to `MAX_VIRT_CPUS` (8192 in `xen/arch/x86/include/asm/config.h:294`), where `(max_bufsize - bufsize) / i + 1` becomes negative and converts to `unsigned` (`>= 0xfffffffeU`), disabling the clamp.
- `xenoprof_buf_space()` (`xen/common/xenoprof.c:522-525`) and callers `xenoprof_add_sample()` (lines 535-546) and `xenoprof_log_event()` (lines 610-612): Checked `event_head` and `event_tail` (`uint32_t` in guest-writable `xenoprof_buf` cast to signed `int`). `xenoprof_add_sample()` bounds both to `[0, size)` at line 540; `xenoprof_log_event()` lines 610-612 pass unvalidated values to `xenoprof_buf_space()`, permitting signed integer overflow.
- `set_active()` (lines 359-377) and `reset_active()` (lines 379-402): Checked `static unsigned int activated` (line 86) increment (line 374), decrement (line 395), and `if ( activated <= 0 )` check (line 398) against missing `active_ready[ind]` guards.
- `add_active_list()` (line 449) and `add_passive_list()` (line 469): Checked array bounds `adomains >= MAX_OPROF_DOMAINS` and `pdomains >= MAX_OPROF_DOMAINS` (25).
- `do_xenoprof_op()` (line 728): Checked `op < 0 || op > XENOPROF_last_op` (17). Checked `XENOPROF_set_backtrace` (line 934): copies unbounded `unsigned long backtrace_depth` (primary profiler only).
- `xenoprof_reset_buf()` (lines 172-180): Checked `j < d->max_vcpus` against `xzalloc_array(struct xenoprof_vcpu, d->max_vcpus)` at line 261.
- Leads: `X43-0013-06`, `X43-0013-07`, `X43-0013-10`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- `xenoprof_add_sample()` (lines 540-550): Checked `head` read from guest-writable `buf->event_head` and bounds-checked at line 540 before indexing `buf->event_log[head]` at lines 548-550. `array_index_nospec()` is not used there, unlike guest-indexed arrays in `xen/common/grant_table.c`, `xen/common/argo.c`, and `xen/common/event_channel.c`; the indexed accesses at lines 548-550 are stores rather than loads.
- `do_xenoprof_op()` (lines 728-746): Checked `op` range check at line 728 and `NONPRIV_OP(op)` check at line 734 before `switch (op)` at line 746; `spin_lock(&xenoprof_lock)` at line 744 executes an atomic RMW serializing instruction before the switch jump.
- Leads: none.

## c. Guest memory read twice (double fetch), `copy_from_guest` / `copy_to_guest` / `__copy_*`, and `guest_handle_okay`
- Checked all guest-handle copies in the file:
  - `add_passive_list()` (lines 472, 508): `copy_from_guest(&passive, arg, 1)` validates handle range before matching `__copy_to_guest(arg, &passive, 1)` of the same 24-byte struct.
  - `xenoprof_op_init()` (lines 652, 671): `copy_from_guest(&xenoprof_init, arg, 1)` validates handle range before matching `__copy_to_guest(arg, &xenoprof_init, 1)`.
  - `xenoprof_op_get_buffer()` (lines 684, 716): `copy_from_guest(&xenoprof_get_buffer, arg, 1)` validates handle range before matching `__copy_to_guest(arg, &xenoprof_get_buffer, 1)`.
  - `do_xenoprof_op()` `XENOPROF_set_active` (line 782): single `copy_from_guest(&domid, arg, 1)`.
  - `do_xenoprof_op()` `XENOPROF_set_backtrace` (line 934): single `copy_from_guest(&backtrace_depth, arg, 1)`.
- Checked shared-memory ring fetches (`xenoprof_buf()` macro using `ACCESS_ONCE`, lines 47-49):
  - `xenoprof_add_sample()` (lines 535-537): single `ACCESS_ONCE` fetch of `event_head` and `event_tail` into local variables; `size` read from hypervisor-private `v->event_size`.
  - `xenoprof_log_event()` (lines 610-612, 620, 625): fetches `event_head` and `event_tail` at lines 610-611 for `xenoprof_buf_space()` without validation, then `xenoprof_add_sample()` re-fetches and validates them at lines 535-540.
- Leads: `X43-0013-10`.

## d. Locking, lock order, RCU, teardown races, and use-after-free
- `share_xenoprof_page_with_guest()` (lines 184-206): Checked synchronization with `put_page()` (`xen/arch/x86/mm.c:2520-2539`), `cleanup_page_mappings()` (`xen/arch/x86/mm.c:2465-2515`), `free_domheap_pages()` (`xen/common/page_alloc.c:2494-2514`), `share_xen_page_with_guest()` (`xen/arch/x86/mm.c:487-518`), `guest_remove_page()` (`xen/common/memory.c:315-456`), and `get_paged_frame()` / `unmap_common_complete()` (`xen/common/grant_table.c:498-533,1640,1659`). Found unsynchronized check of `page->count_info` at line 193 followed by `page_set_owner(page, NULL)` at line 199 and `share_xen_page_with_guest()` at line 203 racing with concurrent `put_page()` -> `free_domheap_pages()`.
- `alloc_xenoprof_struct()` (lines 254-297) vs lockless NMI readers `is_active()` (lines 131-135), `is_passive()` (lines 137-141), `is_profiled()` (lines 143-146), and `xenoprof_log_event()` (lines 582-642): Checked `d->xenoprof` publication order and error cleanup at lines 264-265 and 294-295, where `xfree(d->xenoprof)` runs before `d->xenoprof = NULL`.
- `free_xenoprof_pages()` (lines 328-346): Checked caller `complete_domain_destroy()` (`xen/common/domain.c:1210`) against vCPU teardown (line 1195) and domain reference lifetime (`d->xenheap_pages` / `add_passive_list` error path).
- Lock ordering: Checked `xenoprof_lock` (line 56, acquired at line 744) and `pmu_owner_lock` (line 58, acquired in `acquire_pmu_ownership` line 102 and `release_pmu_ownership` line 123). Order is always `xenoprof_lock` -> `pmu_owner_lock`; no inverse acquisition exists. Checked `xenoprof_lock` held across `printk` (line 167), `alloc_xenheap_pages` (line 290), and guest copies.
- Leads: `X43-0013-01`, `X43-0013-08`, `X43-0013-09`.

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grant counts, PMU ownership)
- Domain references (`get_domain_by_id` at lines 452, 475; `put_domain` at lines 396, 438, 484, 494, 510): Checked `add_active_list()`, `reset_active()`, `reset_active_list()`, `add_passive_list()`, `reset_passive_list()`, and `XENOPROF_shutdown`. Found `put_domain()` leaks in `reset_active_list()` (lines 423-425 skip `active_ready[i] == 0`), `reset_active()` (lines 398-399 zero `adomains` while unready entries remain), and `XENOPROF_shutdown` (lines 922-923 zero `adomains` without releasing `active_domains[]` or `passive_domains[]`).
- Page references (`share_xen_page_with_guest` at line 203; `put_page_alloc_ref` at line 219): Checked `add_passive_list()` error path at lines 508-512 (calls `put_domain(d)` without calling `unshare_xenoprof_page_with_guest`), `xenoprof_op_get_buffer()` error path at line 716, and `share_xenoprof_page_with_guest()` vs `free_domheap_pages()` (`d->xenpage_list` and `d->xenheap_pages`).
- PMU ownership (`acquire_pmu_ownership` lines 100-119, 756; `release_pmu_ownership` lines 121-129, 901): Checked `pmu_hvm_refcount` pairing in `vpmu_amd.c` and `vpmu_intel.c`, missing rollback on `XENOPROF_get_buffer` failure or non-active call (lines 756-762), and premature release by a single active domain in `XENOPROF_disable_virq` (line 901).
- Leads: `X43-0013-01`, `X43-0013-03`, `X43-0013-05`, `X43-0013-06`, `X43-0013-09`.

## f. Error paths that leave state half-updated
- `share_xenoprof_page_with_guest()` (lines 189-200): Clears `page_set_owner(page, NULL)` on pages `0..i-1` before checking page `i` and returning `-EBUSY`.
- `xenoprof_op_get_buffer()` (lines 697-703, 716): Overwrites `d->xenoprof->domain_type = XENOPROF_DOMAIN_IGNORED` at line 698 before `share_xenoprof_page_with_guest()` fails with `-EBUSY` at line 700; does not unshare pages if `__copy_to_guest()` fails at line 716.
- `add_passive_list()` (lines 489-512): Shares pages and sets `domain_type = XENOPROF_DOMAIN_PASSIVE` before `__copy_to_guest()`, then only calls `put_domain(d)` on `-EFAULT`.
- `alloc_xenoprof_struct()` (lines 254-297): Publishes `d->xenoprof` before sub-allocations succeed and calls `xfree(d->xenoprof)` before setting `d->xenoprof = NULL`.
- `do_xenoprof_op()` `XENOPROF_get_buffer` (lines 756-762): Acquires `PMU_OWNER_XENOPROF` before `xenoprof_op_get_buffer()` and does not release it on error.
- `xenoprof_op_init()` (lines 668-671): Sets `xenoprof_primary_profiler = current->domain` before `__copy_to_guest()` check (only when `is_hardware_domain(d)` is true).
- Leads: `X43-0013-01`, `X43-0013-03`, `X43-0013-04`, `X43-0013-05`, `X43-0013-08`, `X43-0013-09`.

## g. Hypercall continuations and preemption
- Checked all loops across all 27 functions: `active_index` (352), `reset_active_list` (423), `reset_passive_list` (435), and `XENOPROF_stop` (876) are bounded by `MAX_OPROF_DOMAINS` (25); `share_xenoprof_page_with_guest` (189, 202), `unshare_xenoprof_page_with_guest` (214), `xenoprof_shared_gmfn_with_guest` (229), and `alloc_xenoprof_struct` `clear_page` loop (299) are bounded by `MAX_OPROF_SHARED_PAGES` (32, except under the `nvcpu >= 4096` wrap in `X43-0013-07`); `xenoprof_reset_buf` (172) and `alloc_xenoprof_struct` (248, 309) are bounded by `d->max_vcpus` (1 for Qubes PV64 stub domains). No hypercall continuations exist in this file.
- Leads: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`, and unratelimited `printk()`
- Grepped `xen/common/xenoprof.c` for `ASSERT`, `BUG`, `domain_crash`, `panic`, and `printk`:
  - `BUG_ON(page_get_owner(page) != current->domain)` at `unshare_xenoprof_page_with_guest()` line 218: Checked reachability via `XENOPROF_disable_virq` (line 900) after passive-to-active transition without `get_buffer` or after partial `-EBUSY` clearing page 0's owner in `share_xenoprof_page_with_guest()` line 199.
  - `BUG_ON(page_get_owner(maddr_to_page(maddr)) != d)` at `xenoprof_shared_gmfn_with_guest()` line 231: Only called right after `share_xenoprof_page_with_guest(d, ...)` succeeds for `paging_mode_translate(d)` domains (and `xenoprof_op` is not in the HVM hypercall table).
  - Bare `printk()` at `xenoprof_reset_buf()` line 167 (`XENLOG_DEFAULT = 2 < XENLOG_LOWER_THRESHOLD = 3` in release builds per `xen/drivers/char/console.c:139,152,815,820`): Directly reachable by any PV64 domain via `XENOPROF_enable_virq` line 848 while holding `xenoprof_lock`.
  - Bare `printk()` at `alloc_xenoprof_struct()` lines 257 and 266: Fires only on hypervisor `xzalloc` OOM.
  - `printk(XENLOG_G_INFO ...)` at line 195 and `gdprintk(...)` at lines 233, 730, 736, 959: Guest-ratelimited or debug-only.
  - No `ASSERT()`, `domain_crash()`, or `panic()` calls exist in the file.
- Leads: `X43-0013-02`, `X43-0013-04`.

## i. Data copied to a guest that was not fully initialised
- Checked every structure copied out via `__copy_to_guest`:
  - `struct xenoprof_passive` (`add_passive_list`, lines 465, 472, 508): 24 bytes including 2 padding bytes after `uint16_t domain_id`; fully overwritten from guest by `copy_from_guest()` at line 472 before `__copy_to_guest()`.
  - `struct xenoprof_init` (`xenoprof_op_init`, lines 649, 652, 671): 72 bytes including `cpu_type[64]`; fully overwritten from guest by `copy_from_guest()` at line 652 before `strlcpy` and `__copy_to_guest()`.
  - `struct xenoprof_get_buffer` (`xenoprof_op_get_buffer`, lines 680, 684, 716): 24 bytes (64-bit, 4 padding bytes after `bufsize`) / 20 bytes (compat); fully overwritten from guest by `copy_from_guest()` at line 684 before `__copy_to_guest()`.
- Checked shared xenheap buffer `rawbuf` (`alloc_xenoprof_struct`, lines 290, 299-300): All `npages` shared with the guest are zeroed with `clear_page()` (XSA-313 fix `0763a7ebfcda`); `event_log` struct writes at lines 548-550 only update fields in already-zeroed pages.
- Checked `__pa(d->xenoprof->rawbuf)` returned in `xenoprof_get_buffer.buf_gmaddr` (line 710): Exposes the machine physical address of Xen's xenheap allocation to any unprivileged PV64 domain.
- Leads: `X43-0013-03`.

## j. 32-bit compat translation, PV/HVM/PVH differences, and state of other vCPUs
- Compat translation (`xen/common/compat/xenoprof.c:1-42`, re-included at `xen/common/xenoprof.c:964-967`): Checked `CONFIG_COMPAT=y` and `# CONFIG_PV32 is not set` in `r43/xen/.config` against `xen/include/hypercall-defs.c:215,269`. `compat_xenoprof_op` and `compat_oprof_op_get_buffer` are compiled into `xen-syms` (`built=yes`) but have no hypercall table entry when `CONFIG_PV32` is disabled. Also noted that `XENOPROF_set_backtrace` (line 934) copies `sizeof(unsigned long)` (8 bytes) from a 32-bit compat handle if `CONFIG_PV32` were enabled.
- PV vs HVM/PVH reachability (`xen/include/hypercall-defs.c:229,269`): `xenoprof_op` is `pv32=compat`, `pv64=do`, `hvm32=-`, `hvm64=-`, `arm=-`. HVM and PVH qubes cannot call `do_xenoprof_op`; PV64 domains (including Qubes PV64 device-model stub domains `sys-net-dm`, `sys-usb-dm`, and every HVM qube's stubdom) can call it directly. Checked against `scope.tsv`: `scope.tsv` omits the PV-only restriction and incorrectly states that xenoprof's active/passive lists gate each op (they do not gate `XENOPROF_init`, `XENOPROF_get_buffer`, or `xenoprof_reset_buf()` in `XENOPROF_enable_virq`).
- State of other vCPUs / peer domains: Checked `alloc_xenoprof_struct()` `for_each_vcpu` loop (line 321 `i >= nvcpu` guard), concurrent `put_page()` from another pCPU vs `share_xenoprof_page_with_guest()`, and concurrent NMI on another vCPU vs `alloc_xenoprof_struct()` error path.
- Leads: `X43-0013-01`, `X43-0013-08`.

## k. XSM privilege checks
- `do_xenoprof_op()` (lines 734-742): Calls `xsm_profile(XSM_HOOK, current->domain, op)` at line 740. With `# CONFIG_XSM is not set` in `r43/xen/.config`, `xen/include/xsm/dummy.h:268-273` uses `XSM_HOOK` and always returns `0`.
- Privilege enforcement relies solely on `NONPRIV_OP(op)` (lines 719-722) and `current->domain != xenoprof_primary_profiler` (line 734), with `xenoprof_primary_profiler` restricted to `is_hardware_domain(d)` (line 667).
- Checked all four `NONPRIV_OP` ops (`XENOPROF_init`, `XENOPROF_get_buffer`, `XENOPROF_enable_virq`, `XENOPROF_disable_virq`) for privilege escapes by a PV64 stub domain: `XENOPROF_get_buffer` mutates global `pmu_owner` and allocates xenheap pages without active-list membership; `XENOPROF_enable_virq` calls `xenoprof_reset_buf()` before checking active-list membership.
- Leads: `X43-0013-01`, `X43-0013-02`, `X43-0013-03`.

## l. Chunk's own XSA history (`XSA-146`, `XSA-151`, `XSA-152`, `XSA-313`)
- Checked all four historical XSAs listed in `xsa-history.tsv` via `git show` on `/srv/qubes-lab/repos/xen`:
  - `XSA-146` / `XSA-152` (`95e7415843b9`, rate-limiting guest-reachable `printk` in `do_xenoprof_op`): Converted `do_xenoprof_op()` lines 730, 736, 959 to `gdprintk(XENLOG_DEBUG, ...)`, but missed the bare `printk()` in `xenoprof_reset_buf()` line 167 (directly reachable via `XENOPROF_enable_virq` line 848) and OOM `printk()`s at lines 257, 266.
  - `XSA-151` (`6e97c4b37386`, freeing `d->xenoprof->vcpu` on error/teardown): Fixed `d->xenoprof->vcpu` at lines 293 and 343, while the same leak class persists for `get_domain()` references in `reset_active_list()` (lines 423-425), `reset_active()` (lines 398-399), and `XENOPROF_shutdown` (lines 920-927), and for shared pages on error in `add_passive_list()` (lines 508-512).
  - `XSA-313` (`0763a7ebfcda` clearing `rawbuf`, `50ef9a3cb2` single-fetching shared buffer head/tail and storing private `v->event_size`, and follow-up `7f6a6e8c0a` reordering `domain_type = XENOPROF_DOMAIN_IGNORED`): `0763a7ebfcda` is complete for all `npages` shared; `50ef9a3cb2` left `xenoprof_log_event()` lines 610-612 calling `xenoprof_buf_space()` on unvalidated guest `event_head`/`event_tail`; follow-up `7f6a6e8c0a` introduced the line 698 `domain_type` clobber before `share_xenoprof_page_with_guest()` `-EBUSY`, allowing `XENOPROF_disable_virq` profiling-guard bypass.
- Leads: `X43-0013-02`, `X43-0013-05`, `X43-0013-06`, `X43-0013-09`, `X43-0013-10`.
