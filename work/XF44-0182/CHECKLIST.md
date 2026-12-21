# Bug-Class Checklist: X44-0182

Chunk: `X44-0182` | tree `r44` | `xen/arch/x86/include/asm/x86_64/system.h:1-62`
Functions: `__cmpxchg16b` (16-33), `cmpxchg16b_local_` (35-52)
Macros reviewed in range: `cmpxchg` (4-6), `cmpxchg16b` (54-60)

## a. Sizes, counts, and indices from a guest
- Checked `cmpxchg(ptr, o, n)` (lines 4-6): passes `(unsigned long)(o)`, `(unsigned long)(n)`, and compile-time `sizeof(*(ptr))` to `__cmpxchg()`.
- Checked `__cmpxchg16b()` (lines 16-33) and `cmpxchg16b_local_()` (lines 35-52): fixed-width 16-byte `__uint128_t` operands split into little-endian `uint64_t lo, hi` without arithmetic, counts, or indices.
- Checked `cmpxchg16b(ptr, o, n)` (lines 54-60): enforces `BUILD_BUG_ON(sizeof(*(o)) != sizeof(__uint128_t))` and `BUILD_BUG_ON(sizeof(*(n)) != sizeof(__uint128_t))` at compile time (`sizeof(*(ptr))` is intentionally unchecked because `amd/iommu_map.c:187` updates the low 16 bytes of a 32-byte `struct amd_iommu_dte`).
- Checked guest-reachable caller `hvmemul_cmpxchg()` (`xen/arch/x86/hvm/emulate.c:1782-1799`): enters `case 16:` only from `x86emul_0fc7()` (`xen/arch/x86/x86_emulate/0fc7.c:113-120,172`) with `s->op_bytes = 16`.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked lines 1-62: no array indexing or table lookup exists in this header. Callers compute `ptr` outside this chunk (translated guest RAM mapping in `hvm/emulate.c`, or IOMMU descriptor table entries in `amd/iommu_intr.c`, `amd/iommu_map.c`, `vtd/intremap.c`, `vtd/iommu.c`).
- Leads: none.

## c. Guest memory read twice (double fetch) or unchecked guest handles
- Checked lines 1-62: no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in this header.
- Checked `__cmpxchg16b()` (line 22) and `cmpxchg16b_local_()` (line 41): `*newp` and `*oldp` are read once into local unions `new` and `old` (pointing to Xen's local `mmvalp` stack buffer in `hvmemul_cmpxchg`, not guest memory); guest RAM at `ptr` is read/compared/written atomically in one `cmpxchg16b` instruction.
- Checked `0fc7.c:131,172`: `x86emul_0fc7()` reads guest memory via `ops->read()` before invoking `ops->cmpxchg()`, which matches `CMPXCHG16B` semantics because a concurrent guest modification causes `cmpxchg16b` to return the updated memory value into `RDX:RAX` with `ZF=0`.
- Leads: none.

## d. Locking, ordering, RCU, teardown races, and use after free
- Checked lines 16-33 (`__cmpxchg16b`) and lines 35-52 (`cmpxchg16b_local_`): leaf primitives taking no locks; `__cmpxchg16b()` uses `lock cmpxchg16b` for SMP atomicity, while `cmpxchg16b_local_()` omits `lock` solely for unlocked guest `cmpxchg16b` emulation (`hvm/emulate.c:1787-1790`).
- Checked inline-asm clobbers: unlike `__cmpxchg()` (`xen/arch/x86/include/asm/system.h:89-107`), `__cmpxchg16b()` specifies `[ptr] "+m" (*(volatile __uint128_t *)ptr)` without a `"memory"` clobber (carried over from commits `e0116acbbd` and `3214c0220f`). Checked all five inlined call sites in `r44`:
  - `xen/arch/x86/hvm/emulate.c:1788` (`hvmemul_cmpxchg`): preceded by `hvmemul_map_linear_addr()` (calls external `hvm_translate_get_page()`, holding a page ref across the instruction) and followed by `hvmemul_unmap_linear_addr()` (calls external `paging_mark_dirty()` and `put_page()`), with data dependence through `cur`.
  - `xen/drivers/passthrough/amd/iommu_intr.c:227` (`update_intremap_entry`): executed under `spin_lock_irqsave`/`spin_unlock_irqrestore` on local `irte` and followed by `amd_iommu_flush_intremap()`.
  - `xen/drivers/passthrough/amd/iommu_map.c:187` (`amd_iommu_set_root_page_table`): executed under `spin_lock_irqsave(&iommu->lock)`/`spin_unlock_irqrestore(&iommu->lock)` on local `ldte` and followed by `amd_iommu_flush_device()`.
  - `xen/drivers/passthrough/vtd/intremap.c:197` (`update_irte`): executed under `spin_lock_irqsave(&iommu->intremap.lock)`/`spin_unlock_irqrestore`, followed by `iommu_sync_cache()` (external `cache_writeback()`) and external `iommu_flush_iec_index()`.
  - `xen/drivers/passthrough/vtd/iommu.c:1606` (`domain_context_mapping_one`): executed under `spin_lock(&iommu->lock)` after `spin_unlock(&hd->arch.mapping_lock)` and followed by `iommu_sync_cache()` and `spin_unlock(&iommu->lock)`.
  No current call site relies on `__cmpxchg16b()` alone as a compiler barrier for unrelated memory, and page/lock lifetimes prevent use-after-free races.
- Leads: none.

## e. Reference counts
- Checked lines 1-62: no page, domain, RCU, or grant reference counts are manipulated here.
- Checked `hvmemul_cmpxchg()` (`hvm/emulate.c:720-837,1751,1807`): `hvmemul_map_linear_addr()` acquires a page reference via `hvm_translate_get_page()` and `hvmemul_unmap_linear_addr()` releases it on exit.
- Leads: none.

## f. Error paths that leave state half-updated
- Checked lines 16-52: neither function has error branches or partial updates; on mismatch `cmpxchg16b` leaves `*ptr` untouched and returns the observed 128-bit value in `RDX:RAX` (`prev.raw`). Callers check `cur != *old` / `res != old` (`hvm/emulate.c:1791`, `amd/iommu_intr.c:234`, `amd/iommu_map.c:193`, `vtd/intremap.c:205`, `vtd/iommu.c:1612`).
- Leads: none.

## g. Hypercall continuations and preemption
- Checked lines 1-62: single-instruction inline primitives with no loops, continuations, or unbounded work.
- Leads: none.

## h. Debug-only `ASSERT()`s and guest-reachable `BUG()`/`#UD`/`#GP`/`#PF` paths
- Checked `ASSERT(cpu_has_cx16)` at line 24 (`__cmpxchg16b`) and line 43 (`cmpxchg16b_local_`): absent in release builds (`CONFIG_DEBUG` is unset in `xen/.config`); executing `cmpxchg16b` without host CX16 would raise ring-0 `#UD`. Verified release-build checks at every caller: `0fc7.c:115` (`host_and_vcpu_must_have(cx16)`), `hvm/emulate.c:1783` (`if ( cpu_has_cx16 )`), `amd/iommu_intr.c:647`, `amd/pci_amd_iommu.c:311`, `vtd/intremap.c:152`, and `vtd/iommu.c:2621`.
- Checked `ASSERT(!((unsigned long)_p & 0xf))` at line 56 (`cmpxchg16b` macro): absent in release builds, and `hvmemul_cmpxchg()` invokes `__cmpxchg16b()` and `cmpxchg16b_local_()` directly without this macro. Executing `cmpxchg16b` on a non-16-byte-aligned address raises ring-0 `#GP(0)` with no `_ASM_EXTABLE` fixup. Verified alignment enforcement at every caller:
  - In `0fc7.c:116-118`, `is_aligned(s->ea.mem.seg, s->ea.mem.off, 16, ctxt, ops)` (`x86_emulate/private.h:811-833`) injects guest `#GP(0)` when misaligned. Its 64-bit segment-base handling matches `hvm_vcpu_virtual_to_linear()` (`hvm/hvm.c:2604-2625`) because `hvm_emulate_init_per_insn()` (`hvm/emulate.c:2955-2966`) sets `ctxt.addr_size = 64` iff `lma && cs.l`, `hvm_emulate_ops.read_segment` is non-NULL (`hvm/emulate.c:2708`), and `hvmemul_map_linear_addr()` (`hvm/emulate.c:797`) returns `mapping + (linear & ~PAGE_MASK)` from a page-aligned directmap/vmap base. Verified no other `ops->cmpxchg` site in `x86_emulate/` passes `bytes == 16` (`x86_emulate.c:1028,1430-1433,1492-1495,5201,8323`).
  - All four IOMMU callers index page-aligned arrays of 16-byte (`union irte128`, `struct iremap_entry`, `struct context_entry`) or 32-byte (`struct amd_iommu_dte`) structures.
- Checked `ptr` fault safety in `hvmemul_cmpxchg()`: `hvmemul_map_linear_addr()` (`hvm/emulate.c:720-797`) only returns a non-NULL mapping for writable RAM (`p2m_is_ram` or foreign RAM via `get_page_from_mfn_and_type` in `p2m.c:346-371`), rejecting `p2m_is_discard_write`, `p2m_ioreq_server`, `p2m_mmio_direct`, and `p2m_is_grant`.
- Checked `*oldp` / `*newp` dereferences (lines 22, 41): Xen builds with `-mno-mmx -mno-sse` (`xen/arch/x86/arch.mk:35`), avoiding aligned XMM loads, and callers also supply 16-byte-aligned buffers (`DECLARE_ALIGNED(mmval_t, mmval)` at `x86_emulate.c:1276` and `__uint128_t` structs/unions).
- Leads: none.

## i. Uninitialized data copied to a guest
- Checked `prev` union (lines 19-22, 38-41): two contiguous `uint64_t` fields (`lo`, `hi`) totaling 16 bytes with no padding, both unconditionally assigned by `"=a" (prev.lo)` and `"=d" (prev.hi)` before returning `prev.raw`. In `hvmemul_cmpxchg()` and `0fc7.c:151-152`, `cur` is returned in guest `RAX` and `RDX` with no uninitialized bytes.
- Leads: none.

## j. 32-bit compat translation; PV, HVM, and PVH differences; other vCPUs
- Checked mode gating: `x86_64/system.h` is x86-64 host-only; `cmpxchg16b` requires `REX.W`, which `x86_emulate/decode.c:1067-1070` ignores outside `mode_64bit()` (and `x86_emulate.c:5446` dispatches only legacy `0f c7`, not VEX/EVEX). `CONFIG_PV32` is unset in Qubes `xen/.config`.
- Checked PV vs HVM/PVH: HVM and PVH guests both reach `hvmemul_cmpxchg()`; PV guests use `ptwr_emulated_cmpxchg()` (`pv/ro-page-fault.c:235`), which only handles `intpte_t` (8 bytes) and does not call `__cmpxchg16b` or `cmpxchg16b_local_`.
- Checked concurrent vCPUs: concurrent guest writes to the same guest page either succeed or fail atomically via hardware `lock cmpxchg16b` (with `LOCK` prefix) or follow unlocked `cmpxchg16b` semantics (without `LOCK`), with no cross-domain or hypervisor corruption.
- Leads: none.

## k. XSM checks for stub domains and driver domains
- Checked lines 1-62: low-level atomic helpers with no hypercall, domctl, or sysctl entry points. `hvmemul_cmpxchg()` operates only on the calling guest's own translated RAM, and the IOMMU callers sit behind hypercall/domctl privilege checks outside this chunk.
- Leads: none.

## l. Chunk XSA history
- Checked `xsa-history.tsv`: no XSAs recorded for `xen/arch/x86/include/asm/x86_64/system.h` (`-`). Its parent header `xen/arch/x86/include/asm/system.h` records `XSA-240` (linear pagetable reference counting / `cmpxchg` usage in `mm.c`), which does not involve 16-byte compare-and-exchange primitives.
- Checked `git log --follow` in upstream `/srv/qubes-lab/repos/xen`: commits touching `x86_64/system.h` are `e0116acbbd`, `17cd662168`, `cb68799b45`, `3214c0220f`, `1bc30c076a`, `725381a5ea`, and `d9e225afe6` (adding `const` to `(const void *)` casts in `cmpxchg16b()` for MISRA rule 11.8); none are security fixes for this header.
- Leads: none.
