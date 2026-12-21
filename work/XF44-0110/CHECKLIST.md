# Bug-Class Checklist — X44-0110 (`xen/arch/x86/include/asm/x86_64/page.h:1-166`)

Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue; `CONFIG_HVM=y`, `CONFIG_HAS_PDX=y`, `CONFIG_PDX_OFFSET_COMPRESSION=y`, `CONFIG_PV32` off, `CONFIG_SHADOW_PAGING` off, `CONFIG_BIGMEM` off, `CONFIG_XSM` off, `CONFIG_DEBUG` off).

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `VADDR_TOP_BIT` (`1UL << (VADDR_BITS - 1)`), `CANONICAL_MASK` (`~0UL & ~VADDR_MASK`), `is_canonical_address(x)` (`(((long)(x) >> 47) == ((long)(x) >> 63))`), and `canonicalise_addr(unsigned long addr)` (`page.h:7-20`) against `VADDR_BITS = 48` (`asm/page-bits.h:24`) and `VADDR_MASK` (`xen/page-size.h:17`). All shifts and masks operate on 64-bit quantities; `canonicalise_addr` uses purely unsigned 64-bit bitwise operations total over all `unsigned long` inputs. Verified callers of `is_canonical_address` across `r44` pass 64-bit values without side effects.
- Checked `virt_to_pdx` and `pdx_to_virt` (`page.h:32-35`): unsigned subtraction/addition against `DIRECTMAP_VIRT_START` and `PAGE_SHIFT` (`12`), used only by `page_get_owner` / `page_set_owner` (`asm/mm.h:329,331`) on page-aligned xenheap `struct domain *` (`common/domain.c:330`), within 32-bit `__pdx_t` range (`FRAMETABLE_SIZE = 128 GiB` under `!CONFIG_BIGMEM`, `asm/config.h:178`).
- Checked `virt_to_maddr` (`page.h:37-50`) and `maddr_to_virt` (`page.h:52-59`): unsigned 64-bit arithmetic (`xen_phys_start + va - XEN_VIRT_START` well-defined mod 2^64; `DIRECTMAP_VIRT_START + va_offset` within `DIRECTMAP_SIZE`); PDX offset table indices masked by `PDX_TBL_MASK` (`xen/pdx.h:212,214`).
- Checked `l[1-4]_linear_offset(_a)` (`page.h:74-77`): masks `_a` with `VADDR_MASK` (48 bits) before shifting right by 12/21/30/39, bounding indices to `[0, 2^36 - 1]` for L1 (fitting the 512 GiB `LINEAR_PT_VIRT_START` slot).
- Checked `is_guest_l2_slot` and `is_guest_l4_slot` (`page.h:79-86`) and callers (`mm.c:1432,1769,1875,1971,2273,2397`): L4 slot index comes from `0..511` loop counter or `pgentry_ptr_to_slot` (`asm/page.h:204`), excluding Xen slots `256..271` (`ROOT_PAGETABLE_FIRST_XEN_SLOT..ROOT_PAGETABLE_LAST_XEN_SLOT`).
- Checked `get_pte_flags(intpte_t x)` (`page.h:104-107`) and `put_pte_flags(unsigned int x)` (`page.h:109-112`): `intpte_t` is unsigned `u64` (`page.h:62`); shift amount 40 is strictly below 64; `~0xfff` promotes from `int` (`-4096`) to `0xfffffffffffff000ULL`. `get_pte_flags` returns strictly bits `[23:0]` (mapping `x[63:52]` to `[23:12]` and `x[11:0]` to `[11:0]`, zeroing `[31:24]` and excluding PFN bits `[51:12]`). `put_pte_flags` places `x[23:12]` into PTE `[63:52]` and `x[11:0]` into `[11:0]`, safely discarding `x[31:24]` (relied on for inverted masks such as `~FASTPATH_PDE_FLAG_WHITELIST` in `l*e_has_changed`) and leaving PTE PFN bits `[51:12]` zero.
- Checked `_PAGE_PKEY_BITS` (`0x780000`, bits 22:19 -> PTE 62:59), `get_pte_pkey` (`page.h:125`), `_PAGE_NX_BIT` (`1U<<23` -> bit 63), `_PAGE_GNTTAB` (`1U<<22` -> bit 62), `_PAGE_GUEST_KERNEL` (`1U<<12` -> bit 52), and verified `_PAGE_PSE_PAT` (`0x1000` in `asm/page.h:313`) is always shifted by `PAGE_SHIFT` into PFN bit 0 and never passed to `put_pte_flags`.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all 5 inline functions and all macros in `page.h:1-166`. None index an array directly.
- Checked indirect table lookups in `directmapoff_to_maddr` / `maddr_to_directmapoff` (`asm/pdx.h:40-58`, `xen/pdx.h:234-243`) called from `virt_to_maddr` (`page.h:41`) and `maddr_to_virt` (`page.h:55`): inputs are Xen-internal directmap addresses or validated RAM MFNs, and indices are masked with `PDX_TBL_MASK`.
- Checked `l1_linear_offset` / `l2_linear_offset` (`page.h:74-75`) used in `pv/mm.c:34` and `pv/mm.h:27` to address `__linear_l2_table` / `__linear_l1_table`: `VADDR_MASK` constrains the offset within PML4 slot 258 and callers guard with `__addr_ok(linear)` and `get_unsafe()`.
- Leads: none.

## c. Guest memory double fetch / `copy_from_guest` / `copy_to_guest` / unchecked handles
- Checked `page.h:1-166`: no guest-memory reads/writes, no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls, and no pointer dereferences in any function or macro.
- Checked multi-evaluation macros `is_canonical_address(x)` (`page.h:10`, evaluates `x` twice) and `is_guest_l4_slot(_d, _s)` (`page.h:82-86`, evaluates `_s` twice): inspected every call site across `r44` and confirmed all arguments are local variables or pure expressions, never guest-memory dereferences.
- Leads: none.

## d. Locking, RCU, teardown races, use after free
- Checked `page.h:1-166`: all 5 functions and all macros are stateless pure arithmetic/bitwise helpers reading only compile-time constants or boot-initialized read-mostly globals (`xen_phys_start`, PDX offset tables). No locks, RCU pointers, or dynamically freed objects are touched.
- Leads: none.

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grant counts)
- Checked `page.h:1-166`: no page, domain, or grant reference-count operations exist in this header.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked `page.h:1-166`: none of the 5 functions modify memory/state or have error return paths.
- Leads: none.

## g. Hypercall continuations and preemption (guest-controlled counters, unbounded work)
- Checked `page.h:1-166`: no loops, recursion, or continuation handling; all functions run in O(1) constant time.
- Leads: none.

## h. Debug-only `ASSERT()` checks and guest-reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- Checked all assertions in `page.h:1-166`:
  - `virt_to_maddr`: `ASSERT(va < DIRECTMAP_VIRT_END)` (`page.h:39`), `BUILD_BUG_ON(XEN_VIRT_END - XEN_VIRT_START != GB(1))` (`page.h:43`), and `ASSERT(((long)va >> (PAGE_ORDER_1G + PAGE_SHIFT)) == ((long)XEN_VIRT_START >> (PAGE_ORDER_1G + PAGE_SHIFT)))` (`page.h:45-46`).
  - `maddr_to_virt`: `ASSERT(va_offset < DIRECTMAP_SIZE)` (`page.h:57`).
- Confirmed `# CONFIG_DEBUG is not set` in `xen/.config`, so the three `ASSERT()`s compile out in Qubes release builds. Checked all 29 CUs calling `virt_to_maddr` (directly and via `__pa`, `__virt_to_mfn`, `virt_to_mfn`, `is_xen_fixed_mfn`) and all 24 CUs calling `maddr_to_virt` (directly and via `__va`, `__mfn_to_virt`, `mfn_to_virt`, `bootsym`, `map_domain_page`): callers pass Xen directmap/image pointers or validated MFNs (e.g. `domain_page.c:329` checks `va >= DIRECTMAP_VIRT_START`; `grant_table.c:4196,4227` bounds-check indices with `array_index_nospec`; `domain_page.c:72,305` bounds-check the fast path). No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` exists in `page.h`.
- Leads: none.

## i. Uninitialised data copied to a guest (padding, partial structures)
- Checked `page.h:1-166`: no structs are populated and copied to guest memory. Single-field structs `l{1,2,3,4}_pgentry_t` (`page.h:65-69`) contain one `u64` member with no padding.
- Leads: none.

## j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs' state
- Checked `is_guest_l2_slot` (`page.h:79-81`) and `is_guest_l4_slot` (`page.h:82-86`): PV32 compat branches (`PGT_pae_xen_l2`, `is_pv_32bit_domain(_d)`) are inactive under Qubes (`# CONFIG_PV32 is not set`).
- Checked PV vs HVM/PVH flag bit overlap: `_PAGE_PKEY_BITS` (`0x780000`, PTE bits 62:59) overlaps `_PAGE_GNTTAB` (`1U<<22`, PTE bit 62). Checked `cpufeatureset.h:224,244` (`PKU`/`PKS` HVM-only), `pv/domain.c:189` (`CR4.PKE` cleared for PV), and `asm/page.h:336-341` (`_PAGE_GNTTAB` redefined to `0` under `NDEBUG`).
- Checked 48-bit canonicality (`is_canonical_address`, `canonicalise_addr`, `page.h:7-20`): LA57 is unsupported and not exposed to guests (`cpufeatureset.h:236`), so 48-bit canonicality applies uniformly to PV64, HVM, and PVH.
- Checked `PAGE_HYPERVISOR_*` flags (`page.h:140-154`): UC/UCMINUS/WC/WT explicitly include `_PAGE_GLOBAL | _PAGE_NX`, and `PAGE_HYPERVISOR_SHSTK` preserves RO+Dirty+NX+Global.
- Checked `maddr_to_virt` via `map_domain_page` (`domain_page.c:71-84`): HVM/PVH vCPUs take the directmap path; PV64 stub domains use the directmap fast path below `HYPERVISOR_VIRT_END` and mapcache above.
- Leads: none.

## k. XSM checks (privileged operations reachable by stub or driver domain)
- Checked `page.h:1-166`: low-level address and PTE helper header; defines no hypercalls or privileged operations.
- Leads: none.

## l. Chunk's own XSA history (`xsa-history.tsv`)
- Checked `xsa-history.tsv`: `xen/arch/x86/include/asm/x86_64/page.h` was touched once, by **XSA-173** (`8b17648339ba`, "x86: limit GFNs to 32 bits for shadowed superpages").
- Inspected commit `8b17648339ba` in `/srv/qubes-lab/repos/xen`: it added `#define _PAGE_INVALID_BIT (1U<<24)` to `x86_64/page.h` to signal invalid superpage GFNs whose 40-bit width could truncate in 32-bit shadow backpointers (`__pdx_t back`) under `!CONFIG_BIGMEM`.
- Checked r44 `x86_64/page.h` for recurrence of 32-bit/24-bit width truncation: `_PAGE_INVALID_BIT` is no longer in this header (and `CONFIG_SHADOW_PAGING` is disabled in Qubes); `virt_to_pdx` / `pdx_to_virt` (`page.h:32-35`) apply only to xenheap `struct domain *` within `FRAMETABLE_SIZE = 128 GiB` (`max_pdx < 2^31`); `get_pte_flags` / `put_pte_flags` (`page.h:104-112`) accurately preserve all 24 flag bits without truncating or corrupting the 40-bit PFN field `[51:12]`.
- Leads: none.

## Reachability note check (`scope.tsv`)
- `scope.tsv` assigns class `G` with note: "memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured".
- Checked against callers in `r44`: class `G` is accurate, as PV64 stub domains, HVM/PVH qubes, and driver domains all reach inline functions and macros in this header. However, the reachability note is narrower than actual usage: beyond memory/MMU/p2m ops (`get_pte_flags`, `put_pte_flags`, `virt_to_maddr` in `grant_table.c`/`p2m.c`/`mm.c`, `maddr_to_virt` via `map_domain_page`), `canonicalise_addr` is reached on HVM/PVH VM entry via `MSR_IA32_DEBUGCTL` LBR fixup (`vmx.c:4909`) and hypervisor crash dumps (`traps.c:268,270`), `virt_to_maddr` is also called from VMX/SVM/IOMMU/driver CUs, and `is_canonical_address` is used across MSR/emulation/trap handlers.
