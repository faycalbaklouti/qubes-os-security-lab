# Bug-Class Checklist — Chunk X44-0066 (`xen/arch/x86/include/asm/guest_pt.h:1-455`)

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `SUPERPAGE_RSVD(bit)` (`xen/arch/x86/include/asm/guest_pt.h:28-29`): uses `1UL << (bit)` with compile-time constants `GUEST_L2_PAGETABLE_SHIFT` (`21` or `22`) and `GUEST_L3_PAGETABLE_SHIFT` (`30`), producing masks over bits `20:13`, `21:13`, and `29:13` while excluding bit `12` (`_PAGE_PSE_PAT`).
- Checked `fold_pse36` and `unfold_pse36` (`xen/arch/x86/include/asm/guest_pt.h:31-38`): both use unsigned 64-bit masks (`0x1ffUL << 13`, `0x1ffUL << 32`) and shift by `19` (`32 - 13`), avoiding signed shift behavior or truncation of bits `39:32` and bit `40` (mapped to PDE bit `21`).
- Checked 2-level PTE/PDE GFN and flag helpers (`xen/arch/x86/include/asm/guest_pt.h:59-77`): `guest_intpte_t` is `uint32_t`, so `>> PAGE_SHIFT` is an unsigned logical shift and `& 0xfff` isolates bits `11:0`.
- Checked 3-level and 4-level PTE/PDE/PDPTE/PML4E helpers (`xen/arch/x86/include/asm/guest_pt.h:132-170`) and `xen/arch/x86/include/asm/page.h:61-101`, `xen/arch/x86/include/asm/x86_64/page.h:104-126`: `l{1,2,3,4}e_get_paddr` masks with `PADDR_MASK & PAGE_MASK` (bits `51:12`), `get_pte_flags` and `put_pte_flags` pack/unpack 24-bit unsigned flags with `(intpte_t)` (`u64`) casts before `<< 40`, and `get_pte_pkey` (`MASK_EXTR(..., _PAGE_PKEY_BITS)`) bounds the protection key to `0..15` so `pkey * PKEY_WIDTH` (`0..30`) at `xen/arch/x86/mm/guest_walk.c:408` cannot shift past 31.
- Checked table index macros (`xen/arch/x86/include/asm/guest_pt.h:79-82, 88-90, 104-107, 172-175`):
  - For `GUEST_PAGING_LEVELS == 2`, `guest_l1_table_offset` and `guest_l2_table_offset` (`guest_pt.h:79-82`) mask with `GUEST_L{1,2}_PAGETABLE_ENTRIES - 1` (`1023`), matching the 1024-entry 32-bit tables.
  - For `GUEST_PAGING_LEVELS == 3` (PAE), `guest_pt.h:90` defines `GUEST_L3_PAGETABLE_ENTRIES` as `4`, but `guest_pt.h:174` defines `#define guest_l3_table_offset(a) l3_table_offset(a)`, which masks with `L3_PAGETABLE_ENTRIES - 1` (`511`, from `xen/arch/x86/include/asm/page.h:198-199` and `page-bits.h:15`) instead of `GUEST_L3_PAGETABLE_ENTRIES - 1` (`3`). When `guest_walk_tables` (`xen/arch/x86/mm/guest_walk.c:221-226`, compiled via `guest_walk_3.c`) receives a `va` with bits `38:32` non-zero (for example via 64-bit address arithmetic across `0x100000000UL` or `0UL - PAGE_SIZE` in `xen/arch/x86/hvm/hvm.c:3401`, `xen/arch/x86/hvm/emulate.c:910,1276,1347`, or `hvm_task_switch` in `hvm.c:3126,3183`), `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]` indexes `4..511` (up to `4088` bytes past `top_map`), reading past the end of the mapped 4 KiB guest `CR3` frame `top_mfn` whenever `(cr3 & 0xfe0) + index * 8 >= 4096`.
- Checked `guest_rsvd_bits` (`xen/arch/x86/include/asm/guest_pt.h:275-280`): shifts `1UL << v->domain->arch.cpuid->extd.maxphysaddr`, where `recalculate_cpuid_policy` (`xen/arch/x86/cpu-policy.c:1031-1035`) and `domain_max_paddr_bits` (`xen/arch/x86/domain.c:2674-2693`) clamp `maxphysaddr` to `[32, 48]` for HAP domains (and `<= PADDR_BITS == 52` overall), within `0..63`.
- Checked `guest_walk_to_gfn`, `guest_walk_to_gpa`, and `guest_walk_to_page_order` (`xen/arch/x86/include/asm/guest_pt.h:356-391`): unsigned shifts on `uint64_t` `gw->el1e` and constant shifts yielding page orders `0`, `9`, `10`, or `18`.
- Leads produced: `X44-0066-01`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all array indexing expressions defined in `xen/arch/x86/include/asm/guest_pt.h` (`guest_l{1,2,3,4}_table_offset` at lines `79-82` and `172-175`, used to index mapped guest page tables `l4p`, `l3p`, `l2p`, `l1p`, and `top_map` in `xen/arch/x86/mm/guest_walk.c:132,167,225,270,356,472-498`).
- For 2-level (`& 1023`, 4-byte entries = 4096 bytes) and 4-level (`& 511`, 8-byte entries = 4096 bytes), bitwise AND masks bound the byte offset both architecturally and speculatively to `[0, 4095]` within the mapped 4 KiB guest page, so no speculative out-of-bounds access past the mapped page is possible.
- For 3-level PAE L1 and L2 (`& 511`, 8-byte entries = 4096 bytes), the bitwise AND mask likewise bounds the offset to `[0, 4095]`. For 3-level PAE L3 (`guest_l3_table_offset` at `guest_pt.h:174`), the mask is `511` rather than `3`, which is an architectural out-of-bounds index issue rather than a speculative-only bypass.
- Checked `guest_l1e_get_pkey` (`guest_pt.h:154-155`): uses bitwise mask/division (`MASK_EXTR`) rather than array indexing.
- Leads produced: `X44-0066-01`.

## c. Guest memory read twice (double fetch) or unchecked guest handles
- Checked all 43 functions in `xen/arch/x86/include/asm/guest_pt.h`: every function operates by value on `guest_l{1,2,3,4}e_t` structs, scalar `uint32_t`/`uint64_t` values, or `const walk_t *gw` in Xen stack memory (`hap_p2m_ga_to_gfn` in `xen/arch/x86/mm/hap/guest_walk.c:44`).
- Checked how callers populate those values in `xen/arch/x86/mm/guest_walk.c:130-134,165-169,223-227,268-271,354-358`: each guest PTE is read once into the private `walk_t` struct (`gw->l4e`, `gw->l3e`, `gw->l2e`, `gw->l1e`) and optionally cached via `hvmemul_write_cache`; all subsequent `guest_l*e_get_flags`, `guest_l*e_rsvd_bits`, and `guest_l*e_get_gfn` calls read `gw->l*e`, and `set_ad_bits` (`guest_walk.c:26-44`) updates guest RAM with `cmpxchg(guest_p, old, new)`.
- No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls appear in `guest_pt.h`. (In callers, `guest_handle_okay` at `xen/arch/x86/include/asm/guest_access.h:41-43` short-circuits via `paging_mode_external(current->domain)` for HVM/PVH guests, which is part of the call path documented under `X44-0066-01`.)
- Leads produced: none (beyond the call chain of `X44-0066-01`).

## d. Locking, lock order, RCU, and teardown races
- Checked all `v->domain` and `v->arch` accesses in `guest_pt.h:187-320`:
  - `v->arch.hvm.guest_cr[0]`, `v->arch.hvm.guest_cr[4]`, and `v->arch.hvm.guest_efer` are read on `current` (during VM-exit handling, instruction emulation, or HVM hypercall copy) or on a paused target vCPU (`ASSERT(v == current || !vcpu_runnable(v))` on cross-vCPU inspection paths such as `gdbsx` or `traps.c`).
  - `v->domain->arch.cpuid` (`d->arch.cpu_policy`) is allocated during domain creation (`init_domain_cpu_policy`, `xen/arch/x86/cpu-policy.c:927-948`), updated only via `XEN_DOMCTL_set_cpu_policy` (`update_domain_cpu_policy`, `xen/arch/x86/domctl.c:44-104`, dom0/toolstack-only while domain is paused during setup), and freed only after all vCPUs cease execution during domain destruction.
- Checked `get_gfn` macro override (`guest_pt.h:24-25`): `#define get_gfn(d, g, t) get_gfn_type((d), gfn_x(g), (t), P2M_ALLOC)`. Grep across `guest_walk.c` and `hap/guest_walk.c` confirmed neither compiled user calls `get_gfn(...)` (they use `p2m_get_page_from_gfn` and `map_domain_gfn`).
- Leads produced: none.

## e. Reference counts (`get_page`/`put_page`, domain refs, grant maps)
- Checked `xen/arch/x86/include/asm/guest_pt.h:1-455`: none of the 43 functions acquire or release page, P2M, domain, or grant references.
- Checked caller interaction with `walk_t` MFNs (`gw->l4mfn`, `gw->l3mfn`, `gw->l2mfn`, `gw->l1mfn` declared at `guest_pt.h:344-350`): `hap/guest_walk.c:48-84` balances `p2m_get_page_from_gfn` + `map_domain_page` with `unmap_domain_page` + `put_page(top_page)`, and `guest_walk.c:505-523` unmaps and calls `put_page` for every non-NULL `l3p`, `l2p`, and `l1p` mapped by `map_domain_gfn` on all exit paths.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked all functions in `guest_pt.h`: all 43 functions are side-effect-free pure computations/predicates (except `print_gw`, which is unreferenced logging code). None mutate vCPU, domain, or P2M state.
- Checked `guest_walk_to_gfn` (`guest_pt.h:356-363`) and `guest_walk_to_gpa` (`guest_pt.h:367-375`): return `INVALID_GFN` / `INVALID_PADDR` when `_PAGE_PRESENT` is clear on `gw->l1e`; `guest_walk.c:110` zeroes `*gw` via `memset(gw, 0, sizeof(*gw))` on entry, so failed walks never leave `_PAGE_PRESENT` set in `gw->l1e`.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked `xen/arch/x86/include/asm/guest_pt.h:1-455`: all functions are constant-time O(1) inline helpers with no loops, recursion, or hypercall continuation handling.
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked the sole `ASSERT` in `guest_pt.h`: `ASSERT(guest_l1e_get_flags(gw->l1e) & _PAGE_PRESENT)` in `guest_walk_to_page_order` (`guest_pt.h:383`).
  - Traced its only compiled caller: `hap_p2m_ga_to_gfn` (`xen/arch/x86/mm/hap/guest_walk.c:86-110`), which calls `guest_walk_to_page_order(&gw)` only inside `if ( walk_ok )`.
  - Traced every `walk_ok = true` path in `guest_walk_tables` (`xen/arch/x86/mm/guest_walk.c:190-216, 302-337, 360-375, 456`): L3 superpage synthesis sets `gw->l1e` with `_PAGE_PRESENT`, L2 superpage synthesis sets `gw->el1e` (2-level, setting bit 0 of overlapping little-endian `gw->l1e.l1`) or `gw->l1e` (3/4-level) with `_PAGE_PRESENT`, and the L1 leaf path returns early at line 361 if `!(gflags & _PAGE_PRESENT)`. Thus `_PAGE_PRESENT` is guaranteed whenever `walk_ok` is true in both debug and release builds.
- Checked caller `ASSERT(guest_nx_enabled(v))` at `guest_walk.c:392` when `ar & _PAGE_NX_BIT`: in 2-level mode `guest_l{1,2}e_get_flags` masks with `0xfff` so `_PAGE_NX_BIT` (`1U << 23`) is unreachable; in 3/4-level mode `guest_rsvd_bits(v)` includes `put_pte_flags(_PAGE_NX_BIT)` (`1ULL << 63`) whenever `!guest_nx_enabled(v)`, rejecting any PTE with bit 63 set before reaching `leaf:`.
- No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` exists in `guest_pt.h`. (A Xen host `#PF` crash can occur in `guest_walk.c:225` if the out-of-bounds directmap read from `guest_l3_table_offset` in `X44-0066-01` crosses into an unmapped frame after `top_mfn`.)
- Leads produced: `X44-0066-01`.

## i. Uninitialized data copied to a guest
- Checked `struct guest_pagetable_walk` (`walk_t`, `guest_pt.h:328-352`) and all return values in `guest_pt.h`: `walk_t` is an internal hypervisor stack structure zero-initialized at `guest_walk.c:110` and is never copied to guest memory. Only architectural `#PF` error code bits (`gw.pfec`) and `%cr2` linear addresses are delivered to the guest on fault injection.
- Checked union `{ guest_l1e_t l1e; uint64_t el1e; }` (`guest_pt.h:339-343`) in 2-level mode: `memset(gw, 0, sizeof(*gw))` zeroes all 64 bits of `el1e`, so writing 32-bit `gw->l1e` on a 4K leaf leaves upper 32 bits of `gw->el1e` zero when `guest_walk_to_gfn` (`guest_pt.h:360-361`) shifts `gw->el1e >> PAGE_SHIFT`.
- Leads produced: none.

## j. 32-bit compat translation, PV vs HVM vs PVH differences, and cross-vCPU state
- Checked 2-level vs 3-level (PAE) vs 4-level (64-bit) conditional compilation across `guest_pt.h`:
  - `CONFIG_PV32` and `CONFIG_SHADOW_PAGING` are disabled in Qubes `xen/.config`, so PV guests (including PV64 Linux stubdomains) never execute `guest_walk_tables`; only HVM and PVH guests reach `hap/guest_walk_{2,3,4}.o` and `mm/guest_walk_{2,3,4}.o`.
  - In 32-bit PAE HVM/PVH mode (`GUEST_PAGING_LEVELS == 3`), `va` in `guest_walk_tables` (`unsigned long`, 64-bit in Xen) is not truncated to 32 bits by `hap_gva_to_gfn_3_levels` or `guest_walk_tables_3_levels`, while `guest_l3_table_offset(a)` (`guest_pt.h:174`) uses 64-bit `l3_table_offset(a)` (9-bit mask `0x1ff` on bits `38:30`) instead of a 2-bit mask (`0x3` on bits `31:30`). Whenever a 64-bit caller passes a non-32-bit `va` (via 32-bit compat hypercall linear copy advancing across `4 GiB`, emulated string/page-straddling linear accesses, or 32-bit task-switch TSS base + offset), `guest_l3_table_offset(va)` produces out-of-bounds indices `4..511` into `top_map`.
  - Checked `guest_l4e_rsvd_bits` (`guest_pt.h:313-319`): tests `v->domain->arch.cpuid->x86_vendor == X86_VENDOR_AMD` for `L4E._PAGE_GLOBAL` reserved-bit checking without `X86_VENDOR_HYGON` (unlike `cpu-policy.c:971` and `x86_emulate/private.h:523`). Under HAP on AMD/Intel Qubes hardware this does not affect host isolation (at most omitting a guest `#PF(RSVD)` during software emulation on Hygon CPUs).
  - Checked cross-vCPU callers (`hvm_copy_from_vcpu_linear` in `traps.c:635`, `gdbsx.c:37`): `guest_pt.h` predicates read `v->arch.hvm.guest_cr[*]` / `guest_efer` from the passed `v`, not `current`. (Note: outside this chunk, `guest_walk.c:407` calls `rdpkru()` / `rdpkrs()` directly on the physical CPU when `guest_pku_enabled(v)` or `guest_pks_enabled(v)` is true, which assumes `v == current`; `traps.c:635` only runs in `show_guest_stack` debug key/crash output and `gdbsx` is dom0-only.)
- Leads produced: `X44-0066-01`.

## k. XSM checks for stub domains and driver domains
- Checked `xen/arch/x86/include/asm/guest_pt.h:1-455`: contains low-level guest PTE accessors and walk helpers invoked on a domain's own vCPU and P2M (`v`, `p2m = p2m_get_hostp2m(v->domain)`). Cross-domain target authorization is enforced by XSM/caller checks before any foreign domain inspection (such as dom0 `gdbsx`), and neither PV64 stubdomains nor HVM driver domains reach another domain's `guest_walk_tables` via `guest_pt.h`.
- Leads produced: none.

## l. Chunk XSA history (`XSA-173`)
- Inspected `XSA-173` (`8b17648339ba`, *"x86: limit GFNs to 32 bits for shadowed superpages"*) from `xsa-history.tsv` and subsequent pagewalk rewrite commits (`5dbd60e16a`, `4c5d78a10d`).
- Verified that `guest_rsvd_bits` (`guest_pt.h:275-280`) and `guest_l{1,2,3,4}e_rsvd_bits` (`guest_pt.h:282-319`), together with `domain_max_paddr_bits` (`xen/arch/x86/domain.c:2674-2693`) and `recalculate_cpuid_policy` (`xen/arch/x86/cpu-policy.c:1031-1035`), consistently enforce `maxphysaddr` (and the 40-bit cap `fold_pse36(rsvd_bits | (1UL << 40))` on 2-level PSE36 superpages at `guest_pt.h:298`) across all paging levels, and `map_domain_gfn` (`guest_walk.c:538`) additionally checks `gfn_valid(p2m->domain, gfn)`. The XSA-173 class of physical-address width / reserved-bit enforcement is complete in `r44`.
- Confirmed that neither `XSA-173` nor `4c5d78a10d` modified `#define guest_l3_table_offset(a) l3_table_offset(a)` (`guest_pt.h:174`, unchanged since `c7b0916019`).
- Leads produced: none (beyond `X44-0066-01`, which was untouched by XSA-173).
