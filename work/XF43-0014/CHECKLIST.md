# Bug-Class Checklist — X43-0014 (`xen/arch/x86/hvm/emulate.c:1-1466`, tree `r43`)

Checked every function in `xen/arch/x86/hvm/emulate.c:1-1466` (32 functions) against each bug class below. Scope note check: `scope.tsv` marks `xen/arch/x86/hvm/emulate.c` as class `G` ("reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"), which matches the code, with two exceptions within lines 1-1466: `set_context_data()` (dom0-only `vm_event` introspection, unused under Qubes defaults) and `hwdom_fixup_p2m()` (PVH dom0 only when `opt_dom0_pf_fixup` is set; Qubes dom0 is PV).

## a. Sizes, counts and indices from a guest
- Checked `hvmtrace_io_assist()` (58-86): `size` is 4 or 8, doubled to at most 16 when `!p->data_is_ptr`, fitting `buffer[16]`.
- Checked `set_context_data()` (103-118): takes `min(size, curr->arch.vm_event->emul.read.size)` without clamping to `sizeof(emul.read.data)`, but `vm_event` is dom0-only and unreachable under Qubes defaults.
- Checked `hvmemul_do_io()` (196-447): validates `size <= sizeof(long)` and power-of-2 (`size & (size - 1)`) at line 221; callers (`handle_pio`, `hvmemul_phys_mmio_access`, `hvmemul_rep_*`) pass non-zero `size`. Truncates MMIO `p.count` to page boundary at lines 268-278 so `ioreq_mmio_first_byte(p) <= ioreq_mmio_last_byte(p)`.
- Checked `hvmemul_do_io_addr()` (507-565): `count` calculation at lines 526-530 for `df == 1` uses `((page_off + size - 1) & ~PAGE_MASK) / size`, which wraps modulo `PAGE_SIZE` to `0` for all 11 page-straddling cases (`page_off + size > PAGE_SIZE`) and all 4 `page_off == 0` cases, causing line 541 to acquire `ram_gmfn - 1` instead of `ram_gmfn + 1`. Leads: `X43-0014-02`.
- Checked `hvmemul_map_linear_addr()` (655-791) and `hvmemul_unmap_linear_addr()` (793-824): `nr_frames` computed identically in both and bounded by `ARRAY_SIZE(hvmemul_ctxt->mfn)` (2) at line 678.
- Checked `hvmemul_linear_to_phys()` (832-916) and `hvmemul_virtual_to_linear()` (919-1009): both clamp `*reps <= 4096` (lines 848, 958) preventing `*reps * bytes_per_rep` overflow. In `hvmemul_virtual_to_linear()` (965-978), `offset - (reps - 1) * bytes_per_rep` underflows when `CLZERO` (`x86_emulate/0f01.c:235`) invokes `ops->rep_stos` with `reps == 8` and `EFLAGS.DF == 1` while `base < 56`. Leads: `X43-0014-03`.
- Checked `hvmemul_phys_mmio_access()` (1011-1093) and `hvmemul_find_mmio_cache()` (1103-1141): `offset + size > cache->space`, `(gpa & ~PAGE_MASK) + size > PAGE_SIZE`, `offset < cache->skip`, `skip >= hvio->mmio_cache[0]->space`, and `mmio_cache_count == ARRAY_SIZE(hvio->mmio_cache)` (3) are checked before indexing `buffer[]` or `mmio_cache[]`. Cache size/offset consistency relies only on `ASSERT()` (lines 1055, 1064). Leads: `X43-0014-04`.
- Checked `linear_read()` (1249-1318) and `linear_write()` (1320-1375): `addr + bytes <= start + cache->skip || addr >= start + cache->size` (lines 1290-1291, 1350-1351) uses unsigned 64-bit sums that wrap at 2^64 for an access split across `0xffffffffffffffff -> 0`. Leads: `X43-0014-05`.
- Checked `hvmemul_insn_fetch()` (1422-1466): `uint8_t insn_off` and explicit `insn_off >= sizeof(insn_buf) || insn_off + bytes > sizeof(insn_buf)` (lines 1449-1450) bound all accesses to the 16-byte `insn_buf`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array subscript sites in lines 1-1466: `hvmtrace_io_assist` `buffer[size]` (const 4 or 8), `hvmemul_do_io_addr` `ram_page[nr_pages]` (0 or 1), `hvmemul_map_linear_addr` `hvmemul_ctxt->mfn[0]` (0..1), `hvmemul_find_mmio_cache` `hvio->mmio_cache[i]` (0..2, bounded loop), `hvmemul_phys_mmio_access` `buffer[offset]` and `cache->buffer[offset]` (linear byte offsets within a 64-byte per-vCPU MMIO buffer, checked at 1027/1034), `__hvmemul_read` `seg_reg[x86_seg_ss]` (constant index), `hvmemul_insn_fetch` `insn_buf[insn_off]` (0..15, checked at 1438/1449).
- None of these match Xen's `array_index_nospec()` pattern for guest-indexed register/table arrays (such as `guest_cr[cr]`, `vioapic->redirtbl[idx]`, or `hpet.timers[tn]`). Leads: none.

## c. Guest memory read twice (double fetch) or unchecked guest handles
- Checked all guest memory reads/writes in lines 1-1466: this file operates on guest linear/physical addresses via `hvm_copy_{from,to}_guest_{linear,phys}` and `hvm_translate_get_page`, not hypercall `XEN_GUEST_HANDLE` `copy_from_guest`/`copy_to_guest`.
- Checked replay consistency and double fetches across multi-cycle MMIO emulation: `hvmemul_cache` (`hvmemul_read_cache`/`hvmemul_write_cache`) caches RAM reads during replay inside `__hvm_copy()`, and `hvm_mmio_cache` caches MMIO chunks inside `hvmemul_phys_mmio_access()`.
- Checked `hvmemul_phys_mmio_access()` (1053-1074) and `hvmemul_find_mmio_cache()` (1103-1141): keying `hvm_mmio_cache` only by `(gla, dir)` allows a second access at the same GLA with a different size or a concurrent PTE modification across retries to mismatch `cache->size`/`cache->skip`. Leads: `X43-0014-04`, `X43-0014-05`.
- Checked `hvmemul_insn_fetch()` (1422-1466): instruction bytes are fetched once into `hvmemul_ctxt->insn_buf` (and persisted in `hvio->mmio_insn` on retry) avoiding instruction double-fetch during replay.

## d. Locking, lock order, RCU, teardown races, use-after-free
- Checked `hvmemul_cancel()` (152-164): all callers (`vlapic_init_sipi_one`, `hvm_set_info_guest`, `arch_set_info_hvm_guest`, `hvm_load_cpu_ctxt`, `domctl.c:1004`) pause the target vCPU before mutating `v->io` and `v->arch.hvm.hvm_io`; `hvmemul_cache` is allocated at vCPU creation and freed only at vCPU destroy.
- Checked `hvmemul_do_io()` (196-447): `hvm_io_intercept(&p)` calls `g2m_portio_accept()` (takes/drops `g2m_ioport_lock`), then `g2m_portio_read/write()` re-acquires `g2m_ioport_lock` and can return `X86EMUL_RETRY` if a stubdom concurrently modifies `g2m_ioport_list` via `XEN_DOMCTL_ioport_mapping` (`domctl.c:645,684`). `hvmemul_do_io()` fails to handle `X86EMUL_RETRY` and hits `BUG()` at line 429. Leads: `X43-0014-01`.
- Checked `ioreq_server` lifetime in `hvmemul_do_io()` (344, 367, 417): `ioreq_server_destroy()` pauses the target domain (`ioreq.c:719`) before `xfree(s)`. Note: `hvmemul_do_io()` calls `ioreq_send(s, &p, 0)` on a `p2m_ioreq_server` pointer retrieved from `p2m_get_ioreq_server()` without checking `s->enabled`; the underlying bug in `ioreq_server_map_mem_type()`/`ioreq_send()` lives in `xen/common/ioreq.c` (outside this chunk, already tracked in `XF44-0140`).
- Checked `hwdom_fixup_p2m()` (167-194): `get_gfn()` / `put_gfn()` are properly paired on all paths.

## e. Reference counts
- Checked `hvmemul_acquire_page()` (468-500) and `hvmemul_release_page()` (502-505): `check_get_page_from_gfn()` returns a referenced page only on `0`; `p2m_is_mmio(p2mt)` calls `put_page(*page)` before returning `X86EMUL_UNHANDLEABLE`.
- Checked `hvmemul_do_io_addr()` (507-565): tracks acquired pages in `ram_page[0..nr_pages-1]` and releases every acquired page in `out:`. On `df == 1` straddle, it acquires `ram_gmfn - 1` instead of `ram_gmfn + 1` (wrong page pinned, though no refcount leak). Leads: `X43-0014-02`.
- Checked `hvmemul_map_linear_addr()` (655-791) and `hvmemul_unmap_linear_addr()` (793-824): every page obtained from `hvm_translate_get_page()` is stored in `*mfn++` before any later error branch; `out:` loops `while ( mfn-- > hvmemul_ctxt->mfn ) put_page(...)` on all error paths, and `hvmemul_unmap_linear_addr()` computes the identical `nr_frames` and releases every page ref. No refcount leak or underflow found.

## f. Error paths leaving state half-updated
- Checked `hvmemul_do_io()` (231-250): on `STATE_IORESP_READY` mismatch (lines 236-244), calls `domain_crash(currd)` after setting `vio->req.state = STATE_IOREQ_NONE`; on `data_is_addr` returns `X86EMUL_UNHANDLEABLE`. On `hvm_io_intercept()` returning `X86EMUL_RETRY`, hits `BUG()` before resetting `vio->req.state` (Lead `X43-0014-01`). On `ioreq_send()` failure or `vio->suspended` (lines 418-419), clears `vio->req.state = STATE_IOREQ_NONE`.
- Checked `hvmemul_do_io_addr()` (555-558): updates `mmio_retry` only on `X86EMUL_OKAY` and always sets `*reps = count` after `hvmemul_do_io()`; on early `goto out` before `hvmemul_do_io()`, `*reps` is left unchanged and non-OKAY `rc` is returned.
- Checked `hvmemul_linear_mmio_access()` (1156-1208) and `hvmemul_phys_mmio_access()` (1011-1093): on `X86EMUL_RETRY` mid-access, `cache->size` tracks completed chunks and `latch_linear_to_phys()` holds the first page's GLA->GPFN until completion/cancel (`emulate.c:2811-2813`). If a guest changes PTEs across retries or accesses the same GLA with mismatched size, cached state becomes inconsistent (Leads `X43-0014-04`, `X43-0014-05`).
- Checked `hvmemul_virtual_to_linear()` (990-1008): sets `*reps_p = 0` on single-rep fault and injects `#GP`/`#SS` only for user segments.

## g. Hypercall continuations, preemption, and unbounded work
- No hypercall continuations live in this chunk; all entry points are VM-exit emulation paths.
- Checked all loops for bounded iteration counts:
  - `hvmemul_map_linear_addr` / `hvmemul_unmap_linear_addr`: at most `ARRAY_SIZE(mfn) == 2` iterations.
  - `hvmemul_linear_to_phys`: `*reps` clamped to 4096 at line 848; loop steps by `PAGE_SIZE` (`done < todo`), so at most `4096 * bytes_per_rep / PAGE_SIZE <= 8` iterations for `bytes_per_rep <= 8`. Recursion at line 865 passes `one_rep = 1`, so `reverse` is false on the recursive call (depth <= 1).
  - `hvmemul_phys_mmio_access`: `size <= PAGE_SIZE` and `size <= cache->space` (64), `chunk` is a power of 2 up to 8, so at most ~11 iterations.
  - `hvmemul_find_mmio_cache`: bounded by `ARRAY_SIZE(hvio->mmio_cache) == 3`.
  - `hvmemul_linear_mmio_access`: `size <= cache->space` (64), steps by at least `PAGE_SIZE - offset` then `PAGE_SIZE`, at most 2 iterations.
  - `linear_read` / `linear_write`: single-level recursion when `offset + bytes > PAGE_SIZE` (`part1 = PAGE_SIZE - offset` satisfies `offset + part1 == PAGE_SIZE`, so recursive call cannot recurse again).
- Leads: none.

## h. Debug-only `ASSERT()` checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Audited every `ASSERT`, `ASSERT_UNREACHABLE`, `BUG`, `BUG_ON`, and `domain_crash` in lines 1-1466:
  - `emulate.c:429`: `BUG()` in `default:` of `switch ( rc )` in `hvmemul_do_io()` — reachable in release builds via `X86EMUL_RETRY` from `hvm_io_intercept()` (`g2m_portio_read/write`). Leads: `X43-0014-01`.
  - `emulate.c:455`: `BUG_ON(buffer == NULL)` in `hvmemul_do_io_buffer()` — all callers pass stack/valid non-NULL pointers.
  - `emulate.c:483`: `ASSERT_UNREACHABLE()` in `hvmemul_acquire_page()` — reachable in debug builds when `check_get_page_from_gfn()` returns `-EPERM` for `p2m_mmio_direct` (e.g., driver domain string PIO/MMIO targeting passed-through MMIO BAR, or via `ram_gmfn - 1` from `X43-0014-02`). Release builds fall through safely to `X86EMUL_UNHANDLEABLE`. Leads: `X43-0014-07`.
  - `emulate.c:971`: `ASSERT(offset >= ((reps - 1) * bytes_per_rep))` in `hvmemul_virtual_to_linear()` — reachable in debug builds via `CLZERO` with `EFLAGS.DF == 1` and `base < 56`. Leads: `X43-0014-03`.
  - `emulate.c:1036, 1055, 1064`: `ASSERT_UNREACHABLE()` / `ASSERT((offset + chunk) <= cache->size)` / `ASSERT(offset == cache->size)` in `hvmemul_phys_mmio_access()` — reachable in debug builds via same-GLA multi-size MMIO accesses or concurrent PTE flips between retries; release builds return `X86EMUL_UNHANDLEABLE` on line 1037 and stay within `cache->space` on lines 1058/1072. Leads: `X43-0014-04`.
  - `emulate.c:244, 493, 1060`: `domain_crash()` calls crash only the misbehaving/racing guest domain itself, never the host.
  - Remaining `ASSERT()`s (`175, 176, 279, 290, 426, 432, 460, 553, 680, 696, 707, 721, 748, 771, 810, 820, 900, 1022, 1029, 1045, 1452`): verified invariants hold or guarded by caller/preceding checks.

## i. Uninitialized data copied to a guest
- Checked `null_read()` (92): sets `*data = ~0UL`.
- Checked `ioreq_server_read()` (133): caller `hvm_process_io_intercept()` zeroes `data = 0` (`intercept.c:125`) before calling `ops->read`, and on error returns `X86EMUL_UNHANDLEABLE`.
- Checked `hvmemul_do_io()` (203-213): designated initializer zeroes `p.data` (when `!data_is_addr`) and all padding fields `_pad0`/`_pad1` (XSA-239 fix intact).
- Checked `hvmemul_do_io_buffer()` (462-463): `memset(buffer, 0xff, size)` on `X86EMUL_UNHANDLEABLE` reads.
- Checked `hvmemul_find_mmio_cache()` (1133): `memset(cache->buffer, 0, cache->space)` zeroes the entire MMIO cache buffer upon slot allocation, so even on `X43-0014-04` mismatch no uninitialized Xen heap memory leaks to the guest.
- Checked `hvmemul_insn_fetch()` (1456, 1464): only copies bytes within `insn_buf_bytes` previously populated by `hvm_emulate_init_per_insn()` or `__hvmemul_read()`.
- Leads: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs' state
- Checked 32-bit compatibility mode linear address wraparound: `hvmemul_map_linear_addr()` (692-693) and `hvmemul_virtual_to_linear()` (977-978) truncate stepped linear addresses to `uint32_t` when `addr_size < 64` / `!= 64`, but `hvmemul_linear_to_phys()` (888), `hvmemul_linear_mmio_access()` (1193, r43-only multi-page loop), `linear_read()` (1269), and `linear_write()` (1340) step `addr` / `gla` across a 4 GiB boundary without 32-bit truncation. Leads: `X43-0014-06`.
- Checked `hvmemul_virtual_to_linear()` (977): tests `addr_size != 64` rather than `!cs->l` (affects 64-bit mode with 0x67 address-size override on reverse string op, guest-local; noted under `X43-0014-06` / ledger).
- Checked PV vs HVM vs PVH: all functions in this file are HVM/PVH-only (`CONFIG_HVM=y`). PVH guests reach the same HVM emulation paths (e.g., emulated MMIO/PIO/vLAPIC/vIOAPIC/HPET), while HVM guests with PV stubdoms also have ioreq servers and passthrough I/O port mappings (`g2m_ioport_list`).
- Checked other vCPUs' state: `hvmemul_cancel()` is only called on paused target vCPUs (`vlapic_init_sipi_one`, `domctl`, `VCPUOP_initialise`). Concurrent guest vCPU page-table modifications during multi-cycle MMIO replay are handled via `known_gla()`, `hvm_mmio_cache`, and `domain_crash()` on replay mismatch (edge cases covered by `X43-0014-04` and `X43-0014-05`).

## k. XSM checks for stub domains and driver domains
- No XSM hooks are invoked directly inside `xen/arch/x86/hvm/emulate.c:1-1466`.
- Checked interaction with stubdom `XSM_DM_PRIV` hypercalls: `XEN_DOMCTL_ioport_mapping` (`xen/arch/x86/domctl.c:630`, `XSM_DM_PRIV`) is callable by a PV stubdom against its target HVM domain when the stubdom holds `ioports_access_permitted` for the machine port (granted by `libxl_pci.c:1459` for passthrough PCI devices with `PCI_BAR_IO` and `libxl_pci.c:2641` for VGA passthrough), which triggers the `g2m_portio` `X86EMUL_RETRY` race into `hvmemul_do_io()` `BUG()`. Leads: `X43-0014-01`.
- Checked `hwdom_fixup_p2m()` (167-194): gated by `is_hardware_domain(currd)` at `emulate.c:372`, unreachable by stub domains or driver domains.

## l. Chunk's own XSA history (`xsa-history.tsv`)
- `XSA-190` (`3ab81e01104d`, CR0.TS/CR0.EM in `hvmemul_get_fpu`): outside lines 1-1466 (lives in second half of `emulate.c`).
- `XSA-203` (`74dcd0ce6f4f`, VMFUNC NULL check): outside lines 1-1466.
- `XSA-239` (`0d4732ac29b6`, prefill `p.data = data_is_addr ? data : 0` in `hvmemul_do_io`): fix is present at `emulate.c:210`, and `hvm_process_io_intercept()` zeroes `data` at `intercept.c:125,164`. No sibling uninitialized `ioreq_t.data` or read-buffer leak remains in lines 1-1466.
- `XSA-491` (`7787f8e9396d`, locking `g2m_ioport_list` traversal; removed `hvio->g2m_ioport` in `hvmemul_cancel`): fix IS present in `r43` (included in Xen 4.19.6), and THAT fix introduced `return X86EMUL_RETRY;` in `g2m_portio_read/write()` (`io.c:194,228`).
- `XSA-510` (`62aff073266b`, add `case X86EMUL_RETRY:` to `hvmemul_do_io()` switch): **FIX IS MISSING** from both `r43` (`Xen 4.19.6-9`) and `r44` (`Xen 4.22.0-1`)! Because `XSA-491` is present in `r43` and `XSA-510` is not, `hvmemul_do_io()` at line 293-429 is directly vulnerable to `XSA-510` (host `BUG()`). Leads: `X43-0014-01`.
