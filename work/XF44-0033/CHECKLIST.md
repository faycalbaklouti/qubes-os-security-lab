# Bug-Class Audit Checklist: X44-0033

Chunk: `X44-0033` (`r44`, class `G`, `xen/arch/x86/hvm/emulate.c:2947-3195`, 249 lines, 10 functions).

## Scope and Reachability Note Check

`scope.tsv` describes `xen/arch/x86/hvm/emulate.c` as: "HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default".

Checked against the 10 functions in lines 2947-3195:
- `hvm_emulate_init_per_insn`, `hvm_emulate_writeback`, `hvmemul_get_seg_reg`, `guest_x86_mode_to_str`, `hvm_dump_emulation_state`, `hvmemul_cache_disable`, `hvmemul_cache_restore`, `hvmemul_read_cache`, and `hvmemul_write_cache` are reached at runtime by HVM and PVH qubes via VM exits (MMIO/LAPIC/IOAPIC/vPCI, PIO, SVM instruction-length decode, hypercalls, task switches).
- Two refinements to `scope.tsv` for this chunk: (1) `hvmemul_cache_init` (`emulate.c:3056-3093`) is called only during dom0 vCPU creation (`hvm_vcpu_initialise` at `hvm.c:1639`), not directly at runtime by a guest; (2) multi-pass IOREQ re-execution with `hvmemul_cache` preserved across passes (`VIO_mmio_completion` / `STATE_IORESP_READY`) is reached only by HVM qubes backed by an ioreq server (such as `sys-net`, `sys-usb`, and HVM AppVMs with a stubdom), whereas PVH qubes have no device-model ioreq server and resolve internal emulation synchronously.

## Per-Class Checks

### a. Sizes, counts, and indices from a guest
- `hvm_emulate_init_per_insn` (`emulate.c:2970-2974`): checked `insn_bytes` passed to `memcpy(hvmemul_ctxt->insn_buf, insn_buf, insn_bytes)`. Only non-zero caller is `_hvm_emulate_one` (`emulate.c:2754-2755`) passing `hvio->mmio_insn_bytes`. Verified all assignments to `hvio->mmio_insn_bytes` (`emulate.c:160,2775,2783,2890`) and `hvmemul_ctxt->insn_buf_bytes` (`emulate.c:1456-1464,2972,2975,2995`; `svm.c:812,2732,2977` masking `guest_ins_len & 0xf <= 15`) keep `insn_bytes <= 16 == sizeof(hvmemul_ctxt->insn_buf)`, reinforced by `BUILD_BUG_ON` at `emulate.c:2782,2882`.
- `hvm_emulate_writeback` (`emulate.c:3005-3008`): checked `dirty = hvmemul_ctxt->seg_reg_dirty` bit indices against `seg_reg[10]`. Every writer to `seg_reg_dirty` (`hvmemul_write_segment` at `emulate.c:2267-2272`, `vmx/realmode.c:39,224-226`) bounds bit positions to `< ARRAY_SIZE(seg_reg)` (10).
- `hvmemul_get_seg_reg` (`emulate.c:3019-3022`): `enum x86_segment seg` is converted to `unsigned int idx` before `idx >= ARRAY_SIZE(hvmemul_ctxt->seg_reg)`, rejecting negative and out-of-range values with `ERR_PTR(-X86EMUL_UNHANDLEABLE)` (`-1`). Verified all variable-`seg` callers (`emulate.c:983-985,2248-2251`) check `IS_ERR()`.
- `hvm_dump_emulation_state` (`emulate.c:3050-3053`): checked `%*ph` length argument `hvmemul_ctxt->insn_buf_bytes` (`<= 16 == sizeof(insn_buf)`, and `vsprintf.c:347-350` clamps width to `[0, 64]`).
- `hvmemul_cache_init` (`emulate.c:3063-3090`): checked `nents = 16 * 2 * (CONFIG_PAGING_LEVELS + 1) + MAX_INST_LEN * (CONFIG_PAGING_LEVELS + 1)` (`= 235` with `CONFIG_PAGING_LEVELS == 4`, `MAX_INST_LEN == 15`) and `max_bytes = 64` against `x86_emulate` memory access sizes (max `ops->read`/`ops->write` is 64 bytes; `fxsave`/`frstor`/`fldenv` use `ops->blk` bypassing `mmio_cache`). Verified `nents + 1` cannot overflow `unsigned int`.
- `hvmemul_cache_disable` (`emulate.c:3100`): `cache->max_ents + 1` (`236`) cannot overflow `unsigned int`.
- `hvmemul_read_cache` (`emulate.c:3123-3140`) and `hvmemul_write_cache` (`emulate.c:3155-3184`): checked the `while ( size > sizeof(cache->ents->data) )` chunking arithmetic (`1 <= i <= 8 < size`, guaranteeing strict decrease without unsigned underflow and recursion depth `<= 1`), the `cache->num_ents > cache->max_ents` check, the `i >= cache->max_ents` bound (`emulate.c:3173`), `ents[].size:8` (stores `1..8`), and `ents[].gpa:PADDR_BITS` (`52` bits; callers `guest_walk.c` and `hvm.c:3380` pass GPAs that succeeded p2m lookup and reserved-bit checks, so `< 2^52`).
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- `hvmemul_get_seg_reg` (`emulate.c:3021-3026`): indexes `hvmemul_ctxt->seg_reg[idx]` after checking `idx >= ARRAY_SIZE(hvmemul_ctxt->seg_reg)` without `array_index_nospec()`. Checked all callers and `x86_emulate`: `seg` is a decoded `enum x86_segment` (`0..11`), not an arbitrary guest-supplied integer, and Xen does not use `array_index_nospec()` for segment register indices in `xen/arch/x86/hvm/emulate.c` or `x86_emulate/`.
- `hvm_emulate_writeback` (`emulate.c:3007-3008`): indexes `seg_reg[seg]` from internal bitmask `seg_reg_dirty` (bits `< 10`).
- `hvmemul_read_cache` (`emulate.c:3135-3140`) and `hvmemul_write_cache` (`emulate.c:3166-3184`): loop index `i` is bounded by internal `cache->num_ents <= cache->max_ents` (`<= 235`), not a guest-supplied index.
- Leads: none.

### c. Double fetch, use after check without private copy, guest handles
- Checked `hvmemul_read_cache` (`emulate.c:3123-3133`) and `hvmemul_write_cache` (`emulate.c:3155-3171`) with caller `__hvm_copy` (`hvm.c:3379-3388`) and `guest_walk_tables` (`guest_walk.c:130-134,165-169,223-227,265-269,354-358,470-499`): when `__hvm_copy` performs a read with `count > 8` that partially overlaps an already-cached 8-byte entry (such as a guest PTE cached by `guest_walk_tables`), `hvmemul_read_cache` returns `false` on the missing sub-chunk, causing `__hvm_copy` to re-read the entire `count` bytes from live guest RAM (double fetch) and pass them to `hvmemul_write_cache`, which unconditionally overwrites the existing `(gpa, size)` entry in `cache->ents[]`.
- Checked `hvm_emulate_init_per_insn` (`emulate.c:2970-2996`): caches up to 16 instruction bytes into `hvmemul_ctxt->insn_buf` once per instruction and reloads `hvio->mmio_insn` on IOREQ replay; if prefetch fails (`insn_buf_bytes = 0`), `hvmemul_insn_fetch` (`emulate.c:1444-1467`) caches exact fetched bytes into `insn_buf` which `_hvm_emulate_one` (`emulate.c:2783-2784`) saves to `hvio->mmio_insn`.
- No raw `copy_from_guest` / `copy_to_guest` / `__copy_*` guest handles are used in this chunk.
- Leads: `X44-0033-01`.

### d. Locking, RCU, teardown races, and use-after-free
- `hvm_emulate_init_per_insn`, `hvm_emulate_writeback`, `hvmemul_get_seg_reg`, `hvm_dump_emulation_state`: operate on stack-local `struct hvm_emulate_ctxt` owned exclusively by `current` during VM exit handling.
- `hvmemul_cache_init`, `hvmemul_cache_disable`, `hvmemul_cache_restore`, `hvmemul_read_cache`, `hvmemul_write_cache`: operate on `v->arch.hvm.hvm_io.cache` and `mmio_cache[]`, allocated in `hvm_vcpu_initialise` (`hvm.c:1639`) and freed only in `hvm_vcpu_destroy` (`hvm.c:1678`, `hvm_vcpu_destroy`).
- Checked every cross-vCPU caller of `hvmemul_cache_*`, `__hvm_copy`, and `guest_walk_tables`:
  - `hvmemul_cancel` -> `hvmemul_cache_disable`: `vlapic.c:308` (`vcpu_pause(target)`/`vcpu_unpause(target)`), `domctl.c:1087` (`vcpu_pause(v)`/`vcpu_unpause(v)`), `hvm.c:464` (`hvm_set_info_guest`, paused), `hvm.c:1216` (`hvm_load_cpu_ctxt`, domain paused), `domain.c:319` (`arch_set_info_hvm_guest`, vCPU down/paused).
  - `msix_write_completion` (`vmsi.c:768,784`): called from `vcpu_ioreq_handle_completion` (`xen/common/ioreq.c:226`) on `current`.
  - `show_hvm_stack` (`traps.c:635` -> `hvm_copy_from_vcpu_linear`): called from `vcpu_show_execution_state` (`traps.c:936,964`) after `vcpu_pause(v)` (dom0 debug keys or `hvm_triple_fault` on `current`).
  - `dbg_hvm_va2mfn` (`gdbsx.c:37` -> `paging_gva_to_gfn`): dom0-only `XEN_DOMCTL_gdbsx_guestmemio` debugger path on paused domain.
- Leads: none.

### e. Reference counts and leaks on error paths
- Checked all 10 functions in `emulate.c:2947-3195`: none directly acquire or release page, domain, RCU, or grant references (`hvm_copy_from_guest_linear` manages its own `get_page`/`put_page` internally).
- Checked heap allocations in `hvmemul_cache_init` (`emulate.c:3073-3090`): on `-ENOMEM` partway through allocating `mmio_cache[0..2]`, `hvmemul_cache_init` returns without freeing earlier allocations, and its sole caller `hvm_vcpu_initialise` (`hvm.c:1639-1641,1677-1678`) jumps to `fail4:` which calls `hvmemul_cache_destroy(v)` (`emulate.h:120-127`), freeing `cache` and all non-NULL `mmio_cache[i]` slots.
- Leads: none.

### f. Error paths leaving state half-updated
- `hvm_emulate_init_per_insn` (`emulate.c:2975-2996`): if prefetch fails on page 2 of a 16-byte page-straddling fetch, `insn_buf_bytes` is set to `0` (safe fallback to `hvmemul_insn_fetch`), while page 1 bytes were written to `hvmemul_cache` by `__hvm_copy`.
- `hvmemul_cache_init` (`emulate.c:3073-3090`): partial allocation on `-ENOMEM` is cleaned up by caller `hvm_vcpu_initialise` -> `hvmemul_cache_destroy`.
- `hvmemul_read_cache` (`emulate.c:3123-3133`): on a multi-chunk (`size > 8`) partial hit where an earlier chunk hits and a later chunk misses, earlier bytes are written into `buffer` before returning `false`; sole `> 8`-byte caller `__hvm_copy` (`hvm.c:3380-3386`) immediately overwrites all `count` bytes of `buf` from guest RAM, then invokes `hvmemul_write_cache`.
- `hvmemul_write_cache` (`emulate.c:3155-3185`): overwriting an already-cached `(gpa, size)` entry during a multi-chunk `__hvm_copy` write leaves the replay cache inconsistent with Pass 1; on Pass 2, aborting early (`X86EMUL_UNHANDLEABLE` or `X86EMUL_EXCEPTION`) causes `_hvm_emulate_one` (`emulate.c:2763-2778`) to disable `hvmemul_cache` while leaving `curr->io.req.state == STATE_IORESP_READY` unconsumed.
- Leads: `X44-0033-01`.

### g. Hypercall continuations and preemption
- No hypercall continuations or guest-controlled unbounded loops exist in lines 2947-3195.
- Checked all loops in the chunk: `hvm_emulate_writeback` iterates at most 10 bits; `hvmemul_cache_init` loops 3 times; `hvmemul_read_cache` and `hvmemul_write_cache` split `size <= PAGE_SIZE` into at most 512 8-byte chunks (recursion depth `<= 1`) and scan at most `cache->num_ents <= 235` entries.
- Leads: none.

### h. `ASSERT()`-only checks and guest-reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- `hvmemul_cache_restore` (`emulate.c:3109`): `ASSERT(cache->num_ents > cache->max_ents)` is compiled out in release builds (`# CONFIG_DEBUG is not set`); verified all 6 callers strictly pair `hvmemul_cache_restore` with `hvmemul_cache_disable` on `current` with no intervening cache re-enable.
- `hvmemul_write_cache` (`emulate.c:3173-3177`): calls `domain_crash(v->domain)` when `i >= cache->max_ents` (`235`). Checked worst-case single-instruction cache usage (`VGATHER` 16 elements x 2 pages x 5 + insn fetch <= 185 < 235; `REP MOVSQ` 9+9 pages x 4 PTEs = 72 < 235; `ENTER imm16, 31` ~55 < 235). Noted separately that dom0-triggered `show_hvm_stack` (`traps.c:625-647`, outside this chunk) calls `hvm_copy_from_vcpu_linear` up to 320 times in 16-bit mode without disabling `hvmemul_cache` if the paused vCPU is mid-MMIO (dom0-only debug key).
- Downstream assertions and crashes reached via `hvmemul_write_cache` (`emulate.c:3166-3171`): `ASSERT_UNREACHABLE()` at `emulate.c:1058` (`hvmemul_phys_mmio_access`), `ASSERT(curr->io.req.state == STATE_IOREQ_NONE)` at `emulate.c:2748` (`_hvm_emulate_one`), and `domain_crash(currd)` at `emulate.c:259` (`hvmemul_do_io`).
- Leads: `X44-0033-01`.

### i. Uninitialized data copied to a guest
- None of the 10 functions copies hypervisor structs to a guest.
- Checked internal buffers: `hvmemul_ctxt->insn_buf` is zeroed by `memset` in `hvm_emulate_init_once` (`emulate.c:2935`); `hvmemul_cache_init` allocates `cache` and `mmio_cache[i]` with `xvmalloc_flex_struct` (unzeroed), but `hvmemul_read_cache` only reads `ents[i]` with `i < num_ents` and exact `ents[i].size == size`, copying only `size` initialized bytes, and `hvmemul_find_mmio_cache` (`emulate.c:1155`) `memset`s `cache->buffer` to zero before use.
- Leads: none.

### j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- `hvm_emulate_init_per_insn` (`emulate.c:2955-2966`): handles 64-bit (`lma && cs.l`), 32-bit, and 16-bit modes for `addr_size` and `sp_size`; `guest_x86_mode_to_str` (`emulate.c:3029-3040`) covers all `X86_MODE_*` constants with a default branch.
- PV vs HVM vs PVH: `hvmemul_read_cache` (`emulate.c:3120`) and `hvmemul_write_cache` (`emulate.c:3152`) check `!is_hvm_vcpu(v)` before dereferencing `cache` (reading `v->arch.hvm.hvm_io.cache` from the `arch_vcpu` union without dereferencing when non-HVM). PVH qubes reach this chunk for internal emulation, while multi-pass IOREQ replay (`STATE_IORESP_READY`) applies to HVM qubes with an ioreq server (`sys-net`, `sys-usb`, HVM AppVMs).
- Other vCPUs: concurrent modification of guest RAM (including guest page tables) by a second vCPU in an SMP HVM qube (default `vcpus = 2`) interacts with `hvmemul_write_cache` (`emulate.c:3166-3171`).
- Leads: `X44-0033-01`.

### k. XSM checks
- No hypercalls, domctls, or cross-domain privileged operations exist in lines 2947-3195; `hvmemul_cache_init` is called solely during dom0 vCPU creation, and all other functions act only on `current` (or paused `v` via `hvmemul_cancel`). No `xsm_*` checks belong in this chunk.
- Leads: none.

### l. Chunk XSA history (`XSA-190`, `XSA-203`, `XSA-239`, `XSA-491`, `XSA-510`)
- Checked all five historical XSAs touching `xen/arch/x86/hvm/emulate.c`:
  - `XSA-190` (`3ab81e01104d`, CR0.TS/EM in FPU emulation): outside lines 2947-3195.
  - `XSA-203` (`74dcd0ce6f4f`, missing NULL check on `vmfunc` hook): outside lines 2947-3195; checked indirect `hvm_funcs` calls in this chunk (`hvm_get_insn_bytes` at `emulate.c:2976` checks `hvm_funcs.get_insn_bytes` before calling in `hvm.h:614`; `hvm_set_segment_register`/`hvm_get_segment_register` are mandatory hooks set by both VMX and SVM).
  - `XSA-239` (`0d4732ac29b6`, partially initialized variable on emulation paths): outside lines 2947-3195; checked all local variables and cache entries in lines 2947-3195 (`insn_buf` zeroed in `hvm_emulate_init_once`; `ents[i].data` matched on exact `size`; `mmio_cache->buffer` zeroed in `hvmemul_find_mmio_cache`).
  - `XSA-491` (`7787f8e9396d`, missing lock on `g2m_ioport` list traversal): outside lines 2947-3195; checked concurrency on `hvmemul_cache` in item (d) above.
  - `XSA-510` (`62aff073266b`, unhandled `X86EMUL_RETRY` hitting `BUG()` in `hvmemul_do_io`): outside lines 2947-3195; checked switch statements and return handling in lines 2947-3195 (`guest_x86_mode_to_str` has safe `default`; `hvm_emulate_init_per_insn` checks `== HVMTRANS_okay` and falls back to `0` on any other result).
- Leads: none.
