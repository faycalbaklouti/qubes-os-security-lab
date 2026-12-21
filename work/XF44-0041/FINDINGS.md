# Findings — X44-0041

Chunk: `X44-0041` (`r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue)
Files: `xen/arch/x86/hvm/mtrr.c:1-820`, `xen/arch/x86/hvm/nestedhvm.c:1-187`, `xen/arch/x86/hvm/pmtimer.c:1-390`

---

## LEAD X44-0041-01 | xen/arch/x86/hvm/mtrr.c:233 | `mtrr_get_type()` drops sub-superpage variable-MTRR mask bits when `order > 0`, failing to split partially covered superpages

### Attacker-to-line path
1. An HVM or PVH guest with `is_iommu_enabled(d)` or `cache_flush_permitted(d)` (e.g., driver domains `sys-net` / `sys-usb` on Intel EPT) programs its virtual MTRRs via `WRMSR` to `MSR_MTRRdefType` (`xen/arch/x86/hvm/hvm.c:3710-3715` -> `mtrr_def_type_msr_set` at `xen/arch/x86/hvm/mtrr.c:380`) and `MSR_IA32_MTRR_PHYSBASE(i)`/`PHYSMASK(i)` (`hvm.c:3741-3749` -> `mtrr_var_range_msr_set` at `mtrr.c:435`), triggering `memory_type_changed(d)` (`mtrr.c:789`) -> `p2m_memory_type_changed(d)` (`p2m.c:135`) -> `ept_memory_type_changed` (`p2m-ept.c:1228`), which marks EPT entries for EMT recalculation.
2. When the guest subsequently faults on a 2 MB (`order = 9`) or 1 GB (`order = 18`) EPT superpage (or during EPT superpage installation), `resolve_misconfig()` / `ept_set_entry()` invokes `epte_get_entry_emt(d, gfn, mfn, order, &ipat, type)` (`xen/arch/x86/mm/p2m-ept.c:482`).
3. Because `is_iommu_enabled(d)` or `cache_flush_permitted(d)` is true, `p2m-ept.c:512` does not short-circuit to `WB`; execution reaches:
   - `p2m-ept.c:572`: `gmtrr_mtype = v ? mtrr_get_type(&v->arch.hvm.mtrr, gfn_to_gaddr(gfn), order) : X86_MT_WB;`
   - `p2m-ept.c:575`: `hmtrr_mtype = mtrr_get_type(&mtrr_state, mfn_to_maddr(mfn), order);`
4. Inside `mtrr_get_type()` (`xen/arch/x86/hvm/mtrr.c:179-272`), lines 226-259 evaluate variable MTRRs against the superpage.

### What the attacker controls and what goes wrong
```c
// xen/arch/x86/hvm/mtrr.c:183-184, 225-259
   uint64_t    mask = -(uint64_t)PAGE_SIZE << order;
   unsigned int seg, num_var_ranges = MASK_EXTR(m->mtrr_cap, MTRRcap_VCNT);
...
   /* Match with variable MTRRs. */
   for ( seg = 0; seg < num_var_ranges; seg++ )
   {
       uint64_t phys_base = m->var_ranges[seg].base;
       uint64_t phys_mask = m->var_ranges[seg].mask;

       if ( phys_mask & MTRR_PHYSMASK_VALID )
       {
           phys_mask &= mask;
           if ( (pa & phys_mask) == (phys_base & phys_mask) )
           {
               if ( unlikely(m->overlapped) || order )
               {
                    overlap_mtrr |= 1 << (phys_base & MTRR_PHYSBASE_TYPE_MASK);
                    overlap_mtrr_pos = phys_base & MTRR_PHYSBASE_TYPE_MASK;
               }
               else
               {
                   /* If no overlap, return the found one */
                   return (phys_base & MTRR_PHYSBASE_TYPE_MASK);
               }
           }
       }
   }

   /* Not found? */
   if ( unlikely(overlap_mtrr == 0) )
       return m->def_type;

   /* One match, or multiple identical ones? */
   if ( likely(overlap_mtrr == (1 << overlap_mtrr_pos)) )
       return overlap_mtrr_pos;

   if ( order )
       return -1;
```
The guest controls `m->def_type`, `m->var_ranges[seg].base`, and `m->var_ranges[seg].mask` (with `MTRR_PHYSMASK_VALID` set and arbitrary mask bits in `[12, maxphysaddr)`), as well as the faulted GFN (`pa`). When `order > 0` (e.g., `order = 9`, `mask = 0xffffffffffe00000` for a 2 MB superpage), line 233 clears all bits of `phys_mask` below bit `PAGE_SHIFT + order` (`phys_mask &= mask`). If the original `m->var_ranges[seg].mask` had any bit set in `[PAGE_SHIFT, PAGE_SHIFT + order)` (meaning the variable MTRR is narrower than the superpage, e.g., 4 KB or 1 MB inside a 2 MB superpage, or non-contiguous within the superpage), `(pa & phys_mask) == (phys_base & phys_mask)` tests only whether *some* 4 KB sub-page matches, not whether the *entire* superpage is covered. The code never checks `(orig_mask & ~mask & ~(uint64_t)(PAGE_SIZE - 1)) != 0` and never incorporates `1 << m->def_type` for the uncovered sub-pages. When no other variable MTRR of a distinct type overlaps the superpage, line 255 (`overlap_mtrr == (1 << overlap_mtrr_pos)`) evaluates true and line 256 returns `overlap_mtrr_pos` instead of `-1`.

Consequences:
- **Wrong EPT memory type applied to an entire 2 MB or 1 GB superpage without splitting (`shown`):** For example, with `def_type = X86_MT_UC` and a single 4 KB `X86_MT_WB` variable MTRR inside a 2 MB superpage `[0x200000, 0x400000)`, `mtrr_get_type(m, 0x200000, 9)` returns `X86_MT_WB` instead of `-1`, leaving the remaining 2044 KB mapped `WB` instead of splitting and mapping them `UC`. Conversely, a single 4 KB `UC` variable MTRR with `def_type = WB` causes the whole 2 MB superpage to be mapped `UC`.
- **Host MTRR evaluation (`mtrr_state`, `p2m-ept.c:575`) has the identical defect (`shown`):** If host firmware uses `def_type = UC` with a variable `WB` MTRR narrower than a 2 MB or 1 GB superpage queried at `p2m-ept.c:575`, `mtrr_get_type(&mtrr_state, mfn_to_maddr(mfn), order)` returns `X86_MT_WB` instead of `-1`.
- **No direct cross-domain MMIO cacheability break from `p2m_mmio_direct` or `mmio_ro_ranges` (`inferred`):** `epte_get_entry_emt` returns `X86_MT_UC` for `mmio_ro_ranges` (`p2m-ept.c:495-506`) and `p2m_mmio_direct` (`p2m-ept.c:538-539`) before calling `mtrr_get_type()`, so only RAM pages (`p2m_ram_*`) reach lines 572-575; a host-side cache-alias issue would require host firmware to leave part of a RAM superpage uncovered by a `WB` variable MTRR under `def_type = UC`.

### Preconditions under Qubes defaults
- Intel VT-x with EPT (`p2m-ept.c` is Intel-only; AMD NPT does not call `epte_get_entry_emt`).
- A domain with `is_iommu_enabled(d)` or `cache_flush_permitted(d)`, which holds by default for driver domains (`sys-net`, `sys-usb`) that have PCI devices assigned (`qubes-core-admin/qubes/vm/qubesvm.py:261-263`). Standard PVH AppVMs without PCI passthrough short-circuit at `p2m-ept.c:512-516` and do not call `mtrr_get_type()`.
- EPT superpages active (`order = 9` or `18`), which is enabled by default in Qubes (`qubes-vmm-xen/config:105`: `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`).
- Could not establish whether any real Qubes-supported BIOS leaves a RAM superpage partially covered by a narrower host variable MTRR under `def_type = UC`.

### Decisive observation for a lab test
On an Intel Qubes host running an HVM driver domain (`is_iommu_enabled(d) == true`) with a 2 MB EPT superpage mapped at a 2 MB-aligned GPA `G`, have the guest enable MTRRs with `def_type = UC` and a single 4 KB `WB` variable MTRR at `G` (and then access `G + 0x1000`). Inspect the resulting EPT entry (via `xen-hvmctx`/hypervisor debug dump or memory-access timing/EPT entry trace): observe whether the 2 MB EPT leaf remains unsplit with `EMT = WB` across the whole 2 MB range (bug present) instead of splitting into 4 KB entries with `EMT = WB` at `G` and `EMT = UC` at `G + 0x1000`.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`, 4.23-unstable): `git log -L 225,260:xen/arch/x86/hvm/mtrr.c` shows the last commit touching lines 225-260 was `3d90d6e69f` ("x86/EPT: split super pages upon mismatching memory types"), which introduced the `phys_mask &= mask` logic; the bug is still present at `HEAD`.
- `xsa-history.tsv`: `mtrr.c` lists XSA-60, XSA-154, XSA-428; none covers this `mtrr_get_type()` superpage mask truncation bug.
- `/srv/qubes-lab/tracker`: grep for `mtrr_get_type` returned only coverage notes (`ENTRY-XEN-20261217/reviews.md:48`, `EXP-U56`/`EXP-U68` diff logs); no prior finding or advisory exists.

### Comparison with r43
`diff -u trees/r43/xen/arch/x86/hvm/mtrr.c trees/r44/xen/arch/x86/hvm/mtrr.c` shows `mtrr_get_type()` is byte-for-byte identical in `r43` (Xen 4.19.6-9) and `r44` (Xen 4.22.0-1).

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/mtrr.c:mtrr_get_type` top hits checked:
  - `xen/arch/x86/cpu/mtrr/generic.c:mtrr_get` (312-336): reads raw host MSRs to compute power-of-two `base`/`size`; no superpage `order` parameter.
  - `xen/arch/x86/cpu/mtrr/generic.c:is_var_mtrr_overlapped` (55-85): checks `(base1 & mask1 & mask2) == (base2 & mask2 & mask1)` across full PFN masks; algebraically exact.
  - `xen/arch/x86/hvm/mtrr.c:hvm_get_mem_pinned_cacheattr` (543-573): checked as direct peer in `epte_get_entry_emt`; properly distinguishes full containment (`(gfn & mask) >= start && (gfn | ~mask) <= end`) from partial overlap (`-EADDRNOTAVAIL`).
- `xenidx.py query --tree r44 "memory type range check superpage order mask partial overlap split"` top hits checked:
  - `xen/arch/x86/mm/p2m-ept.c:ept_split_super_page` (247-297) and `xen/arch/x86/mm/p2m.c:mmio_order` (1683-1709): check alignment and range size explicitly (`start_fn & ((1UL << order) - 1)` and `nr >> order`); no analogous mask-truncation bug found.

### Optional features / modes / parameters
| Feature / parameter | Qubes default | Source | Guest-changeable? |
|---|---|---|---|
| Intel EPT (`hap=1` on Intel VMX) | On (Intel hosts) | Xen default + `qubes-vmm-xen/config` (`CONFIG_SHADOW_PAGING` unset) | No |
| EPT superpages (`ept=exec-sp`) | On | `qubes-vmm-xen/config:105` (`CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`) | No |
| `is_iommu_enabled(d)` / PCI passthrough | On for `sys-net`, `sys-usb`; off for standard AppVMs | `qubes-core-admin/qubes/vm/qubesvm.py:261-263` | No |
| CPUID `basic.mtrr` | On for all HVM/PVH qubes | `xen/include/public/arch-x86/cpufeatureset.h:95` (`/*S`) | No (guest controls MTRR MSR contents) |

### Ratings
- `defect: high` — `mtrr_get_type()` clearly violates its own superpage-split contract by masking out sub-superpage bits of `phys_mask` without testing whether the range actually spans the entire superpage.
- `trigger under Qubes defaults: high` (for guest MTRR misbehavior in Intel driver domains `sys-net`/`sys-usb`; `low` for cross-domain/host cacheability impact since `p2m_mmio_direct` and `mmio_ro_ranges` bypass `mtrr_get_type()`).

---

## LEAD X44-0041-02 | xen/arch/x86/hvm/mtrr.c:449 | Missing `array_index_nospec()` on guest-controlled MTRR MSR indices in `mtrr_var_range_msr_set()` and `mtrr_fix_range_msr_set()`

### Attacker-to-line path
1. Any HVM or PVH qube (CPUID `basic.mtrr` is enabled by default) executes `WRMSR` to a variable-range MTRR MSR (`0x200..0x24f`, `MSR_IA32_MTRR_PHYSBASE(0)..MSR_IA32_MTRR_PHYSMASK(39)`) or fixed-range MTRR MSR (`0x258..0x259`, `0x268..0x26f`).
2. `hvm_msr_write_intercept()` (`xen/arch/x86/hvm/hvm.c:3642`) dispatches:
   - `hvm.c:3724-3739` -> `mtrr_fix_range_msr_set(v->domain, &v->arch.hvm.mtrr, index, msr_content)` (`xen/arch/x86/hvm/mtrr.c:412`), with `index = msr - MSR_MTRRfix16K_80000 + 1` (`1..2`) or `msr - MSR_MTRRfix4K_C0000 + 3` (`3..10`).
   - `hvm.c:3741-3750` -> checks `(index / 2) >= MASK_EXTR(v->arch.hvm.mtrr.mtrr_cap, MTRRcap_VCNT)` (where `VCNT = 8`, `index` in `0..79`), then calls `mtrr_var_range_msr_set(v->domain, &v->arch.hvm.mtrr, msr, msr_content)` (`xen/arch/x86/hvm/mtrr.c:435`).
3. Inside `mtrr_var_range_msr_set()` (`mtrr.c:442-468`) and `mtrr_fix_range_msr_set()` (`mtrr.c:415-426`), the arrays `var_range_base[index]` and `fixed_range_base[row]` are indexed without `array_index_nospec()`.

### What the attacker controls and what goes wrong
```c
// xen/arch/x86/hvm/mtrr.c:412-426
bool mtrr_fix_range_msr_set(struct domain *d, struct mtrr_state *m,
                            uint32_t row, uint64_t msr_content)
{
    uint64_t *fixed_range_base = (uint64_t *)m->fixed_ranges;

    if ( fixed_range_base[row] != msr_content )
    { ...
        fixed_range_base[row] = msr_content;

// xen/arch/x86/hvm/mtrr.c:435-451
bool mtrr_var_range_msr_set(
    struct domain *d, struct mtrr_state *m, uint32_t msr, uint64_t msr_content)
{
    uint32_t index, phys_addr;
    uint64_t msr_mask;
    uint64_t *var_range_base = (uint64_t*)m->var_ranges;

    index = msr - MSR_IA32_MTRR_PHYSBASE(0);
    if ( (index / 2) >= MASK_EXTR(m->mtrr_cap, MTRRcap_VCNT) )
    {
        ASSERT_UNREACHABLE();
        return 0;
    }

    if ( var_range_base[index] == msr_content )
        return 1;
```
Commit `f178a00c30` ("x86/hvm: block speculative out-of-bound accesses") explicitly applied `array_index_nospec()` to the exact same `var_range_base[index]` and `fixed_range_base[...]` arrays on the `RDMSR` path in `hvm_msr_read_intercept()` (`xen/arch/x86/hvm/hvm.c:3595, 3602, 3612`), but omitted the `WRMSR` path in `mtrr.c`.
- In `mtrr_var_range_msr_set()`, a guest supplies `msr` in `0x200..0x24f` (`index` in `0..79`) and arbitrary 64-bit `msr_content`. For non-hardware domains, `m->var_ranges` is a 128-byte xenheap allocation (`8 * sizeof(struct mtrr_var_range) = 16` `uint64_t` entries, `mtrr.c:123`). Both `hvm.c:3745` and `mtrr.c:443` guard `(index / 2) >= 8` with plain conditional branches and no speculation barrier or `array_index_nospec()`.
- **Speculative out-of-bounds read past `m->var_ranges` (`shown`):** If the `(index / 2) >= VCNT` branches mispredict not-taken for `index` in `16..79`, line 449 speculatively reads `var_range_base[index]` at offsets `128..639` bytes past the start of the 128-byte heap object `m->var_ranges` (up to 512 bytes out of bounds into adjacent Xen heap memory) and compares it against guest-controlled `msr_content` (`if ( var_range_base[index] == msr_content ) return 1;`).
- **Missing Spectre v1 mitigation on `fixed_range_base[row]` (`shown`):** `mtrr_fix_range_msr_set()` indexes `fixed_range_base[row]` at lines 417 and 426 without `array_index_nospec(row, NUM_FIXED_MSR)`, whereas `hvm_msr_read_intercept()` (`hvm.c:3595,3602`) applies `array_index_nospec` after the same switch-range dispatch on `msr`.
- **Practical exploitability of the speculative side channel (`inferred`):** Whether adjacent xenheap data in the 128-byte slab can be leaked via the line 449 comparison (`== msr_content`) or downstream speculative execution depends on CPU microarchitecture, branch predictor training across VM exits, and slab co-location.

### Preconditions under Qubes defaults
- Any HVM or PVH qube (standard AppVMs, `sys-net`, `sys-usb`). No PCI passthrough, no IOMMU, and no special config required.
- CPUID `basic.mtrr` is enabled by default for all HVM/PVH domains (`cpufeatureset.h:95`).
- Could not establish whether the compiled GCC 14 assembly for `hvm.c:3745` + `mtrr.c:443` inlines `mtrr_var_range_msr_set` or merges the two `(index / 2) >= VCNT` branches, nor whether a practical speculative transmission gadget exists past line 449 on current Intel/AMD Qubes CPUs.

### Decisive observation for a lab test
Disassemble `hvm_msr_write_intercept` and `mtrr_var_range_msr_set` in the built Qubes `xen-syms` (`r44`/`r43`) and confirm that the load `var_range_base[index]` at `mtrr.c:449` and `fixed_range_base[row]` at `mtrr.c:417` lack any `cmov`/`sbb` masking (`array_index_nospec`) or `lfence` after the `(index / 2) >= VCNT` / `switch` range checks, in direct contrast to `hvm_msr_read_intercept` (`hvm.c:3595-3614`).

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`, 4.23-unstable): `git log -L 435,475:xen/arch/x86/hvm/mtrr.c` confirms no `array_index_nospec` has been added to `mtrr_var_range_msr_set` or `mtrr_fix_range_msr_set`.
- `xsa-history.tsv`: no XSA covers this missing `array_index_nospec` in `mtrr.c`.
- `/srv/qubes-lab/tracker`: grep for `mtrr_var_range_msr_set` and `mtrr_fix_range_msr_set` found no prior findings about missing `array_index_nospec`.

### Comparison with r43
`diff -u` confirms `mtrr_fix_range_msr_set` and `mtrr_var_range_msr_set` are identical in `r43` and `r44`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/mtrr.c:mtrr_var_range_msr_set` & `xenidx.py query --tree r44 "HVM MSR write intercept guest controlled register index array access"` top hits checked:
  - **Variant found outside chunk (`xen/arch/x86/hvm/hvm.c:3595-3603`, `hvm_msr_read_intercept`):** `fixed_range_base` is a `uint64_t *` pointing to `mtrr_type fixed_ranges[88]` (`11` `uint64_t` elements = `NUM_FIXED_MSR`), yet lines 3596 and 3603 pass `ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges)` (`88`) as the `array_index_nospec` bound instead of `NUM_FIXED_MSR` (`11`), allowing speculative indexing up to `87 * 8 = 696` bytes (`608` bytes past `fixed_ranges` inside `struct vcpu`).
  - `xen/arch/x86/hvm/hvm.c:3612`: properly uses `array_index_nospec(index, 2 * MASK_EXTR(v->arch.hvm.mtrr.mtrr_cap, MTRRcap_VCNT))`.
  - `xen/arch/x86/cpu/mtrr/generic.c:set_mtrr_var_ranges` (358-396) and `set_fixed_range` (276-287): host MTRR init/sync only, not guest-indexed.
  - `xen/arch/x86/hvm/mtrr.c:mtrr_get_type` (190-222): separate guest-GPA `fixed_ranges[]` speculative indexing defect documented as **LEAD X44-0041-03**.

### Optional features / modes / parameters
| Feature / parameter | Qubes default | Source | Guest-changeable? |
|---|---|---|---|
| CPUID `basic.mtrr` | On for all HVM and PVH qubes | `xen/include/public/arch-x86/cpufeatureset.h:95` (`/*S`) | No |
| Speculative execution hardening (`CONFIG_SPECULATIVE_HARDEN_ARRAY`) | On (`y`, default in Xen x86) | `xen/include/xen/nospec.h` / `r44/xen/.config` | No |

### Ratings
- `defect: medium` — Directly misses `array_index_nospec()` on the exact MTRR array pattern that commit `f178a00c30` hardened on the RDMSR side; `mtrr_var_range_msr_set` performs a speculative OOB heap read up to 512 bytes past `m->var_ranges`.
- `trigger under Qubes defaults: high` (code path reachable by every HVM and PVH qube; practical speculative disclosure feasibility `inferred`/microarchitecture-dependent).

---

## LEAD X44-0041-03 | xen/arch/x86/hvm/mtrr.c:221 | Missing `array_index_nospec()` on guest-controlled GPA indexing `m->fixed_ranges[]` in `mtrr_get_type()`

### Attacker-to-line path
1. An HVM or PVH guest with `is_iommu_enabled(d)` or `cache_flush_permitted(d)` (e.g., driver domains `sys-net` / `sys-usb` on Intel EPT) enables MTRRs and fixed MTRRs via `WRMSR MSR_MTRRdefType` (`MTRRdefType_E | MTRRdefType_FE`).
2. The guest triggers EPT misconfigurations/faults at controlled GPAs (`pa`), entering `epte_get_entry_emt(d, gfn, mfn, order, &ipat, type)` (`xen/arch/x86/mm/p2m-ept.c:482`).
3. `p2m-ept.c:572` calls `mtrr_get_type(&v->arch.hvm.mtrr, gfn_to_gaddr(gfn), order)` (`xen/arch/x86/hvm/mtrr.c:179`).
4. `mtrr.c:190-222` checks `(pa < 0x100000) && m->fixed_enabled` and indexes `m->fixed_ranges[index*8 + seg]` with no `array_index_nospec()` or `evaluate_nospec()`.

### What the attacker controls and what goes wrong
```c
// xen/arch/x86/hvm/mtrr.c:189-223
   pa &= mask;
   if ( (pa < 0x100000) && m->fixed_enabled )
   {
       /* Fixed range MTRR takes effect. */
       uint32_t addr = (uint32_t)pa, index;

       if ( addr < 0x80000 )
       {
           /* 0x00000 ... 0x7FFFF in 64k steps */
           if ( order > 4 )
               return -1;
           seg = (addr >> 16);
           return m->fixed_ranges[seg];
       }
       else if ( addr < 0xc0000 )
       {
           /* 0x80000 ... 0xBFFFF in 16k steps */
           if ( order > 2 )
               return -1;
           seg = (addr - 0x80000) >> 14;
           index = (seg >> 3) + 1;
           seg &= 7;            /* select 0-7 segments */
           return m->fixed_ranges[index*8 + seg];
       }
       else
       {
           /* 0xC0000 ... 0xFFFFF in 4k steps */
           if ( order )
               return -1;
           seg = (addr - 0xc0000) >> 12;
           index = (seg >> 3) + 3;
           seg &= 7;            /* select 0-7 segments */
           return m->fixed_ranges[index*8 + seg];
       }
   }
```
The guest controls `pa = gfn_to_gaddr(gfn)` (up to `maxphysaddr`), `m->enabled`, and `m->fixed_enabled`. The array `m->fixed_ranges` is 88 bytes (`NUM_FIXED_RANGES`) embedded inside `struct vcpu`.
- **Unbounded speculative indexing up to ~1 MB past `m->fixed_ranges` (`shown`):** If a guest trains the branch at line 190 (`pa < 0x100000`) with GPAs in `0xc0000..0xfffff` (`order == 0`) and then faults on a guest-chosen GPA `pa >= 0x100000` (with `(uint32_t)pa >= 0xc0000`), misprediction of line 190 skips lines 195 and 203 and executes lines 218-221: `index * 8 + seg == ((addr - 0xc0000) >> 12) + 24`, ranging from `24` up to `0x100017` (~1,048,600 bytes) with no `array_index_nospec(..., NUM_FIXED_RANGES)`.
- **Downstream speculative use of the OOB byte (`shown`):** The speculatively read byte is returned as `gmtrr_mtype` to `epte_get_entry_emt()` (`p2m-ept.c:572-608`), which immediately executes value-dependent branches (`gmtrr_mtype == hmtrr_mtype`, `gmtrr_mtype == X86_MT_UC`, `gmtrr_mtype == X86_MT_WB`, `gmtrr_mtype == X86_MT_WT`, etc.).
- **Practical leakage feasibility (`inferred`):** Whether a guest can reliably observe speculative branches or cache state after EPT misconfiguration handling depends on CPU microarchitecture and transient window length.

### Preconditions under Qubes defaults
- Intel VT-x with EPT (`p2m-ept.c:572`; AMD NPT does not invoke `mtrr_get_type()`).
- Domain with `is_iommu_enabled(d)` or `cache_flush_permitted(d)` (driver domains `sys-net`, `sys-usb` by default in Qubes; standard PVH AppVMs return early at `p2m-ept.c:512-516`).
- Guest enables `m->enabled` and `m->fixed_enabled` via `WRMSR MSR_MTRRdefType` (always allowed because `basic.mtrr` is on by default).
- Could not establish whether the transient execution window across `mtrr_get_type()` -> `epte_get_entry_emt()` is sufficient for secret extraction on Qubes Intel hardware.

### Decisive observation for a lab test
Disassemble `mtrr_get_type` in the Qubes `xen-syms` build and confirm that the indexed load `m->fixed_ranges[index*8 + seg]` at `mtrr.c:221` (and lines 201, 211) has no `array_index_nospec` mask or `lfence` guarding against misprediction of `pa < 0x100000`.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`, 4.23-unstable): lines 190-222 are unchanged and lack `array_index_nospec`.
- `xsa-history.tsv`: no XSA covers speculative indexing in `mtrr_get_type`.
- `/srv/qubes-lab/tracker`: grep for `mtrr_get_type` found only `ENTRY-XEN-20261217/reviews.md:48` noting architectural bounds (`<= 88`), nothing on speculative OOB indexing.

### Comparison with r43
`mtrr_get_type()` lines 190-222 are identical in `r43` and `r44`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/mtrr.c:mtrr_get_type` & `xenidx.py query --tree r44 "guest physical address bounds check fixed range array lookup memory type"` top hits checked:
  - `xen/drivers/vpci/header.c:guest_mem_bar_read` (656-675): uses `data` pointer directly (`bar--` only if `VPCI_BAR_MEM64_HI`), no guest-controlled array index.
  - `xen/arch/x86/cpu/mtrr/generic.c:mtrr_get` (312-336): dom0/host only (`platform_hypercall.c:321`).
  - `xen/arch/x86/hvm/mtrr.c:mtrr_var_range_msr_set` and `mtrr_fix_range_msr_set`: covered in **LEAD X44-0041-02**.

### Optional features / modes / parameters
| Feature / parameter | Qubes default | Source | Guest-changeable? |
|---|---|---|---|
| Intel EPT | On (Intel hosts) | Xen default + `CONFIG_SHADOW_PAGING` unset | No |
| `is_iommu_enabled(d)` / PCI passthrough | On for `sys-net`, `sys-usb`; off for standard AppVMs | `qubes-core-admin/qubes/vm/qubesvm.py:261-263` | No |
| CPUID `basic.mtrr` | On for all HVM/PVH qubes | `xen/include/public/arch-x86/cpufeatureset.h:95` (`/*S`) | No (guest sets `fixed_enabled` via WRMSR) |

### Ratings
- `defect: medium` — Missing `array_index_nospec()` on a guest-controlled GPA index reaching ~1 MB past `m->fixed_ranges[88]` under branch misprediction of `pa < 0x100000`.
- `trigger under Qubes defaults: medium` (reachable by Intel driver domains `sys-net`/`sys-usb` under default config, not standard PVH AppVMs; practical speculative disclosure `inferred`).

---

## LEAD X44-0041-04 | xen/arch/x86/hvm/mtrr.c:791 | `memory_type_changed()` gates `p2m_memory_type_changed(d)` on `cache_flush_permitted(d)`, skipping EPT EMT invalidation when `is_iommu_enabled(d) && !cache_flush_permitted(d)` and breaking `iomem`/`ioports_deny_access()`

### Attacker-to-line path
1. **Path A (guest MTRR write or stubdom pinned cacheattr on an IOMMU-enabled domain without active IO resources/pdevs):**
   - Guest executes `WRMSR` to `MSR_MTRRdefType`, fixed MTRR, or variable MTRR -> `hvm_msr_write_intercept()` (`hvm.c:3713,3720,3729,3737,3747`) -> `mtrr_*_msr_set()` (`mtrr.c:406,429,473`) -> `memory_type_changed(d)` (`mtrr.c:789`).
   - Or stub domain executes `XEN_DMOP_pin_memory_cacheattr` (`dm.c:605`) -> `hvm_set_mem_pinned_cacheattr()` (`mtrr.c:580`) with `type` in `{X86_MT_UC, X86_MT_WC, X86_MT_UCM}` (permitted at `mtrr.c:630` whenever `is_iommu_enabled(d) || cache_flush_permitted(d)`) -> sets `flush = true` -> calls `memory_type_changed(d)` (`mtrr.c:691`).
2. **Path B (dom0 revoking last iomem/ioport capability):**
   - `iomem_deny_access()` (`xen/include/xen/iocap.h:40-46`) or `ioports_deny_access()` (`xen/arch/x86/include/asm/iocap.h:43-45`) explicitly invokes `memory_type_changed(d)` only when `!is_iommu_enabled(d) && !cache_flush_permitted(d)`.

### What the attacker controls and what goes wrong
```c
// xen/arch/x86/hvm/mtrr.c:789-810
void memory_type_changed(struct domain *d)
{
    if ( cache_flush_permitted(d) &&
         d->vcpu && d->vcpu[0] && p2m_memory_type_changed(d) &&
         /*
          * Do the p2m type-change, but skip the cache flush if the domain is
          * not yet running.  The check for creation_finished must strictly be
          * done after the call to p2m_memory_type_changed().
          */
         d->creation_finished &&
         /*
          * The cache flush should be done if either: CPU doesn't have
          * self-snoop in which case there could be aliases left in the cache,
          * or (some) IOMMUs cannot force all DMA device accesses to be
          * snooped.
          */
         (!boot_cpu_has(X86_FEATURE_XEN_SELFSNOOP) ||
          (is_iommu_enabled(d) && !iommu_snoop)) )
    {
        flush_all(FLUSH_CACHE_EVICT);
    }
}
```
Compare with:
- `xen/arch/x86/mm/p2m-ept.c:512-513`: `if ( type != p2m_mmio_direct && !is_iommu_enabled(d) && !cache_flush_permitted(d) )` (EPT actively uses guest MTRRs and pinned cacheattrs whenever `is_iommu_enabled(d) || cache_flush_permitted(d)`).
- `xen/arch/x86/hvm/mtrr.c:630`: `if ( !is_iommu_enabled(d) && !cache_flush_permitted(d) ) return -EPERM;` (allows pinning `UC`/`WC`/`UCM` when `is_iommu_enabled(d)` is true even if `!cache_flush_permitted(d)`).
- `xen/include/xen/iocap.h:40-46` (`iomem_deny_access`) and `xen/arch/x86/include/asm/iocap.h:43-45` (`ioports_deny_access`): call `memory_type_changed(d)` specifically when `!is_iommu_enabled(d) && !cache_flush_permitted(d)`.

In Xen 4.22 (`r44`), commit `2d779cabdd` ("x86/hvm: reduce the need to flush caches in memory_type_changed()") changed line 791 from `(is_iommu_enabled(d) || cache_flush_permitted(d))` to `cache_flush_permitted(d)`, accidentally coupling `p2m_memory_type_changed(d)` to `cache_flush_permitted(d)`.

Consequences:
- **Stale EPT EMT when `is_iommu_enabled(d) && !cache_flush_permitted(d)` (`shown`):** If an IOMMU-enabled domain has no currently attached PCI devices or IO caps (e.g., after PCI detach or before PCI attach), MTRR WRMSRs and stubdom `XEN_DMOP_pin_memory_cacheattr(UC/WC/UCM)` return success while `memory_type_changed(d)` returns immediately without calling `p2m_memory_type_changed(d)`, leaving stale EPT cache attributes in place (in contrast to `X86_MT_WB`, which takes `mtrr.c:692-693` and still calls `p2m_memory_type_changed(d)`).
- **Dead no-op calls in `iomem_deny_access()` and `ioports_deny_access()` (`shown`):** Both functions call `memory_type_changed(d)` only after `cache_flush_permitted(d)` becomes `false`, so line 791 is guaranteed false and EPT entries are never recalculated back to `WB+IPAT` when the last IO range is removed.
- **No cross-domain security boundary violation (`inferred`):** When `!cache_flush_permitted(d)`, the domain has no attached PCI devices (`!has_arch_pdevs(d)`) and no IO port/MMIO permissions (`!has_arch_io_resources(d)`), so stale EPT cache attributes affect only that domain's own RAM unless a PCI device is subsequently attached without a `p2m_memory_type_changed(d)` call.

### Preconditions under Qubes defaults
- Intel VT-x with EPT (`p2m_memory_type_changed` is a no-op on AMD NPT).
- A domain with `is_iommu_enabled(d)` and no currently attached PCI device/IO resources (e.g., an HVM domain configured for PCI passthrough after detaching all PCI devices via `qvm-pci detach`, or before attaching a hotplugged PCI device), or dom0 revoking the last iomem/ioport permission from a non-IOMMU HVM domain.
- Could not establish whether Qubes `qvm-pci attach` / `libxl` invokes any separate `p2m_memory_type_changed` when hot-attaching a PCI device to an already-running `CDF_iommu` domain.

### Decisive observation for a lab test
On Xen 4.22 (`r44`, Intel EPT), create an HVM domain with `XEN_DOMCTL_CDF_iommu` enabled and no PCI device attached (`cache_flush_permitted(d) == false`), fault in a RAM EPT entry (`EMT = WB`), then either have the guest write `MSR_MTRRdefType = MTRRdefType_E | X86_MT_UC` or have its device model call `XEN_DMOP_pin_memory_cacheattr(..., X86_MT_UC)`. Observe that `ept_memory_type_changed()` is not invoked and the EPT entry retains `EMT = WB` instead of becoming `UC`.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`, 4.23-unstable): `git log -L 788,810:xen/arch/x86/hvm/mtrr.c` shows commit `2d779cabdd` introduced the `cache_flush_permitted(d)` restriction and `73c7f19946` only renamed `FLUSH_CACHE` -> `FLUSH_CACHE_EVICT`; still present at `HEAD`.
- `xsa-history.tsv`: no XSA covers this regression.
- `/srv/qubes-lab/tracker`: grep for `memory_type_changed` found `ENTRY-XEN-20261217/FINDINGS.md:35` (which analyzed `r43`'s unconditional `flush_all(FLUSH_CACHE)` when `iommu_snoop` is true — the issue `2d779cabdd` fixed) and `xen-devel` mail indexes from May 2025, not this regression.

### Comparison with r43
`r43` (Xen 4.19.6-9) has `if ( (is_iommu_enabled(d) || cache_flush_permitted(d)) && d->vcpu && d->vcpu[0] )` at `mtrr.c:781`: so `r43` does **not** have the `is_iommu_enabled(d)` regression, though `r43` still makes `iomem_deny_access()` / `ioports_deny_access()` no-ops because both require `!is_iommu_enabled(d) && !cache_flush_permitted(d)`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/mtrr.c:memory_type_changed` & `xenidx.py query --tree r44 "p2m memory type changed cache flush permitted iommu enabled"` top hits checked:
  - `xen/arch/x86/hvm/mtrr.c:hvm_set_mem_pinned_cacheattr` (630, 690-693): uses `!is_iommu_enabled(d) && !cache_flush_permitted(d)` at line 630, confirming the mismatch with `memory_type_changed()` at line 791; also calls `finish:` unconditionally even when `rc < 0` (`-EBUSY`/`-ENOSPC`/`-ENOMEM`).
  - `xen/arch/x86/mm/p2m.c:p2m_memory_type_changed` (135-172) and `xen/arch/x86/mm/p2m-ept.c:ept_memory_type_changed` (1228-1237): no extra `cache_flush_permitted` gate.
  - `xen/include/xen/iocap.h:18-48` (`iomem_permit_access`, `iomem_deny_access`) and `xen/arch/x86/include/asm/iocap.h:25-48` (`ioports_permit_access`, `ioports_deny_access`): both `*_deny_access` callers are broken by `mtrr.c:791`.

### Optional features / modes / parameters
| Feature / parameter | Qubes default | Source | Guest-changeable? |
|---|---|---|---|
| Intel EPT | On (Intel hosts) | Xen default + `CONFIG_SHADOW_PAGING` unset | No |
| `XEN_DOMCTL_CDF_iommu` | On for qubes with PCI devices (`sys-net`, `sys-usb`) | `qubes-core-admin` / `libxl` | No |
| `iomem_caps` / `ioport_caps` / `has_arch_pdevs` | Present while PCI device is attached | `xen/arch/x86/include/asm/iocap.h:22-23` | No |

### Ratings
- `defect: high` — Clear regression introduced by commit `2d779cabdd` in Xen 4.22 (plus long-standing dead-call bug for `iomem_deny_access`/`ioports_deny_access`).
- `trigger under Qubes defaults: low` — Functional EPT cacheability staleness only (no cross-domain security impact demonstrated), and requires an Intel IOMMU-enabled domain while no PCI device is attached or IO capability revocation.

---

## LEAD X44-0041-05 | xen/arch/x86/hvm/pmtimer.c:315 | Lockless race in guest-callable `pmtimer_change_ioport()` and `handle_evt_io()` causes permanent V0/V1 portio handler desync and shift-count UB

### Attacker-to-line path
1. An unprivileged multi-vCPU HVM qube (e.g., `sys-net`, `sys-usb`, or any HVM AppVM; `has_vpm(d)` is true) invokes hypercall `__HYPERVISOR_hvm_op` (`HVMOP_set_param`) with `domid = DOMID_SELF`, `index = HVM_PARAM_ACPI_IOPORTS_LOCATION`, `value = 0` or `1`.
2. `hvmop_set_param()` (`xen/arch/x86/hvm/hvm.c:4386-4409`) takes only `rcu_lock_domain_by_any_id` (no `domain_lock(d)` and no `PMTState.lock`) and calls `hvm_set_param()` (`hvm.c:4211`).
3. `hvm_allow_set_param()` (`hvm.c:4147`) explicitly permits `HVM_PARAM_ACPI_IOPORTS_LOCATION` to be set by the guest itself (`DOMID_SELF`).
4. `hvm_set_param()` calls `pmtimer_change_ioport(d, value)` (`hvm.c:4284` -> `xen/arch/x86/hvm/pmtimer.c:307-337`), and only *after* it returns writes `d->arch.hvm.params[HVM_PARAM_ACPI_IOPORTS_LOCATION] = value` (`hvm.c:4377`).
5. Concurrently, another vCPU of the same HVM qube either:
   - executes `IN`/`OUT` on `0x1f40..0x1f43` or `0xb000..0xb003` -> `hvm_portio_accept()` (`intercept.c:66-75`) -> `handle_evt_io()` (`xen/arch/x86/hvm/pmtimer.c:145-206`), or
   - concurrently calls `HVMOP_set_param(HVM_PARAM_ACPI_IOPORTS_LOCATION, ...)`.

### What the attacker controls and what goes wrong
```c
// xen/arch/x86/hvm/pmtimer.c:154-159, 194-201
    addr = port -
        ((v->domain->arch.hvm.params[
            HVM_PARAM_ACPI_IOPORTS_LOCATION] == 0) ?
         PM1a_STS_ADDR_V0 : PM1a_STS_ADDR_V1);

    spin_lock(&s->lock);
...
    else /* p->dir == IOREQ_READ */
    {
        data = acpi->pm1a_sts | ((uint32_t)acpi->pm1a_en << 16);
        data >>= 8 * addr;
        if ( bytes == 1 ) data &= 0xff;
        else if ( bytes == 2 ) data &= 0xffff;
        *val = data;
    }

// xen/arch/x86/hvm/pmtimer.c:307-337
int pmtimer_change_ioport(struct domain *d, uint64_t version)
{
    uint64_t old_version;

    if ( !has_vpm(d) )
        return -ENODEV;

    /* Check that version is changing. */
    old_version = d->arch.hvm.params[HVM_PARAM_ACPI_IOPORTS_LOCATION];
    if ( version == old_version )
        return 0;

    /* Only allow changes between versions 0 and 1. */
    if ( (version ^ old_version) != 1 )
        return -EINVAL;

    if ( version == 1 )
    {
        /* Moving from version 0 to version 1. */
        relocate_portio_handler(d, TMR_VAL_ADDR_V0, TMR_VAL_ADDR_V1, 4);
        relocate_portio_handler(d, PM1a_STS_ADDR_V0, PM1a_STS_ADDR_V1, 4);
    }
    else
    {
        /* Moving from version 1 to version 0. */
        relocate_portio_handler(d, TMR_VAL_ADDR_V1, TMR_VAL_ADDR_V0, 4);
        relocate_portio_handler(d, PM1a_STS_ADDR_V1, PM1a_STS_ADDR_V0, 4);
    }

    return 0;
}
```
The guest controls the timing and values (`0`/`1`) of concurrent `HVMOP_set_param(HVM_PARAM_ACPI_IOPORTS_LOCATION)` calls and concurrent port I/O to `0x1f40..0x1f43` / `0xb000..0xb003`. Neither `hvm_set_param()` nor `pmtimer_change_ioport()` nor `relocate_portio_handler()` holds any lock (`s->lock` or `domain_lock(d)`), `pmtimer_change_ioport()` ignores the `bool` return values of both `relocate_portio_handler()` calls, and `hvm.c:4377` updates `d->arch.hvm.params[HVM_PARAM_ACPI_IOPORTS_LOCATION]` only after both handlers have already been relocated.

Consequences:
- **Undefined behavior (`data >>= 8 * addr` with shift count `>= 32`) on `IOREQ_READ` (`shown`):** Between `pmtimer.c:327` (which moves `PM1a_STS` handler to `0xb000`) and `hvm.c:4377` (which writes `params[...] = 1`), another vCPU reading `0xb000` enters `handle_evt_io()` while `params[HVM_PARAM_ACPI_IOPORTS_LOCATION]` is still `0`, computing `addr = 0xb000 - 0x1f40 = 0x90c0` (or `0x1f40 - 0xb000 = 0xffff6f40` on `1 -> 0`) and executing `data >>= 8 * addr` at `pmtimer.c:197` (C UB for `uint32_t` shift `>= 32`).
- **Permanent V0/V1 handler split and permanent param desync (`shown`):** Two vCPUs racing `HVMOP_set_param(HVM_PARAM_ACPI_IOPORTS_LOCATION, 1)` and `0` can interleave lines 315, 326-333, and `hvm.c:4377` so that `TMR_VAL` ends up at V0 (`0x1f48`) while `PM1a_STS` stays at V1 (`0xb000`) with `params[HVM_PARAM_ACPI_IOPORTS_LOCATION] == 0` (since failed `relocate_portio_handler()` returns are ignored). Once desynchronized, every subsequent read on `0xb000` hits `addr = 0x90c0` permanently, and `pmtimer_change_ioport()` can no longer relocate `PM1a_STS` back cleanly.
- **No host memory corruption or crash on x86_64 release builds (`inferred`):** On x86_64 release builds (GCC 14), `data >>= (8 * addr)` lowers to `shr r32, cl` which masks `cl` by `0x1f`, returning scrambled bits of the guest's own `pm1a_sts`/`pm1a_en` without trapping or accessing out-of-bounds memory (though UBSan builds will trap on shift-exponent UB, and `IOREQ_WRITE` hits `default: gdprintk(...)` at `pmtimer.c:185`).

### Preconditions under Qubes defaults
- Any multi-vCPU HVM qube (`has_vpm(d)` true, which holds for `sys-net`, `sys-usb`, and any HVM AppVM; Qubes sets `vcpus = 2` by default in `qubes-core-admin/qubes/vm/qubesvm.py:903`).
- Does **not** apply to standard PVH AppVMs because `libxl_x86.c:16` sets only `XEN_X86_EMU_LAPIC` (`X86_EMU_PM` is unset, so `has_vpm(d)` is false and `pmtimer_change_ioport()` returns `-ENODEV`).
- No special Xen command-line options or XSM changes required (default dummy XSM permits `DOMID_SELF` on `HVM_PARAM_ACPI_IOPORTS_LOCATION`).

### Decisive observation for a lab test
In a 2-vCPU HVM qube (`has_vpm(d) == true`), have vCPU 0 repeatedly toggle `HVMOP_set_param(DOMID_SELF, HVM_PARAM_ACPI_IOPORTS_LOCATION, 0/1)` while vCPU 1 either issues `INW`/`OUTW` to `0x1f40`/`0xb000` or concurrently toggles the same param. Observe: (1) on a UBSan build, a shift-exponent UB report at `pmtimer.c:197`; (2) on a release build, rate-limited `Bad ACPI PM register write` `gdprintk` warnings in `xl dmesg` when `OUT` hits `default:` at `pmtimer.c:185`, and after concurrent `set_param` toggling, permanent mismatch where `HVMOP_get_param(HVM_PARAM_ACPI_IOPORTS_LOCATION)` disagrees with which of `0x1f40`/`0xb000` and `0x1f48`/`0xb008` responds to I/O.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`, 4.23-unstable): `git log -L 305,337:xen/arch/x86/hvm/pmtimer.c` and `-L 145,205:xen/arch/x86/hvm/pmtimer.c` show no locking or synchronization was ever added; still present at `HEAD`.
- `xsa-history.tsv`: `pmtimer.c` lists only XSA-121 (`handle_pmt_io` `*val = ~0`), unrelated.
- `/srv/qubes-lab/tracker`: grep for `pmtimer_change_ioport` and `handle_evt_io` found no prior bug report; notably `verification/full-tcb-proof-2026-12-10/entry_points/track-01-entry-points.json:1065` inaccurately stated `pmtimer_change_ioport relocates port handlers atomically under domain_lock`.

### Comparison with r43
`diff -u` confirms `pmtimer_change_ioport()` and `handle_evt_io()` have the exact same unsynchronized race and shift UB in `r43` (Xen 4.19.6-9) and `r44` (Xen 4.22.0-1); the sole difference is a MISRA `break;` added at `pmtimer.c:188`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/pmtimer.c:pmtimer_change_ioport` & `xenidx.py query --tree r44 "relocate portio handler HVM param change without lock"` top hits checked:
  - **Related defect in callee (`xen/arch/x86/hvm/intercept.c:308`, `relocate_portio_handler`, outside chunk):** `if ( (handler->portio.port == old_port) && (handler->portio.size = size) )` uses assignment `=` instead of comparison `==` and mutates `handler->portio.port` without synchronization against `hvm_portio_accept()`.
  - `xen/arch/x86/hvm/ioreq.c:262` (`arch_ioreq_server_destroy_all`): the only other caller of `relocate_portio_handler()`, passing `0xcf8, 0xcf8, 4` during teardown.
  - `xen/arch/x86/emul-i8254.c:handle_pit_io` (515-540) and `xen/arch/x86/hvm/rtc.c:handle_rtc_io` (709-735): fixed port addresses, not relocatable by guest `HVMOP_set_param`.

### Optional features / modes / parameters
| Feature / parameter | Qubes default | Source | Guest-changeable? |
|---|---|---|---|
| HVM mode (`virt_mode = hvm`, `X86_EMU_PM` -> `has_vpm(d)`) | On for `sys-net`, `sys-usb`, and HVM AppVMs; off for PVH AppVMs | `qubes-core-admin/qubes/vm/qubesvm.py:261-268`, `tools/libs/light/libxl_x86.c:11-16` | No |
| `vcpus >= 2` | `2` by default | `qubes-core-admin/qubes/vm/qubesvm.py:903` | No |
| `HVM_PARAM_ACPI_IOPORTS_LOCATION` | `0` at creation, switched to `1` by `hvmloader` | `xen/arch/x86/hvm/hvm.c:4147` | Yes (`DOMID_SELF` via `HVMOP_set_param`) |

### Ratings
- `defect: high` — Unsynchronized guest-callable relocation causing C shift-count UB and permanent portio-handler state corruption.
- `trigger under Qubes defaults: high` (reachable by any default 2-vCPU HVM qube such as `sys-net` or `sys-usb`; impact is limited to the calling guest's own ACPI PM1a state / UBSan trap rather than host memory corruption or crash on release x86_64 builds).

---

## LEAD X44-0041-06 | xen/arch/x86/hvm/mtrr.c:723 | `hvm_save_mtrr_msr()` saves `m->var_ranges[0]` into every variable MTRR slot instead of `m->var_ranges[i]` (dom0-only non-security bug; duplicate of held `XKe2e2-xen-xen-hvm-mtrr-save`)

### Attacker-to-line path
1. Privileged dom0 toolstack executes `XEN_DOMCTL_gethvmcontext` (`xen/arch/x86/domctl.c:515`, gated by `xsm_domctl`) -> `hvm_save()` (`xen/arch/x86/hvm/save.c:199`) -> `hvm_save_mtrr_msr()` (`xen/arch/x86/hvm/mtrr.c:698-734`).
2. Not reachable by any untrusted guest, stub domain, or driver domain (`CONFIG_MEM_SHARING` is disabled in Qubes `xen/.config`). Recorded here solely as a clear dom0-only code bug per audit rules.

### What the attacker controls and what goes wrong
```c
// xen/arch/x86/hvm/mtrr.c:721-725
    for ( i = 0; i < MASK_EXTR(hw_mtrr.msr_mtrr_cap, MTRRcap_VCNT); i++ )
    {
        hw_mtrr.msr_mtrr_var[i * 2] = m->var_ranges->base;
        hw_mtrr.msr_mtrr_var[i * 2 + 1] = m->var_ranges->mask;
    }
```
The loop iterates `i` from `0` to `VCNT - 1`, but lines 723-724 dereference `m->var_ranges->base` and `m->var_ranges->mask` (`m->var_ranges[0]`) instead of `m->var_ranges[i].base` and `m->var_ranges[i].mask`.
- **Silent loss of variable MTRRs `1..7` on HVM save/restore (`shown`):** Every saved variable MTRR entry receives a copy of slot 0, corrupting the guest's virtual MTRR state across save/restore or live migration.
- **No security boundary impact (`shown`):** Only dom0 can invoke `XEN_DOMCTL_gethvmcontext`, and the corruption affects only the saved guest's own virtual MTRR registers.

### Preconditions under Qubes defaults
- Requires dom0 to execute `XEN_DOMCTL_gethvmcontext` (save/restore or live migration of an HVM/PVH domain), which Qubes OS does not use in normal operation (`templates/libvirt/xen.xml:31-32` even sets `invtsc` assuming no migration).

### Decisive observation for a lab test
Configure distinct values in `MSR_IA32_MTRR_PHYSBASE(0)` and `MSR_IA32_MTRR_PHYSBASE(1)` in an HVM guest, dump the HVM context from dom0 with `xen-hvmctx` (`XEN_DOMCTL_gethvmcontext`), and observe that all 8 saved `msr_mtrr_var` pairs equal slot 0.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`, 4.23-unstable): `git log -L 718,735:xen/arch/x86/hvm/mtrr.c` confirms lines 723-724 are still unfixed at `HEAD`.
- `xsa-history.tsv`: no XSA covers this bug.
- `/srv/qubes-lab/tracker` & `JUDGE-QUEUE`: **duplicate** of `JUDGE-QUEUE/held/XKe2e2-xen-xen-hvm-mtrr-save.md`, `/srv/qubes-lab/tracker/work/XK-e2e2/kits/xen-hvm-mtrr-save/0001-x86-HVM-MTRR-save-all-variable-range-MTRRs-not-just-.patch`, `work/H2-public-fixes/verdicts.json`, and `work/ENTRY-XEN-20261217/FINDINGS.md:106` (already judged non-security and held).

### Comparison with r43
Identical bug in `r43` (Xen 4.19.6-9) and `r44` (Xen 4.22.0-1).

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/mtrr.c:hvm_save_mtrr_msr` & `xenidx.py query --tree r44 "hvm_save_entry loop saving per-vcpu MSR array registers"` top hits checked:
  - `xen/arch/x86/hvm/mtrr.c:hvm_load_mtrr_msr` (771-779): properly passes `MSR_IA32_MTRR_PHYSBASE(i)` / `hw_mtrr.msr_mtrr_var[i * 2]`.
  - `xen/arch/x86/hvm/mtrr.c:hvm_vcpu_cacheattr_init` (150-156): properly indexes `mtrr_state.var_ranges[i].base` / `.mask`.
  - `xen/arch/x86/hvm/vmx/vmx.c:vmx_save_guest_msrs` (716-737): no array loop.

### Optional features / modes / parameters
| Feature / parameter | Qubes default | Source | Guest-changeable? |
|---|---|---|---|
| HVM save/restore (`XEN_DOMCTL_gethvmcontext`) | Unused by Qubes OS (dom0-only) | `qubes-core-admin/templates/libvirt/xen.xml:31-32` | No |
| `CONFIG_MEM_SHARING` | Disabled (`not set`) | `r44/xen/.config` | No |

### Ratings
- `defect: high` — Unambiguous missing `[i]` array subscript corrupting saved variable MTRRs 1..7.
- `trigger under Qubes defaults: low` — Dom0-only, non-security functional bug; Qubes does not use HVM save/restore, and already tracked/held as `XKe2e2-xen-xen-hvm-mtrr-save`.
