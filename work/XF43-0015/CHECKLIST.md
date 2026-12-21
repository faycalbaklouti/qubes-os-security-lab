# Bug-Class Checklist — Chunk X43-0015 (`xen/arch/x86/hvm/emulate.c:1467-2919`)

Chunk reviewed: `r43` (`Xen 4.19.6` + `qubes-vmm-xen` `release4.3` rel 9, including patch 301 at line 2886), `xen/arch/x86/hvm/emulate.c:1467-2919` (38 functions, all `built=yes`, release config `# CONFIG_DEBUG is not set`, `CONFIG_HVM=y`, `CONFIG_IOREQ_SERVER=y`, `CONFIG_MEM_ACCESS=y`, `CONFIG_XSM` off, `CONFIG_SHADOW_PAGING` off, `CONFIG_MEM_PAGING` off, `CONFIG_MEM_SHARING` off).

## Reachability Check Against `scope.tsv`

`scope.tsv` classifies `xen/arch/x86/hvm/emulate.c` as `G` ("reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"). Checking the 38 functions in this chunk against the code shows the class `G` is right, with the following per-function refinements:

- Plain HVM/PVH qubes reach `hvmemul_write`, `hvmemul_rmw`, `hvmemul_blk`, `hvmemul_cmpxchg`, `hvmemul_validate`, `hvmemul_rep_ins`, `hvmemul_rep_outs`, `hvmemul_rep_movs`, `hvmemul_rep_stos`, `hvmemul_read_segment`, `hvmemul_write_segment`, `hvmemul_read_io`, `hvmemul_write_io`, `hvmemul_read_cr`, `hvmemul_write_cr`, `hvmemul_read_xcr`, `hvmemul_write_xcr`, `hvmemul_read_msr`, `hvmemul_write_msr`, `hvmemul_get_fpu`, `hvmemul_put_fpu`, `hvmemul_tlb_op` (`invlpg`/`invpcid`), `_hvm_emulate_one`, and `hvm_emulate_one`.
- The 10 `hvmemul_*_discard` functions (1610-1711) and `hvmemul_rep_outs_set_context` (1858-1896) are only invoked via `hvm_emulate_one_vm_event` (`EMUL_KIND_NOWRITE` / `EMUL_KIND_SET_CONTEXT_DATA`), which requires a dom0-configured `vm_event` monitor ring (`vm_event.c:81-92`), not enabled under Qubes defaults.
- `hvmemul_cache_op` (2434-2504) returns early at line 2444 unless `cache_flush_permitted(current->domain)` is true, restricting lines 2447-2501 to driver domains with passthrough (`sys-net`, `sys-usb`) and dom0. Furthermore, `x86_insn_is_mem_access` (`util.c:54-58`) rejects `CLFLUSH`, `CLFLUSHOPT`, and `CLWB`, so those three cache ops reach `hvmemul_cache_op` only through `validate == NULL` paths (`vmx_realmode` without unrestricted guest, `vm_event`, or `opt_hvm_fep`).
- `hvm_emulate_one_mmio` (2872-2919) is invoked from `hvm_hap_nested_page_fault` (`hvm.c:2024-2026`) for `is_hardware_domain(currd)` or when `subpage_mmio_write_accept(mfn, gla)` is true (Qubes patch 301). The only caller of `subpage_mmio_ro_add()` in `r43` is `xen/drivers/char/xhci-dbc.c:1230`, so unprivileged driver domains (e.g., `sys-usb`) reach it only when Xen boots with XHCI DbC console enabled and shared (`dbgp=xhci,share=yes`).
- `hvmemul_vmfunc` (2692-2704) requires Intel VMX with `!cpu_has_vmx_vmfunc` and `altp2m_active(curr->domain)` (altp2m is off by default in Qubes).
- `hvmemul_tlb_op` case `x86emul_invlpga` (2677) requires `EFER_SVME` (`0f01.c:111`, nested SVM, off by default in Qubes).

## Bug-Class Pass

### (a) Sizes, counts, and indices from a guest
- Checked `bytes` bounds and zero-length guards in `hvmemul_write` (1489; callers in `x86_emulate/` pass `<= 64` bytes, fitting in `hvmemul_ctxt->mfn[2]`), `hvmemul_rmw` (1533, MMIO path `bytes > sizeof(data)` at 1557), `hvmemul_blk` (1587; callers in `x86_emulate.c`, `0fae.c`, `fpu.c` pass `<= 512` bytes, fitting in `mfn[2]`), and `hvmemul_cmpxchg` (1757-1800 switch on 1/2/4/8/16; callers only pass those sizes).
- Checked `*reps` and `bytes_per_rep` arithmetic in `hvmemul_rep_ins` (1836-1855), `hvmemul_rep_outs` (1917-1936), `hvmemul_rep_movs` (1959-2051), and `hvmemul_rep_stos` (2124-2200). `*reps` is clipped to `<= 4096` in `hvmemul_virtual_to_linear` (958) and `hvmemul_linear_to_phys` (848), keeping `bytes = *reps * bytes_per_rep <= 32768`.
- Checked reverse-direction address arithmetic (`df == 1`) in `hvmemul_rep_movs` (2035-2048) and `hvmemul_rep_stos` (2123, 2197-2198), including the `CLZERO` caller at `x86_emulate/0f01.c:235`. Found that `hvmemul_rep_stos` unconditionally applies `EFLAGS.DF` when invoked by `CLZERO` (which ignores `DF`), causing underflow of `offset - (reps - 1) * bytes_per_rep` in `hvmemul_virtual_to_linear` (971-973) and backwards zeroing at `emulate.c:2197`.
- Checked unsigned segment index check `idx >= ARRAY_SIZE(hvmemul_ctxt->seg_reg)` in `hvmemul_write_segment` (2261) and `hvmemul_get_seg_reg` (3083), CR index handling in `hvmemul_read_cr` (2305) / `hvmemul_write_cr` (2338) and `X86_CR8_VALID_MASK` (2364), `insn_buf` size `BUILD_BUG_ON` in `_hvm_emulate_one` (2819), and subpage-RO MMIO offset/address checks in `hvm_emulate_one_mmio` (2872-2919) with `mmio_ro_emulated_write` (`mm.c:5233-5255`) and `subpage_mmio_write_emulate` (`mm.c:5156-5207`).
- Leads produced: `X43-0015-01`, `X43-0015-04`.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array indexing expression in lines 1467-2919:
  - Constant indices: `hvmemul_ctxt->seg_reg[x86_seg_ss]` (1484, 1538, 1595, 1738, 1842, 1923, 1971, 2141, 2465), `curr->arch.hvm.guest_cr[2]` (2345), `fpu_ctxt->x[FPU_WORD_SIZE_OFFSET]` (2583, 2594, 2601).
  - Guest-controlled index on write: `hvmemul_ctxt->seg_reg[idx]` in `hvmemul_write_segment` (2264), bounds-checked against `ARRAY_SIZE` (10); write-only to stack context, not paired with `array_index_nospec` elsewhere in Xen.
  - Guest-controlled index on read: `curr->arch.hvm.guest_cr[reg]` in `hvmemul_read_cr` (2311), where `reg` (0..23 from ModRM/REX.R/AMD LOCK CR8 in `decode.c:779`) is indexed without `array_access_nospec()`, whereas `hvm_mov_from_cr()` (`hvm.c:2236`) explicitly uses `array_access_nospec(curr->arch.hvm.guest_cr, cr)` for the exact same array and switch.
- Leads produced: `X43-0015-02`.

### (c) Guest memory double fetch / `copy_*_guest` / `guest_handle_okay`
- Checked all guest memory reads and writes across 1467-2919:
  - `hvmemul_write` (1494), `hvmemul_rmw` (1543), `hvmemul_blk` (1598), `hvmemul_cmpxchg` (1743), `hvmemul_cache_op` (2468) map guest pages once via `hvmemul_map_linear_addr` (pinning page refs via `get_page_from_gfn`) or delegate to `linear_read`/`linear_write`.
  - `hvmemul_rep_movs` (2051-2083) copies guest source into a private heap buffer (`xmalloc_bytes`) before writing to guest destination.
  - `_hvm_emulate_one` (2791-2792, 2817-2822) caches fetched instruction bytes in `hvio->mmio_insn` across ioreq replays.
  - No `copy_from_guest`/`copy_to_guest`/`__copy_*`/`guest_handle_okay` hypercall handle accesses appear in this chunk.
- Leads produced: none.

### (d) Locking, RCU, teardown races, use-after-free
- Checked concurrency and lock discipline across all 38 functions:
  - Every function runs in `current` vCPU context during VM-exit emulation; `hvmemul_ctxt` is stack-local; `hvio->cache` and `hvio->mmio_cache[]` exist for the entire vCPU lifetime (`hvm_vcpu_initialise` to `hvm_vcpu_destroy`).
  - Unlocked p2m queries (`get_gfn_query_unlocked` in `hvmemul_rep_ins:1850`, `hvmemul_rep_outs:1931`, `hvmemul_rep_movs:2010-2011`, `hvmemul_rep_stos:2151`) are only used to choose MMIO vs RAM paths; actual RAM transfers re-validate and pin pages via `hvmemul_acquire_page` or `hvm_copy_{from,to}_guest_phys`.
  - Checked `hvm_emulate_one_mmio` (2872-2919) called from `hvm_hap_nested_page_fault` (`hvm.c:2026`) while holding `hostp2m->lock` (`mm_write_lock`): `get_page_from_gfn` checks `p2m_locked_by_me(p2m)` (`p2m.c:379`) to avoid recursive `p2m_read_lock`, `subpage_ro_ranges` is `LIST_HEAD_RO_AFTER_INIT`, and `subpage_mmio_map_page` uses plain spinlock `subpage_ro_lock`.
- Leads produced: none.

### (e) Reference counts and allocations
- Verified every `hvmemul_map_linear_addr` -> `hvmemul_unmap_linear_addr` pairing (`hvmemul_write:1494/1511`, `hvmemul_rmw:1543/1551`, `hvmemul_blk:1598/1605`, `hvmemul_cmpxchg:1743/1802`, `hvmemul_cache_op:2468/2483,2487`): every valid mapping is unmapped and every page reference dropped, including when `x86_emul_rmw`/`x86_emul_blk`/`hvmemul_cmpxchg` returns an error or when `!cpu_has_clflush`.
- Verified every `xmalloc_bytes` -> `xfree` pairing (`hvmemul_rep_movs:2051/2061,2083`, `hvmemul_rep_stos:2163/2192,2203`) on all branches, and `hvmemul_cache_disable`/`hvmemul_cache_restore` pairing (`hvmemul_rep_movs:2069/2077`).
- No direct `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, or grant map count operations appear in this chunk.
- Leads produced: none.

### (f) Error paths leaving state half-updated
- Checked exception/error cleanup across all 38 functions:
  - `hvmemul_write_segment` (2264-2266) buffers segment updates in `hvmemul_ctxt` until `hvm_emulate_writeback`.
  - `hvmemul_put_fpu` (2615-2632) backs out x87 state on failed memory writes.
  - `_hvm_emulate_one` (2807-2826) resets `mmio_cache_count`, `mmio_insn_bytes`, `mmio_access`, and disables `hvio->cache` whenever completion is not `VIO_mmio_completion`/`VIO_realmode_completion`.
  - Found in `hvmemul_cache_op` (2458-2463): when `hvmemul_virtual_to_linear()` fails, it injects `#GP`/`#SS` into `ctxt` (`ctxt->event_pending = true`) and returns `X86EMUL_EXCEPTION`, but line 2462 executes `break;` and falls through to `return X86EMUL_OKAY;` (2503) with `ctxt->event_pending` still set.
  - Checked `hvm_emulate_one_mmio` (2911-2916): on `X86EMUL_EXCEPTION`, injects event and performs writeback, while caller `hvm.c:2026` checks `== X86EMUL_OKAY` and crashes the domain; multi-write instructions (e.g., `SGDT`) can perform one write before failing on the second write's `offset != cr2` check.
- Leads produced: `X43-0015-03`, `X43-0015-04`.

### (g) Hypercall continuations and preemption
- Checked all loops in lines 1467-2919:
  - No hypercall continuation logic resides in this chunk.
  - String operations clip `*reps <= 4096` (`<= 32 KB` per invocation) before returning to guest/IOREQ completion.
  - `hvmemul_rep_outs_set_context` (1876-1891, unreachable under Qubes defaults) checks `hypercall_preempt_check()` on each iteration after the first (1881).
  - `hvmemul_rep_stos` allocation backoff loop (2160-2167) halves `*reps` each iteration (`<= 13` iterations).
- Leads produced: none.

### (h) `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Inspected every `ASSERT`/`ASSERT_UNREACHABLE` in 1467-2919 (`1797`, `1869`, `2092`, `2191`, `2212`, `2456`, `2541`, `2561`, `2605`, `2785`, `2789`, `2825`). None of those in-chunk assertions is directly violated on valid paths, and release builds (`# CONFIG_DEBUG is not set`) compile `ASSERT()` out; fallback code after `ASSERT_UNREACHABLE` returns `X86EMUL_UNHANDLEABLE` or `X86EMUL_RETRY`.
- No direct `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` appears in lines 1467-2919.
- Checked assertions in immediate callees/callers triggered by defects in this chunk:
  - `hvmemul_rep_stos` called from `CLZERO` with `DF=1, base=0` violates `ASSERT(offset >= ((reps - 1) * bytes_per_rep))` at `emulate.c:971` (debug build panic).
  - `hvmemul_cache_op` returning `X86EMUL_OKAY` after `hvmemul_virtual_to_linear` set `ctxt->event_pending` violates `ASSERT(ctxt->event_pending == (rc == X86EMUL_EXCEPTION))` at `x86_emulate.c:8741` (debug build panic).
- Leads produced: `X43-0015-01`, `X43-0015-03`.

### (i) Uninitialized data copied to a guest
- Audited every buffer and output pointer returned to the guest across 1467-2919:
  - `hvmemul_rmw` (1555): `unsigned long data = 0;`
  - `hvmemul_cmpxchg` (1761): `unsigned long old = 0, new = 0, cur;`
  - `hvmemul_rep_outs_set_context` (1879): `uint32_t data = 0;`
  - `hvmemul_read_io` (2280): `*val = 0;`
  - `hvmemul_read_io_discard` (1678): caller `x86_emulate.c:1268` zero-initializes `dst.val`.
  - `hvmemul_rep_movs` (2051-2081): `buf` is only copied to guest RAM when `rc == HVMTRANS_okay` (full `bytes` populated by `hvm_copy_from_guest_phys` or `set_context_data`).
  - `hvmemul_rep_stos` (2163-2200): `buf` is filled across all `*reps * bytes_per_rep` bytes by `rep stos` before `hvm_copy_to_guest_phys`.
  - `hvmemul_read_segment` (2247), `hvmemul_read_cr` (2324), `hvmemul_read_xcr` (2390), `hvmemul_read_msr` (2413): full value/struct copied on `X86EMUL_OKAY`.
  - `hvm_emulate_one_mmio` (2886): `mmio_ro_ctxt` aggregate-initialized.
- Leads produced: none.

### (j) 32-bit compat translation; PV/HVM/PVH and VMX/SVM differences; other vCPUs
- Checked 16/32/64-bit mode handling in `hvmemul_write`/`rmw`/`blk`/`cmpxchg`/`rep_*` (via `hvmemul_virtual_to_linear` and `hvm_emulate_init_per_insn`), `hvmemul_put_fpu` (`hvm_guest_x86_mode` cases 0/1/2/4/8), and `hvmemul_read_cr`/`hvmemul_write_cr` (`has_vlapic` verified always set for both HVM and PVH in `domain.c:750-760`).
- Checked VMX vs SVM differences:
  - On AMD SVM, `svm_do_nested_pgfault` (`svm.c:1617`) always calls `hvm_hap_nested_page_fault(gpa, ~0UL, npfec)` with `npfec.gla_valid == 0`, breaking `subpage_mmio_write_accept(mfn, gla)` and `hvm_emulate_one_mmio(mfn_x(mfn), gla)`.
  - On AMD SVM, `svm.c:2908` reaches `hvmemul_read_cr` via `hvm_emulate_one_insn(x86_insn_is_cr_access)` on non-MOV CR exits (such as `SMSW`/`CLTS` combined with concurrent vCPU instruction rewrite), whereas Intel VMX routes `MOV CR` exits through `hvm_mov_from_cr` (which uses `array_access_nospec`).
  - Noted non-security architectural quirk on AMD SVM in `hvmemul_write_cr` case 2 (2345): updates `curr->arch.hvm.guest_cr[2]` without `hvm_update_guest_cr(curr, 2)` (`vmcb_set_cr2`).
- Checked PV vs HVM: `pv_ro_page_fault` (`ro-page-fault.c:366`) restricts `mmio_ro` handling to `is_hardware_domain(currd)`, whereas Qubes patch 301 opened `hvm_emulate_one_mmio` to unprivileged HVM/PVH driver domains via `subpage_mmio_write_accept`.
- Checked concurrent vCPU instruction-stream modification (TOCTOU) between VM-exit and initial `hvmemul_insn_fetch` (used in reachability analysis of `X43-0015-02`, `X43-0015-03`, `X43-0015-04`).
- Leads produced: `X43-0015-02`, `X43-0015-04`.

### (k) XSM and privilege checks
- Checked `CONFIG_XSM` (off in Qubes `r43/xen/.config`).
- Checked privilege gates in this chunk: `cache_flush_permitted(current->domain)` in `hvmemul_cache_op` (2444) and `is_hardware_domain(currd) || subpage_mmio_write_accept(mfn, gla)` gating `hvm_emulate_one_mmio` (`hvm.c:2025`). No cross-domain hypercall or domctl handlers live in this chunk.
- Found that `hvm_emulate_one_mmio` + `subpage_mmio_write_emulate` (Qubes patch 301) allows a driver domain (`sys-usb`) with access to a shared subpage-RO MMIO page (XHCI DbC) to bypass subpage RO protection and write to Xen-protected MMIO registers.
- Leads produced: `X43-0015-04`.

### (l) Chunk's own XSA history (`XSA-190`, `XSA-203`, `XSA-239`, `XSA-491`, `XSA-510`)
- Inspected all 5 XSA fix commits touching `xen/arch/x86/hvm/emulate.c` (`3ab81e01104d`, `74dcd0ce6f4f`, `0d4732ac29b6`, `7787f8e9396d`, `62aff073266b`) and checked sibling code in lines 1467-2919:
  - `XSA-190` (CR0.TS/EM checks in FPU emulation): checked in `x86emul_get_fpu` (`x86_emulate.c:390-415`) before calling `hvmemul_get_fpu` (2506); intact.
  - `XSA-203` (NULL check on `hvm_funcs.altp2m_vcpu_emulate_vmfunc` in `hvmemul_vmfunc:2697`): intact; checked all other `hvm_funcs.*` hooks called in this chunk (`wbinvd_intercept` 2491, `fpu_dirty_intercept` 2513, `fpu_leave` 2630, `set_interrupt_shadow` 2852) and confirmed all four are non-NULL in both `vmx.c` and `svm.c`.
  - `XSA-239` (prefilling partially written variables): checked all output/temp variables in this chunk (class i above); all zero-prefilled or fully written before exposure.
  - `XSA-491` (unlocked list traversal in ioport translation): outside this chunk; only list traversal reachable from this chunk is `subpage_ro_ranges` (`LIST_HEAD_RO_AFTER_INIT`, `__init`-only mutation).
  - `XSA-510` (missing `X86EMUL_RETRY` case before `BUG()` in `hvmemul_do_io`): outside this chunk; checked all `switch (rc)` blocks in 1467-2919 (`2085`, `2205`, `2905`) and confirmed none hits `BUG()`.
- Leads produced: none.
