# Bug-Class Checklist — Chunk X44-0031 (`xen/arch/x86/hvm/emulate.c:1-1473`)

Tree: `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` 4.22.0-1, `xen/.config` release build with `# CONFIG_DEBUG is not set`, `# CONFIG_XSM is not set`, `# CONFIG_TRACEBUFFER is not set`, `# CONFIG_MEM_PAGING is not set`, `# CONFIG_MEM_SHARING is not set`).

## a. Sizes, counts and indices from a guest
- Checked `hvmtrace_io_assist` (`emulate.c:59-87`): `size` is set to 4 or 8 and doubled to at most 16 bytes inside `unsigned char buffer[16]`.
- Checked `set_context_data` (`emulate.c:104-119`): `safe_size = min(size, curr->arch.vm_event->emul.read.size)`; `emul.read.size` is copied from `vm_event_response_t` (`xen/arch/x86/vm_event.c:282,298`) without clamping to `sizeof(emul.read.data)`, though `vm_event` is dom0-only (`XSM_PRIV`) and off under Qubes defaults.
- Checked `hvmemul_do_io` (`emulate.c:211-470`): line 222 narrows `*reps` (`unsigned long`) to `p.count` (`uint32_t`), bounded because all multi-rep callers clip `*reps` to `<= 4096` (`hvmemul_virtual_to_linear:980`, `hvmemul_linear_to_phys:870`); line 236 `(size > sizeof(long)) || (size & (size - 1))` permits `size == 0` in isolation, checked all callers (`handle_pio`, `hvmemul_phys_mmio_access`, `hvmemul_rep_*`, `hvmemul_{read,write}_io`) and confirmed all pass `size` in `{1, 2, 4, 8}`; GFN-boundary rep truncation at lines 283-293 checked for `df == 0` and `df == 1`.
- Checked `hvmemul_do_io_addr` (`emulate.c:529-587`): checked `count` formula at lines 548-552 and adjacent-page acquisition at line 563 across all `page_off` (0..4095), `size` (1, 2, 4, 8), and `df` (0, 1). Found wrong formula and wrong adjacent GFN (`ram_gmfn - 1` instead of `ram_gmfn + 1`) when `df == 1`, plus `ram_gmfn == 0` underflow to `~0UL`.
- Checked `hvmemul_map_linear_addr` (`emulate.c:677-813`) and `hvmemul_unmap_linear_addr` (`emulate.c:815-846`): `nr_frames` expression handles `bytes == 0` via `- !!bytes`, 64-bit wraparound truncates to `unsigned int` = 2, bounded by `ARRAY_SIZE(hvmemul_ctxt->mfn)` (2); callers pass `bytes <= 512`.
- Checked `hvmemul_linear_to_phys` (`emulate.c:854-938`): `*reps` clipped to 4096, `todo = *reps * bytes_per_rep` cannot overflow (`<= 32768`), `done` calculation checked for `reverse == 0` and `reverse == 1`; checked page-boundary `addr` advance at line 910 for 32-bit wraparound.
- Checked `hvmemul_virtual_to_linear` (`emulate.c:941-1031`): `*reps_p` clipped to 4096; checked backwards offset subtraction `offset - (reps - 1) * bytes_per_rep` at lines 987-995 against all callers including `CLZERO` (`0f01.c:236`).
- Checked `hvmemul_phys_mmio_access` (`emulate.c:1033-1115`), `hvmemul_find_mmio_cache` (`emulate.c:1125-1163`), `hvmemul_linear_mmio_access` (`emulate.c:1178-1215`): checked `offset + size > cache->space` (64), `offset < cache->skip`, `buffer_offset = gla - start_gla`, `chunk` power-of-2 reduction, and `offset + chunk` vs `cache->size`.
- Checked `linear_read` (`emulate.c:1256-1325`) and `linear_write` (`emulate.c:1327-1382`): checked page-boundary split `offset + bytes > PAGE_SIZE`, `addr += part1`, and MMIO cache range comparisons at lines 1296-1298 and 1356-1358 for 64-bit unsigned wraparound.
- Checked `hvmemul_insn_fetch` (`emulate.c:1429-1473`): `uint8_t insn_off` handles 16/32/64-bit IP wrap, lines 1456-1457 bound `insn_off` and `insn_off + bytes` against `sizeof(hvmemul_ctxt->insn_buf)` (16).
- Leads produced: `X44-0031-02`, `X44-0031-04`, `X44-0031-05`, `X44-0031-06`, `X44-0031-07`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Enumerated every array subscript in lines 1-1473 (`emulate.c:80, 82, 541, 564, 584, 692, 784, 823, 873, 1080, 1081, 1089, 1094, 1134, 1145, 1154, 1398, 1463, 1471`).
- `ram_page[nr_pages]`, `mfn[0]`, `mmio_cache[i]` (`i < 3`), and `seg_reg[x86_seg_ss]` use sequential or constant indices, not guest-controlled indices.
- `cache->buffer[offset]` (`offset = gla - start_gla`, `< 64`) and `insn_buf[insn_off]` (`insn_off < 16`) index per-vCPU buffers holding only the guest's own MMIO/instruction bytes, matching Xen's own conventions (`xen/arch/x86/mm/shadow/hvm.c:160-170`, `hvmemul_read_cache`).
- Leads produced: none.

## c. Guest memory double-fetch and `copy_from_guest` / `copy_to_guest`
- Confirmed no PV `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in `emulate.c:1-1473`.
- Checked all HVM guest memory accesses: `hvm_copy_from_guest_phys` (`ioreq_server_read:134`), `hvm_copy_{from,to}_guest_linear` (`linear_read:1299`, `linear_write:1359`), `hvm_translate_get_page` (`hvmemul_map_linear_addr:720`), `check_get_page_from_gfn` (`hvmemul_acquire_page:496`), `paging_gva_to_gfn` (`hvmemul_linear_to_phys:896,911`).
- Checked multi-fetch/TOCTOU across retry cycles:
  - `hvmemul_insn_fetch` caches fetched instruction bytes in `insn_buf[]` / `hvio->mmio_insn[]` to prevent instruction double-fetch.
  - `hvmemul_do_io:353` unlocked `get_gfn_query_unlocked` for `p2m_ioreq_server` handles unmap races via `s == NULL -> X86EMUL_RETRY`.
  - `linear_read`/`linear_write` + `hvmemul_phys_mmio_access`: 2-vCPU guest PTE flip between RAM and MMIO across retry cycles reaches `offset < cache->skip` (RAM->MMIO flip) and, on 64-bit wraparound, bypasses the MMIO cache guard (MMIO->RAM flip) to reach `offset != cache->size`.
  - `hvmemul_rep_{ins,outs,movs}` check `get_gfn_query_unlocked` only on `ram_gmfn` before calling `hvmemul_do_io_addr`, leaving `ram_gmfn + 1` (and `ram_gmfn - 1` under `df == 1`) unchecked until `hvmemul_acquire_page` (or completely skipped for `ram_gmfn + 1` when `df == 1`).
- Leads produced: `X44-0031-02`, `X44-0031-03`, `X44-0031-05`, `X44-0031-06`.

## d. Locking, RCU, vCPU/domain teardown races, and use-after-free
- Checked `hvmemul_cancel` (`emulate.c:153-165`) and all 5 callers (`vlapic_init_sipi_one`, `arch_set_info_hvm_guest`, `hvm_set_info_guest`, `hvm_load_cpu_ctxt`, `domctl.c:1087`): all execute with the target vCPU paused or uninitialized; `vcpu_ioreq_handle_completion` (`ioreq.c:211-249`) drains any pending `sv->pending` entry safely after `hvmemul_cancel` clears `vio->req.state` and `vio->completion`.
- Checked `hwdom_fixup_p2m` (`emulate.c:168-209`): locks GFN via `get_gfn`/`put_gfn` around `set_mmio_p2m_entry`.
- Checked per-vCPU emulation fields (`hvio->mmio_cache`, `hvio->mmio_access`, `vio->req`, `hvmemul_ctxt->mfn`): accessed exclusively by `current` while executing, freed only in `hvmemul_cache_destroy` on vCPU teardown.
- Checked cross-component lock-drop race in `hvmemul_do_io` (`emulate.c:299-453`): `g2m_portio_accept` releases `g2m_ioport_lock` before `g2m_portio_{read,write}` re-acquires it (`io.c:178,189,223`), and `subpage_mmio_accept` uses unlocked `get_gfn_query_unlocked` before `subpage_mmio_{read,write}` takes `get_gfn_query` (`mmio.c:16,46,91`); concurrent stubdom unmap causes `hvm_io_intercept()` to return `X86EMUL_RETRY`, hitting `BUG()` at `emulate.c:452`.
- Leads produced: `X44-0031-01`.

## e. Reference counts
- Checked `hwdom_fixup_p2m` (`emulate.c:193-206`): `page_get_owner_and_reference(pg)` paired with `put_page(pg)` when `owner != NULL`; `get_gfn` paired with `put_gfn`.
- Checked `hvmemul_acquire_page` (`emulate.c:491-522`) and `hvmemul_release_page` (`emulate.c:524-527`): `check_get_page_from_gfn` releases page references internally on all non-zero returns (`memory.c:2088-2114`), and `hvmemul_acquire_page:517` calls `put_page(*page)` before returning on `p2m_is_mmio(p2mt)`.
- Checked `hvmemul_do_io_addr` (`emulate.c:529-587`): `nr_pages` increments only after `X86EMUL_OKAY` and `out:` releases all `nr_pages` entries; however, when `df == 1` and `page_off + size > PAGE_SIZE`, line 563 acquires `ram_gmfn - 1` instead of `ram_gmfn + 1`, so `ram_gmfn + 1` has no page reference acquired during the access.
- Checked `hvmemul_map_linear_addr` (`emulate.c:677-813`) and `hvmemul_unmap_linear_addr` (`emulate.c:815-846`): every `hvm_translate_get_page` success is stored in `mfn[]` and released in `out:` on all error paths (including `vmap()` failure) or in `hvmemul_unmap_linear_addr` across all 5 callers (`hvmemul_write`, `hvmemul_rmw`, `hvmemul_blk`, `hvmemul_cmpxchg`, `hvmemul_cache_op`).
- Leads produced: `X44-0031-02`.

## f. Error paths leaving state half-updated
- Checked `hvmemul_do_io:251-265`: on `STATE_IORESP_READY` mismatch, `domain_crash(currd)` is called and execution continues to `finish_access:` when `!data_is_addr`, copying `size <= 8` bytes from `p.data` before the crashed domain exits.
- Checked `hvmemul_do_io:308-453`: `X86EMUL_RETRY` from `hvm_io_intercept()` leaves `vio->req.state` at `STATE_IOREQ_READY` and falls into `default: BUG();` at line 452.
- Checked `hvmemul_linear_to_phys:887-893`: propagates `*reps = one_rep` on nested call failure.
- Checked `hvmemul_phys_mmio_access:1075-1096`: when entered with `offset < cache->size` and `offset + chunk > cache->size`, or with `offset > cache->size` after 64-bit wraparound cache bypass, release builds return zero-padded bytes or mis-increment `cache->size += chunk`.
- Checked `hvmemul_map_linear_addr:756-780`: multi-frame error paths jump to `out:` and drop all prior page refs.
- Leads produced: `X44-0031-01`, `X44-0031-05`, `X44-0031-06`.

## g. Hypercall continuations and preemption / unbounded work
- Confirmed no hypercall continuations exist in `emulate.c:1-1473` (reached via VM exits).
- Verified upper bounds on all loops in the chunk: `hvmemul_do_io_addr` (`nr_pages <= 2`, `count <= 4096`), `hvmemul_map_linear_addr` / `hvmemul_unmap_linear_addr` (`nr_frames <= 2`), `hvmemul_linear_to_phys` (`*reps <= 4096`, `todo <= 32768`, at most 9 page walks), `hvmemul_phys_mmio_access` (`size <= 64`, at most 8 power-of-2 chunks), `hvmemul_find_mmio_cache` (`mmio_cache_count <= 3`), `linear_read` / `linear_write` (at most 1 recursive page-boundary split because callers pass `bytes <= 64`).
- Leads produced: none.

## h. `ASSERT()`, `ASSERT_UNREACHABLE()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- Audited every assertion and crash statement in `emulate.c:1-1473`:
  - `emulate.c:452`: `BUG()` in `hvmemul_do_io` reachable via `X86EMUL_RETRY` from `hvm_io_intercept()` (`g2m_portio_{read,write}`, `subpage_mmio_{read,write}`, `vpci_*`).
  - `emulate.c:478`: `BUG_ON(buffer == NULL)` in `hvmemul_do_io_buffer`; verified all callers pass non-NULL pointers.
  - `emulate.c:506`: `ASSERT_UNREACHABLE()` in `hvmemul_acquire_page` reachable on `-EPERM` from `check_get_page_from_gfn()` when `gmfn` is `p2m_mmio_direct`.
  - `emulate.c:993`: `ASSERT(offset >= ((reps - 1) * bytes_per_rep))` in `hvmemul_virtual_to_linear` reachable via AMD `CLZERO` (`0f01.c:236`) with `EFLAGS.DF=1` and `base < 56`.
  - `emulate.c:1058, 1077, 1086`: `ASSERT_UNREACHABLE()` (`offset < cache->skip`), `ASSERT((offset + chunk) <= cache->size)`, and `ASSERT(offset == cache->size)` in `hvmemul_phys_mmio_access` reachable via same-GLA smaller-then-larger MMIO read or 2-vCPU guest PTE flip (including 64-bit wraparound).
  - `emulate.c:259, 515, 1082`: `domain_crash(currd)` paths checked; only affect the misbehaving guest domain itself.
  - Checked remaining assertions (`emulate.c:176, 177, 294, 305, 449, 455, 483, 575, 702, 718, 729, 743, 770, 793, 832, 842, 922, 1044, 1051, 1067, 1197, 1459`).
- Leads produced: `X44-0031-01`, `X44-0031-03`, `X44-0031-04`, `X44-0031-05`, `X44-0031-06`.

## i. Uninitialized data copied to a guest
- Checked `null_read:93` (writes full 64-bit `~0UL`), `set_context_data:113-114` (zero-fills tail `size - safe_size`), `hvmemul_do_io:225` (`.data = data_is_addr ? data : 0`, XSA-239 fix intact), `hvmemul_do_io_buffer:485-486` (`memset(buffer, 0xff, size)` on `X86EMUL_UNHANDLEABLE` read), `hvmemul_find_mmio_cache:1155` (`memset(cache->buffer, 0, cache->space)` on cache slot init), `hvmemul_insn_fetch:1463,1471` (copies only initialized bytes up to `insn_buf_bytes`), and `hvmtrace_io_assist:62-86` (all `size` bytes written before `trace()`).
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- Checked 32-bit compatibility mode (`ctxt.addr_size < 64` with 4-level paging): `hvmemul_map_linear_addr:714-715` and `hvmemul_virtual_to_linear:999-1000` truncate `addr` to `uint32_t`, whereas `hvmemul_linear_to_phys:910`, `linear_read:1276`, and `linear_write:1347` do not truncate `addr` after advancing across a page boundary.
- Checked HVM vs PVH vs PV reachability: PV domains use `pv/emul-priv-op.c`; both PVH AppVMs and HVM/driver domains reach `emulate.c`, while stubdom-assisted races (`XEN_DOMCTL_ioport_mapping`, `XEN_DOMCTL_memory_mapping`) and `data_is_ptr` ioreqs apply to HVM qubes with PV64 stub domains.
- Checked cross-vCPU interactions: `hvmemul_cancel` via `vlapic_init_sipi_one` (guest INIT/SIPI) and `arch_set_info_hvm_guest` (`VCPUOP_initialise`) pauses target vCPU first; concurrent vCPU guest PTE modifications interact with `hvmemul_phys_mmio_access` and `linear_read`/`linear_write`.
- Leads produced: `X44-0031-01`, `X44-0031-05`, `X44-0031-06`, `X44-0031-07`.

## k. XSM checks for stub domains and driver domains
- Checked all functions in `emulate.c:1-1473` for direct privileged operations: `hwdom_fixup_p2m` is gated by `is_hardware_domain(currd)` (`emulate.c:387`), and `set_context_data` is gated by `vm_event_is_enabled(curr)` (`emulate.c:108`, dom0-only `XSM_PRIV` in `xen/include/xsm/dummy.h:151-175`).
- Checked cross-component XSM permissions for `XEN_DOMCTL_ioport_mapping` (`xen/arch/x86/domctl.c:712`, `xen/include/xsm/dummy.h:687`) and `XEN_DOMCTL_memory_mapping`: both use `XSM_DM_PRIV`, allowing a target HVM domain's PV64 stub domain to invoke them concurrently with guest I/O.
- Leads produced: `X44-0031-01`.

## l. Chunk XSA history (`XSA-190`, `XSA-203`, `XSA-239`, `XSA-491`, `XSA-510`)
- `XSA-510` (`62aff07326`, missing `case X86EMUL_RETRY:` in `hvmemul_do_io`): checked `r44` (`emulate.c:308-453`) and `r43` (`emulate.c:293-430`). The fix is absent in both `r44` and `r43`.
- `XSA-491` (`7787f8e939`, locking `g2m_ioport_list` traversal and removing `hvio->g2m_ioport`): fix is present in both `r44` and `r43`, and its `return X86EMUL_RETRY;` paths in `g2m_portio_{read,write}` (`io.c:193,227` in `r44`; `io.c:194,228` in `r43`) directly expose the missing `XSA-510` fix in `hvmemul_do_io`.
- `XSA-239` (`0d4732ac29`, prefill `.data` in `hvmemul_do_io`): fix is present at `emulate.c:225` and `intercept.c:124,163`; checked all other read/write paths in lines 1-1473 for partial initialization gaps.
- `XSA-190` (`3ab81e0110`) and `XSA-203` (`74dcd0ce6f`): modify `hvmemul_get_fpu` and `hvmemul_vmfunc`, both outside lines 1-1473.
- Leads produced: `X44-0031-01`.
