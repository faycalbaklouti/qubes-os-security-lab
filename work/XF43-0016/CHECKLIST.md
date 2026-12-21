# Checklist for X43-0016 (`xen/arch/x86/hvm/emulate.c:2920-3257`, tree `r43`)

Scope note cross-check against `scope.tsv`: `scope.tsv` describes `xen/arch/x86/hvm/emulate.c` as class G reached by every HVM or PVH qube with nested virtualisation and vPMU off by default. For this chunk (`2920-3257`), 11 of 12 functions execute for every HVM and PVH qube (10 on runtime emulation/VM-exit paths and `hvmemul_cache_init` during dom0 vCPU creation), while `hvm_emulate_one_vm_event` (`2921-2981`) is unreachable under Qubes OS defaults because both callers (`hvm_vm_event_do_resume` at `xen/arch/x86/hvm/vm_event.c:91` and `p2m_mem_access_check` at `xen/arch/x86/mm/mem_access.c:210`) require `v->arch.vm_event` or `d->vm_event_monitor` enabled via `XEN_DOMCTL_vm_event_op` / `XEN_DOMCTL_monitor_op`, which require `XSM_PRIV` (`xen/include/xsm/dummy.h:171`) and are never configured by Qubes dom0.

## a. Sizes, counts, and indices from a guest
- `hvm_emulate_one_vm_event` (`2921-2981`): checked `BUILD_BUG_ON(sizeof(hvio->mmio_insn) != sizeof(curr->arch.vm_event->emul.insn.data))` (`2939-2940`) and `memcpy` size `sizeof(hvio->mmio_insn)` (`2947-2949`); unreachable under Qubes defaults.
- `hvm_emulate_init_once` (`2983-3001`): checked `memset(hvmemul_ctxt, 0, sizeof(*hvmemul_ctxt))` (`2990`) and constant segment arguments `x86_seg_cs` (`2994`) and `x86_seg_ss` (`2995`).
- `hvm_emulate_init_per_insn` (`3003-3054`): checked `insn_bytes` copy (`3025-3029`) against all callers (`_hvm_emulate_one` at `emulate.c:2791`, `svm_get_insn_len` at `svm/emulate.c:75`, `svm_get_task_switch_insn_len` at `svm/emulate.c:120`) and every writer of `hvio->mmio_insn_bytes` (`emulate.c:159,2812,2819-2821,2939,2947`), plus `hvmemul_insn_fetch` (`emulate.c:1449-1450`) and `svm_get_insn_bytes` (`svm/svm.c:845-851,2762,2995`: `guest_ins_len & 0xf <= 15`, `MAX_INST_LEN = 15 <= 16`). Checked 16-byte prefetch sizing (`3039-3050`) against `sizeof(hvmemul_ctxt->insn_buf)` (`16`, `include/asm/hvm/emulate.h:34`).
- `hvm_emulate_writeback` (`3056-3071`): checked `find_first_bit`/`find_next_bit` bound `ARRAY_SIZE(hvmemul_ctxt->seg_reg)` (`10`, matching `x86_seg_es..x86_seg_idtr` `0..9`), `seg + 1 <= 10`, and all writers of `seg_reg_dirty` (`emulate.c:2261`, `vmx/realmode.c:39,224-226`).
- `hvmemul_get_seg_reg` (`3077-3089`): checked `unsigned int idx = seg;` and `if ( idx >= ARRAY_SIZE(hvmemul_ctxt->seg_reg) )` (`3081-3084`) handling negative or out-of-range enum values before `__test_and_set_bit` and `seg_reg[idx]`.
- `guest_x86_mode_to_str` (`3091-3102`): pure `switch ( mode )` with `default`.
- `hvm_dump_emulation_state` (`3104-3116`): checked `hvmemul_ctxt->insn_buf_bytes` (`<= 16`) passed to `%*ph` (`vsprintf.c:347-350` clamps `0..64`).
- `hvmemul_cache_init` (`3118-3155`): checked compile-time constant sizing `nents = 16 * 2 * (CONFIG_PAGING_LEVELS + 1) + MAX_INST_LEN * (CONFIG_PAGING_LEVELS + 1) = 235`, `nents + 1 = 236`, `max_bytes = 64` (matching `hvmemul_phys_mmio_access` check `offset + size > cache->space` at `emulate.c:1027` and max MMIO operand size `64` in `x86_emulate`).
- `hvmemul_cache_disable` (`3157-3165`) and `hvmemul_cache_restore` (`3167-3173`): checked `cache->max_ents + 1` (`236`) cannot overflow `unsigned int`.
- `hvmemul_read_cache` (`3175-3205`) and `hvmemul_write_cache` (`3207-3247`): checked `while ( size > sizeof(cache->ents->data) )` chunk calculation `i = (gpa & 7) ? (-gpa & 7) : 8` (`1 <= i <= 8 < size`, strictly decreasing `size`, max recursion depth 1), loop bound `i < cache->num_ents <= cache->max_ents` (`3182,3197,3214,3228`), overflow guard `i >= cache->max_ents` (`3235`), `memcpy` length `size <= 8 == sizeof(ents->data)` (`3200,3231,3244`), and 52-bit `paddr_t gpa:PADDR_BITS` bitfield (`emulate.c:51`, `page-bits.h:23`) against `guest_l*e_rsvd_bits` / `hvm_set_cr3` / `hvm_translate_get_page`.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in `2920-3257`:
  - `hvm_emulate_init_per_insn` (`3013,3018,3020,3036,3041,3045`): constant indices `x86_seg_cs` (`1`) and `x86_seg_ss` (`2`).
  - `hvm_emulate_writeback` (`3066`): `seg` comes from `find_first_bit`/`find_next_bit` over internal dirty bitmap bounded by `10`.
  - `hvmemul_get_seg_reg` (`3081-3088`): `idx` comes from `enum x86_segment` produced by `x86_emulate` (`0..10`), not an arbitrary guest integer offset; compared against `hvmemul_write_segment` (`emulate.c:2261-2266`), which uses the same bounds check without `array_index_nospec()`.
  - `hvmemul_cache_init` (`3145-3152`): constant loop `0..2`.
  - `hvmemul_read_cache` (`3197-3202`) and `hvmemul_write_cache` (`3228-3246`): `i` is a linear scan counter `0..cache->num_ents - 1`, not a guest-supplied array index.
- Leads produced: none.

## c. Double fetch, use after check without private copy, and guest handle copies
- Checked all functions in `2920-3257` for `copy_from_guest` / `copy_to_guest` / `__copy_*` / `guest_handle_okay`: none are used in this chunk.
- `hvm_emulate_init_per_insn` (`3039-3050`): copies up to 16 guest code bytes once via `hvm_copy_from_guest_linear` into stack-local `hvmemul_ctxt->insn_buf` (falling back to `insn_buf_bytes = 0` on error so `hvmemul_insn_fetch` fetches once on demand).
- `hvmemul_read_cache` (`3175-3205`) and `hvmemul_write_cache` (`3207-3247`) paired with `__hvm_copy` (`xen/arch/x86/hvm/hvm.c:3406-3415`): when a read with `size > 8` hits on an earlier 1..8-byte sub-chunk in `hvmemul_read_cache` (`3185-3195`) and misses on a later sub-chunk, `hvmemul_read_cache` returns `false`, `__hvm_copy` re-fetches all `count` bytes from live guest RAM (double-fetching the already-cached sub-chunk), and `hvmemul_write_cache` (`3217-3233`) overwrites the previously cached `cache->ents[i].data` entry with the newly fetched live data instead of preserving the first-pass snapshot.
- Leads produced: `X43-0016-02`.

## d. Locking, teardown races, RCU, and use-after-free
- Checked lifecycle and synchronization of `v->arch.hvm.hvm_io.cache` across `hvmemul_cache_init` (`3118-3155`), `hvmemul_cache_disable` (`3157-3165`), `hvmemul_cache_restore` (`3167-3173`), `hvmemul_read_cache` (`3175-3205`), `hvmemul_write_cache` (`3207-3247`), and `hvmemul_cache_destroy` (`include/asm/hvm/emulate.h:120-127`):
  - `hvm_domain_relinquish_resources` (`xen/arch/x86/hvm/hvm.c:748-749`, called from `domain_kill` -> `domain_relinquish_resources` at `xen/arch/x86/domain.c:2543`) frees and NULLs `v->arch.hvm.hvm_io.cache` via `hvmemul_cache_destroy(v)` without taking `domain_lock(d)` and without killing `vlapic->init_sipi.tasklet`.
  - `tasklet_kill(&vlapic->init_sipi.tasklet)` only runs later in `vlapic_destroy` (`xen/arch/x86/hvm/vlapic.c:1705`) <- `hvm_vcpu_destroy` (`hvm.c:1682`) <- `complete_domain_destroy` (RCU callback after `d->refcnt == 0`).
  - Guest-triggered `vlapic_init_sipi_action` (`vlapic.c:317-338`) does not check `origin->domain->is_dying` and calls `vlapic_init_sipi_one` (`vlapic.c:273-315`) -> `hvmemul_cancel(target)` (`vlapic.c:312`, `emulate.c:163`) -> `hvmemul_cache_disable(target)` (`emulate.c:3157-3165`), which unconditionally dereferences `v->arch.hvm.hvm_io.cache` (`cache->num_ents` and `cache->max_ents`), causing a Ring-0 NULL dereference or xenheap UAF write during domain teardown.
  - Checked all other callers of `hvmemul_cache_disable`, `hvmemul_cache_restore`, `hvmemul_read_cache`, and `hvmemul_write_cache`: guest-reachable runtime callers (`_hvm_emulate_one`, `hvmemul_rep_movs`, `hvm_task_switch`, `hvm_hypercall`, `hvm_process_io_intercept`, `msix_write_completion`, `hvm_copy_from_guest_*`, `guest_walk_tables` via `current`) execute on `current` while the domain is alive and are serialized by `domain_pause(d)` before `hvm_domain_relinquish_resources(d)`. Cross-vCPU callers `XEN_DOMCTL_setvcpucontext`/`sethvmcontext`/`setvcpuextstate`/`gdbsx` are dom0-only (`XSM_PRIV`), and `show_hvm_stack` via `keyhandler.c:235` only targets `hardware_domain`.
- Checked stack-local `struct hvm_emulate_ctxt` functions (`hvm_emulate_init_once`, `hvm_emulate_init_per_insn`, `hvm_emulate_writeback`, `hvmemul_get_seg_reg`, `hvm_dump_emulation_state`): operate only on `current` and caller-stack state; no shared lock or RCU object is held across them.
- Leads produced: `X43-0016-01`.

## e. Reference counts
- Checked every function in `2920-3257` for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, and grant refs: none acquire or release domain, page, or grant references directly.
- Checked `hvm_emulate_init_per_insn` (`3047`): calls `hvm_copy_from_guest_linear` -> `__hvm_copy` (`hvm.c:3386-3432`), which pairs `hvm_translate_get_page` with `put_page` on every path.
- Checked `hvmemul_cache_init` (`3135-3152`): xenheap allocations on partial `-ENOMEM` failure (`3137, 3150`) are freed by sole caller `hvm_vcpu_initialise` (`hvm.c:1616-1618, 1654-1655`) via `hvmemul_cache_destroy(v)` (`XFREE`).
- Leads produced: none.

## f. Error paths leaving state half-updated
- `hvm_emulate_one_vm_event` (`2957-2980`): `X86EMUL_RETRY` and monitor-handled `X86EMUL_UNIMPLEMENTED` return without `hvm_emulate_writeback`; `X86EMUL_UNHANDLEABLE` / `X86EMUL_EXCEPTION` inject events and write back; unreachable under Qubes defaults.
- `hvm_emulate_init_per_insn` (`3039-3050`): if `hvm_virtual_to_linear_addr` or `hvm_copy_from_guest_linear` fails midway through 16 bytes, `insn_buf_bytes` is set to `0`, preventing callers (`hvmemul_insn_fetch`, `hvm_dump_emulation_state`, `_hvm_emulate_one`) from reading partial `insn_buf` contents.
- `hvmemul_get_seg_reg` (`3083-3087`): returns `ERR_PTR(-X86EMUL_UNHANDLEABLE)` before setting `seg_reg_accessed`; all variable-segment callers (`emulate.c:962, 2244`) check `IS_ERR()`.
- `hvmemul_cache_init` (`3135-3152`): partial allocation error leaves allocated pointers stored in `v->arch.hvm.hvm_io` so `hvm_vcpu_initialise` `fail4:` -> `hvmemul_cache_destroy(v)` cleans them up.
- `hvmemul_read_cache` (`3185-3195`): a multi-chunk miss after an earlier chunk hit leaves earlier bytes written in `buffer`, then returns `false`; sole `> 8`-byte caller `__hvm_copy` (`hvm.c:3407-3414`) overwrites all `count` bytes from guest memory before calling `hvmemul_write_cache` (which triggers `X43-0016-02`).
- `hvmemul_write_cache` (`3217-3246`): on `i >= cache->max_ents`, calls `domain_crash(v->domain)` and returns without incrementing `num_ents` beyond `max_ents`.
- Leads produced: `X43-0016-02`.

## g. Hypercall continuations and preemption / unbounded work
- No hypercall continuations in `2920-3257`.
- Checked all loops in the chunk for boundedness:
  - `hvm_emulate_writeback` (`3064-3070`): at most 10 iterations (`ARRAY_SIZE(seg_reg)`).
  - `hvmemul_cache_init` (`3145-3152`): 3 iterations (`ARRAY_SIZE(mmio_cache)`).
  - `hvmemul_read_cache` (`3185-3202`) and `hvmemul_write_cache` (`3217-3233`): outer `while` divides `size` by up to 8 (caller `__hvm_copy` caps `count <= PAGE_SIZE`, `hvmemul_read` caps operand `<= 64` bytes, `guest_walk_tables` passes 4 or 8 bytes), inner `for` bounded by `cache->num_ents <= 235`.
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- Checked `# CONFIG_DEBUG is not set` in `r43/xen/.config` (`ASSERT` / `ASSERT_UNREACHABLE` compile out in Qubes release builds):
  - `emulate.c:2941`: `ASSERT(!hvio->mmio_insn_bytes)` in `hvm_emulate_one_vm_event` (unreachable under Qubes defaults).
  - `emulate.c:3171`: `ASSERT(cache->num_ents > cache->max_ents)` in `hvmemul_cache_restore`; verified all 6 callers (`emulate.c:2077`, `hvm.c:3271`, `hypercall.c:140,178`, `intercept.c:184`, `vmsi.c:826`) pair `hvmemul_cache_disable` and `hvmemul_cache_restore` in the same frame with no re-enable between them.
  - `emulate.c:3237`: `domain_crash(v->domain)` in `hvmemul_write_cache` when `i >= cache->max_ents`; only reachable on `v == current` (self-crash only, cannot crash host or another domain) and still stops OOB write in release builds.
  - Checked downstream `ASSERT_UNREACHABLE()` (`emulate.c:1036`) and `ASSERT` (`emulate.c:1055,1064`) in `hvmemul_phys_mmio_access` reachable in debug builds when `X43-0016-02` overwrites a cached PTE between pass 1 and replay.
  - Checked `hvmemul_cache_disable` (`3159-3162`): unhandled Ring-0 NULL dereference / UAF crashes the host in both release and debug builds (`X43-0016-01`).
  - No `BUG()`, `BUG_ON()`, or `panic()` in `2920-3257`.
- Leads produced: `X43-0016-01`, `X43-0016-02`.

## i. Uninitialized data copied to a guest
- `hvm_emulate_one_vm_event` (`2924`) and `hvm_emulate_init_once` (`2990`): full zero-initialization of `struct hvm_emulate_ctxt`.
- `hvmemul_cache_init` (`3135, 3148`): uses `xmalloc_flex_struct` (unzeroed), but `cache->ents[]` entries are only read for `i < cache->num_ents` with exact `size == cache->ents[i].size` matching bytes written by `hvmemul_write_cache` (`3244`), and `mmio_cache[i]->buffer` is zeroed by `hvmemul_find_mmio_cache` (`emulate.c:1133`) before first use.
- `hvmemul_read_cache` (`3200`): copies only `size` initialized bytes from `cache->ents[i].data` into internal Xen buffers.
- No uninitialized padding or stack/heap data is copied to a guest in `2920-3257`.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- `CONFIG_PV32` is disabled in `r43/xen/.config`; no 32-bit compat hypercall translation lives in `2920-3257`.
- PV vs HVM vs PVH: `hvmemul_read_cache` (`3182`) and `hvmemul_write_cache` (`3214`) check `!is_hvm_vcpu(v)` so PV64 stub domains safely return without dereferencing `v->arch.hvm.hvm_io.cache`. Both HVM and PVH guests satisfy `is_hvm_domain(d)` and `has_vlapic(d)` (`X86_EMU_LAPIC`, `xen/arch/x86/domain.c:755-760`, `tools/libs/light/libxl_x86.c:11,16`), so both reach `X43-0016-01` and `X43-0016-02`.
- Guest mode widths: `hvm_emulate_init_per_insn` (`3010-3021`) correctly sets 64/64 for long mode `cs.l` and `cs.db`/`ss.db`-based 32/16 widths for compat/protected/real/vm86 modes.
- Other vCPUs: `vlapic_init_sipi_action` iterates `for_each_vcpu` calling `hvmemul_cancel(target)` -> `hvmemul_cache_disable(target)` while another pCPU executes `domain_kill` -> `hvm_domain_relinquish_resources` -> `hvmemul_cache_destroy` (`X43-0016-01`); concurrent guest vCPU RAM mutation between first read and >8-byte read drives `X43-0016-02`.
- Leads produced: `X43-0016-01`, `X43-0016-02`.

## k. XSM checks for stub domain or driver domain
- Checked `hvm_emulate_one_vm_event` (`2921-2981`): gated behind `XEN_DOMCTL_vm_event_op` and `XEN_DOMCTL_monitor_op`, both enforced as `XSM_PRIV` by `xsm_domctl` (`xen/include/xsm/dummy.h:170-171`), rejecting HVM/PVH guests, PV stub domains (`XSM_DM_PRIV`), and driver domains.
- Remaining 11 functions are internal HVM emulation/cache helpers with no XSM privilege checks; `hvmemul_cache_init` is only reachable via dom0 vCPU creation (`XEN_DOMCTL_max_vcpus`, `XSM_PRIV`).
- Leads produced: none.

## l. Chunk's own XSA history (`XSA-190`, `XSA-203`, `XSA-239`, `XSA-491`, `XSA-510`) and Qubes patch `0301`
- Checked all five historical XSAs listed in `xsa-history.tsv` for `xen/arch/x86/hvm/emulate.c` against lines `2920-3257`:
  - `XSA-190` (`3ab81e01104d`, CR0.TS/EM in `hvmemul_get_fpu`): fixed outside this chunk; no FPU state access exists in `2920-3257`.
  - `XSA-203` (`74dcd0ce6f4f`, missing NULL check on `hvm_funcs.altp2m_vcpu_emulate_vmfunc`): verified every `hvm_funcs.*` hook called from `2920-3257` (`get_interrupt_shadow`, `get_segment_register`, `set_segment_register`, `guest_x86_mode` implemented in both `vmx.c:2765-2772` and `svm.c:2433-2438`; `get_insn_bytes` NULL-checked in `hvm.h:572`). The same missing-NULL-check / torn-down-pointer class recurs on `v->arch.hvm.hvm_io.cache` in `hvmemul_cache_disable` (`X43-0016-01`).
  - `XSA-239` (`0d4732ac29b6`, uninitialized variable on partial emulation access): checked all stack/heap buffers in `2920-3257` (`hvmemul_ctxt` zeroed by `memset`, `cache->ents[].data` only read for exact `size`, `mmio_cache->buffer` zeroed by `hvmemul_find_mmio_cache`).
  - `XSA-491` (`7787f8e9396d`, missing lock / concurrent mutation of emulation state touching `hvmemul_cancel`): the same unsynchronized concurrent teardown class recurs directly through `hvmemul_cancel` -> `hvmemul_cache_disable` racing with `hvmemul_cache_destroy` (`X43-0016-01`).
  - `XSA-510` (`62aff073266b`, unhandled `X86EMUL_RETRY` hitting `BUG()` in `hvmemul_do_io`): checked `switch ( rc )` in `hvm_emulate_one_vm_event` (`2957-2978`); handles `X86EMUL_RETRY`, `X86EMUL_UNIMPLEMENTED` (which aliases `X86EMUL_UNRECOGNIZED` at `x86_emulate.h:153`), `X86EMUL_UNHANDLEABLE`, `X86EMUL_EXCEPTION`, and `X86EMUL_OKAY`, with no `BUG()`.
- Checked Qubes patch `0301` (`0301-x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch`): modifies only `emulate.c:2886` (`hvm_emulate_one_mmio`), outside chunk `2920-3257`.
- Leads produced: `X43-0016-01`.
