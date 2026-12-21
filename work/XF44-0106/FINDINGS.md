# Findings — X44-0106 (`xen/arch/x86/domain_page.c:1-338`)

## LEAD X44-0106-01 | xen/arch/x86/domain_page.c:72 | Broken directmap cutoff `PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))` under `CONFIG_PDX_OFFSET_COMPRESSION`

### Path from attacker to line
1. **PV64 stub domain (or any PV domain) via MMU/grant/memory hypercall (to `map_domain_page`, line 72):**
   - PV64 stubdom enters Xen via `HYPERVISOR_mmu_update` -> `do_mmu_update()` (`xen/arch/x86/mm.c:4132`) -> `map_domain_page(mfn)` (`xen/arch/x86/domain_page.c:62, 72`), or `HYPERVISOR_grant_table_op(GNTTABOP_copy)` -> `gnttab_copy_claim_buf()` (`xen/common/grant_table.c:3058`) -> `map_domain_page(buf->mfn)` (`xen/arch/x86/domain_page.c:72`), or `HYPERVISOR_mmuext_op` / `new_guest_cr3()` (`xen/arch/x86/mm.c:3306`) / `promote_l{1..4}_table()` (`xen/arch/x86/mm.c:1324, 1415, 1532, 1759`) -> `map_domain_page(mfn)` (`xen/arch/x86/domain_page.c:72`).
2. **Any PV/HVM/PVH guest via global mapping hypercall (to `map_domain_page_global`, line 305):**
   - Guest calls `VCPUOP_register_vcpu_info` / `VCPUOP_register_runstate_memory_area` / `VCPUOP_register_vcpu_time_memory_area` -> `map_guest_area()` (`xen/common/domain.c:1885`) -> `__map_domain_page_global(pg)` (`xen/include/xen/domain_page.h:51`) -> `map_domain_page_global(mfn)` (`xen/arch/x86/domain_page.c:297, 305`), or `EVTCHNOP_init_control` / `EVTCHNOP_expand_array` -> `map_guest_page()` (`xen/common/event_fifo.c:437`) -> `__map_domain_page_global(p)` -> `map_domain_page_global(mfn)` (`xen/arch/x86/domain_page.c:305`).
3. **Domain creation setup gate (`mapcache_domain_init`, line 234):**
   - Toolstack creates a PV domain (e.g., PV64 stubdom) via `XEN_DOMCTL_createdomain` -> `arch_domain_create()` (`xen/arch/x86/domain.c:911`) -> `mapcache_domain_init(d)` (`xen/arch/x86/domain_page.c:226, 234`).

### What goes wrong (with quoted code)

In `r44` (Xen 4.22.0, `# CONFIG_DEBUG is not set`, `# CONFIG_BIGMEM is not set`), `CONFIG_PDX_OFFSET_COMPRESSION` is selected by default on x86 (`xen/common/Kconfig:62`, `CONFIG_PDX_OFFSET_TBL_ORDER=6`, 64-entry lookup tables, verified compiled into `xen-syms` via `xen/include/xen/pdx.h:234, 239` in `meta/r44/build/dwarf-functions.tsv`). Under `NDEBUG` (release build), three functions in `xen/arch/x86/domain_page.c` test whether an MFN (or `max_page`) fits inside the PV shortened directmap (`[DIRECTMAP_VIRT_START, HYPERVISOR_VIRT_END)`, 5 TiB wide when `!CONFIG_BIGMEM`) by converting the end virtual address `HYPERVISOR_VIRT_END - 1` back to a physical address with `__pa()` and comparing MFNs numerically:

`xen/arch/x86/domain_page.c:71-74` (`map_domain_page`):
```c
#ifdef NDEBUG
    if ( mfn_x(mfn) <= PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1)) )
        return mfn_to_virt(mfn_x(mfn));
#endif
```

`xen/arch/x86/domain_page.c:233-236` (`mapcache_domain_init`):
```c
#ifdef NDEBUG
    if ( !mem_hotplug && max_page <= PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1)) )
        return 0;
#endif
```

`xen/arch/x86/domain_page.c:304-307` (`map_domain_page_global`):
```c
#ifdef NDEBUG
    if ( mfn_x(mfn) <= PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1)) )
        return mfn_to_virt(mfn_x(mfn));
#endif
```

`__pa(HYPERVISOR_VIRT_END - 1)` expands (`asm/x86_64/page.h:41`, `asm/pdx.h:54`, `xen/pdx.h:214, 239-243`) to:
```c
#define DMAPOFF_TBL_IDX(off) \
    (((off) >> (pdx_index_shift + PAGE_SHIFT)) & PDX_TBL_MASK)

static inline paddr_t directmapoff_to_maddr_xlate(unsigned long offset)
{
    return offset + ((paddr_t)pdx_pfn_lookup[DMAPOFF_TBL_IDX(offset)] <<
                     PAGE_SHIFT);
}
```
where `offset = (HYPERVISOR_VIRT_END - 1) - DIRECTMAP_VIRT_START = 5 TiB - 1` (`0x4ffffffffff`).

Under the older `CONFIG_PDX_MASK_COMPRESSION` (`r43`), removing a shared zero-bit hole was globally order-preserving, so `mfn <= PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))` was equivalent to `(unsigned long)mfn_to_virt(mfn_x(mfn)) < HYPERVISOR_VIRT_END`. Under `CONFIG_PDX_OFFSET_COMPRESSION` (`r44`), `pdx_pfn_lookup[i]` stores `ranges[i].base_pfn - pdx_region_size * i` only for `i < nr_ranges` (and `0` for all unused slots, `xen/common/pdx.c:502-522`). `directmapoff_to_maddr_xlate()` is only valid on offsets inside actual mapped PDX ranges and is **not** monotonic across unmapped holes between regions. Evaluating `__pa(HYPERVISOR_VIRT_END - 1)` produces two concrete failure modes:

1. **Overshoot / fatal Xen page fault on PV vCPUs (`shown`):** When `dmap_idx = DMAPOFF_TBL_IDX(5 TiB - 1) < nr_ranges` lands in the unmapped tail of region `k = dmap_idx`, adding `pdx_pfn_lookup[k]` extrapolates region `k`'s offset past the physical start of region `k + 1` whenever `ranges[k + 1].base_pfn < ranges[k].base_pfn + ((5 TiB - 1) - k * pdx_region_size) / PAGE_SIZE`.
   - Concrete layout passing `pfn_pdx_compression_setup()` (`xen/common/pdx.c:349-517`, `gain == true`, ~1.7 TiB total RAM):
     - Range 0: `[0, 1028 GiB)` -> PFN bucket 0 -> directmap offset `[0, 1028 GiB)`
     - Range 1: `[2048 GiB, 2560 GiB)` -> PFN bucket 1 -> directmap offset `[2048, 2560 GiB)`
     - Range 2: `[5248 GiB, 5376 GiB)` -> PFN bucket 2 -> directmap offset `[4096, 4224 GiB)` (`pdx_pfn_lookup[2] = 1152 GiB >> 12`)
     - Range 3: `[6148 GiB, 6212 GiB)` -> PFN bucket 3 -> directmap offset `[6144, 6208 GiB)` (**above 5120 GiB = `HYPERVISOR_VIRT_END`**; sits in PML4 slot 274)
   - Here `pfn_index_shift = 29`, `pdx_index_shift = 29` (`pdx_region_size = 2048 GiB`), `dmap_idx = (5 TiB - 1) >> 41 = 2`, so `PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1)) = (5120 + 1152) GiB >> 12 - 1 = 0x61ffffff` (`6272 GiB - 4 KiB`), while `max_page = 0x61100000` (`6212 GiB`).
   - Result in `domain_page.c`:
     - `mapcache_domain_init()` (`line 234`): `max_page <= 0x61ffffff` is **true**, so PV mapcache is never initialized (`dcache->inuse == NULL`).
     - `map_domain_page(mfn)` (`line 72`) and `map_domain_page_global(mfn)` (`line 305`): for every MFN in Range 3 (`0x60100000..0x610fffff`), `mfn_x(mfn) <= 0x61ffffff` is **true**, so both return `mfn_to_virt(mfn)` in PML4 slot 274 (`>= HYPERVISOR_VIRT_END`).
     - In `init_xen_l4_slots()` (`xen/arch/x86/mm.c:1660, 1719-1727`), HVM and PVH domains (`short_directmap = false`) map slots `262..510`, so PVH dom0 and PVH/HVM AppVMs do not fault, whereas PV domains (`short_directmap = true`, including PV64 stub domains) only map slots `256..271` (`< HYPERVISOR_VIRT_END`). The first dereference of the pointer returned by `map_domain_page()` or `map_domain_page_global()` on a PV vCPU faults Xen with a fatal Ring-0 `#PF` (host crash).
   - What the attacker controls: the guest does **not** control the host E820/SRAT memory map; however, on an affected host (especially with PVH dom0, which boots cleanly), a PV64 stub domain whose pages are allocated from Range 3 triggers the fatal Xen `#PF` through normal MMU/grant/vcpu_op hypercalls (`inferred` for dom0 boot survival vs stubdom trigger depending on whether dom0 is PVH or PV, since `setup.c:1775` and `setup.c:1908` share the same `__pa(HYPERVISOR_VIRT_END - 1)` calculation).

2. **False negative on unpopulated `pdx_pfn_lookup[dmap_idx]` (`shown`):** When `dmap_idx = DMAPOFF_TBL_IDX(5 TiB - 1) >= nr_ranges` (including the real 4-socket Intel Granite Rapids SRAT layout documented in commit `c5c45bcbd6`: 4 nodes of 512 GiB at `0`, `6.24 TiB`, `12.49 TiB`, `18.74 TiB`, `pdx_region_size = 1 TiB`, `dmap_idx = 4`), `pdx_pfn_lookup[dmap_idx]` is `0`, so `PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))` collapses to `5 TiB >> 12 - 1` (`0x4fffffff`), even though all 4 nodes map into directmap offsets `[0, 3.5 TiB) < 5 TiB`.
   - `mapcache_domain_init()` (`line 234`) allocates PV mapcaches unnecessarily (`max_page = 19.24 TiB > 5 TiB`).
   - `map_domain_page()` (`line 72`) misses the fast path for all MFNs on Nodes 1–3, forcing locked mapcache allocations and local TLB flushes on PV vCPUs.
   - `map_domain_page_global()` (`line 305`) misses the fast path for all MFNs on Nodes 1–3 and calls `vmap(&mfn, 1)` for every guest type (HVM, PVH, and PV), consuming the shared 64 GiB `VMAP_DEFAULT` arena and incurring global page-table updates/TLB flushes for pages that are already in the directmap.

### Preconditions under Qubes defaults
- **Build & config:** `r44` Xen 4.22.0 release build (`# CONFIG_DEBUG is not set` -> `NDEBUG` defined, `# CONFIG_BIGMEM is not set`, `CONFIG_PDX_OFFSET_COMPRESSION=y` with `CONFIG_PDX_OFFSET_TBL_ORDER=6`, `pdx-compress` defaults to `true` in `xen/common/pdx.c:98`, no override in `qubes-vmm-xen/xen.spec.in`).
- **Domain type:** For the fatal `#PF` (failure mode 1), a PV domain running on the host — under Qubes defaults, PV64 Linux stub domains (used by `sys-net`, `sys-usb`, and other HVM qubes) or PV dom0. For unnecessary `vmap()` consumption (failure mode 2), any domain (PVH, HVM, or PV64 stubdom) allocated pages from physical addresses `> 5 TiB` compressed below 5 TiB directmap offset.
- **XSM:** Off by default (`# CONFIG_XSM is not set`); not gated by XSM.
- **Host hardware precondition:** Requires a host with ACPI SRAT multi-node sparse RAM layout where `pfn_pdx_compression_setup()` activates `CONFIG_PDX_OFFSET_COMPRESSION` and either:
  - (Mode 1, crash) `ranges[dmap_idx]`'s extrapolated offset overshoots `ranges[dmap_idx + 1].base_pfn` across the 5 TiB directmap boundary (requires multi-terabyte sparse physical address space, >= 4 compressed ranges spanning > 6 TiB physical); or
  - (Mode 2, unnecessary mapcache/`vmap` fallback) RAM exists above 5 TiB physical address while compressing below 5 TiB directmap offset (e.g., 4-socket Granite Rapids or 2-node sparse/CXL host with RAM at >= 6 TiB).
- **Could not establish:** Whether any real shipping Qubes hardware platform has a Mode 1 SRAT layout (Mode 2 is directly proven on the real 4-socket Intel Granite Rapids layout from commit `c5c45bcbd6`). An unprivileged guest cannot alter the host SRAT/E820 map.

### Decisive observation for a lab test
- Boot Xen `r44` (`CONFIG_PDX_OFFSET_COMPRESSION=y`, `NDEBUG`) in a nested QEMU/KVM VM configured with synthetic ACPI SRAT / E820 memory ranges matching Mode 1 (e.g., 4 ranges with `pdx_region_size = 2048 GiB`, Range 2 near top of bucket 2 and Range 3 at start of bucket 3, or equivalently lowered `HYPERVISOR_VIRT_END` / small RAM simulation) and PVH dom0 plus a PV64 guest:
  - Observe `PFN compression using lookup table shift ...` in `xl dmesg`, `map_domain_page()` returning a VA `>= HYPERVISOR_VIRT_END` (`>= 0xffff880000000000`) for a Range 3 MFN on the PV64 vCPU, and a fatal Xen `#PF` (non-present L4 entry in slot 274) when that VA is dereferenced.
  - For Mode 2, boot with 2 sparse RAM ranges (e.g., `[0, 64 GiB)` and `[6 TiB, 6 TiB + 64 GiB)` or Granite Rapids layout) and observe `map_domain_page_global()` returning a `VMAP_VIRT_START` VA (`0xffff82c0...`) instead of `DIRECTMAP_VIRT_START` for an MFN in Range 1 even though `mfn_to_virt(mfn) < HYPERVISOR_VIRT_END`.
- Expected fix check: replacing `mfn_x(mfn) <= PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))` with `(unsigned long)mfn_to_virt(mfn_x(mfn)) < HYPERVISOR_VIRT_END` (or `maddr_to_directmapoff(mfn_to_maddr(mfn)) < HYPERVISOR_VIRT_END - DIRECTMAP_VIRT_START`, and checking `max_pdx` / `pdx_to_virt(max_pdx - 1)` in `mapcache_domain_init()`) eliminates both failure modes.

### Duplicate search
- **Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, QubesOS/xen `dev-qubes`, 4.23-unstable):** Still present verbatim at `xen/arch/x86/domain_page.c:72`, `:234`, and `:301` (`git log -L` shows lines 72/234/301 have not changed their `__pa(HYPERVISOR_VIRT_END - 1)` logic since 2013/2015, predating `CONFIG_PDX_OFFSET_COMPRESSION` added in commit `c5c45bcbd6`, Aug 2025; commit `6d59811c3e` on Nov 3 2026 touched `mapcache_domain_init()` return type to `void` but kept line 234 unchanged).
- **`xsa-history.tsv`:** `-` (no prior XSAs recorded for `xen/arch/x86/domain_page.c`).
- **Tracker (`/srv/qubes-lab/tracker`):** Grep for `domain_page`, `map_domain_page`, `mapcache_domain_init`, `map_domain_page_global`, `PDX_OFFSET_COMPRESSION`, and `directmapoff_to_maddr` returned no matching finding (only unrelated references to `map_domain_page_global` in `XF44-0140` ioreq race).

### Comparison with `r43`
- `xen/arch/x86/domain_page.c` is byte-identical between `r43` and `r44` (`diff -u` is empty).
- However, **`r43` (Xen 4.19.6) is NOT affected** by this defect because `r43` does not have `CONFIG_PDX_OFFSET_COMPRESSION` (`xen/common/Kconfig` only has `CONFIG_PDX_COMPRESSION`, i.e., mask compression, for which `directmapoff_to_maddr()` is globally order-preserving on valid zero-hole addresses).

### Variants checked
Ran `xenidx.py similar r44:xen/arch/x86/domain_page.c:map_domain_page`, `xenidx.py similar r44:xen/arch/x86/domain_page.c:mapcache_domain_init`, `xenidx.py query --tree r44 "compare mfn against HYPERVISOR_VIRT_END directmap boundary using __pa or virt_to_mfn"`, and `grep -rn 'HYPERVISOR_VIRT_END - 1' /srv/lanes/xenwave/trees/r44/xen/`:
- **Same bug class in other files (outside chunk X44-0106, noted as variants):**
  - `xen/arch/x86/include/asm/mm.h:658-663` (`arch_mfns_in_directmap`, hit #2 in `xenidx.py query`): computes `(mfn + nr) <= (virt_to_mfn(eva - 1) + 1)` with `eva = min(DIRECTMAP_VIRT_END, HYPERVISOR_VIRT_END)`, which has the exact same broken `virt_to_mfn(HYPERVISOR_VIRT_END - 1)` inverse under `CONFIG_PDX_OFFSET_COMPRESSION` (used by `xen/common/page_alloc.c:619, 628`).
  - `xen/arch/x86/setup.c:1775` (`limit = __pa(HYPERVISOR_VIRT_END - 1) + 1`), `setup.c:1815` (`PFN_UP(__pa(HYPERVISOR_VIRT_END - 1))`), `setup.c:1908-1910` (`max_page - 1 > virt_to_mfn(HYPERVISOR_VIRT_END - 1)` -> `xenheap_max_mfn(lo)`): same broken inverse at boot, causing Mode 1 ranges above `HYPERVISOR_VIRT_END` to be mapped with `_PAGE_GLOBAL` and placed into xenheap, and Mode 2 ranges on Granite Rapids to be excluded from xenheap.
  - `xen/arch/x86/x86_64/mm.c:1231` (`memory_add`: `i = virt_to_mfn(HYPERVISOR_VIRT_END - 1) + 1`): same broken inverse during memory hotplug.
- **Other `xenidx.py` hits checked and clean:**
  - `xen/arch/x86/domain_page.c:325` (`domain_page_map_to_mfn`): converts an actual mapped directmap VA (`va >= DIRECTMAP_VIRT_START`) via `virt_to_mfn(ptr)`, which is always inside a valid mapped PDX region; clean.
  - `xen/arch/x86/include/asm/x86_64/page.h:37-59` (`virt_to_maddr` / `maddr_to_virt`): helpers themselves assume valid mapped addresses; the bug is calling `__pa()` / `virt_to_mfn()` on the arbitrary boundary address `HYPERVISOR_VIRT_END - 1` and comparing MFNs against the result.
  - `xen/common/pdx.c:38` (`__mfn_valid`): validates `mfn` against `pfn_bases[PFN_TBL_IDX(mfn)]` and `pdx_region_size`; clean.

### Optional features / modes / parameters
- `CONFIG_PDX_OFFSET_COMPRESSION`: **Enabled by default** on x86 in `r44` (`xen/common/Kconfig:62`, `CONFIG_HAS_PDX=y` in `xen/.config:58`, `CONFIG_PDX_OFFSET_TBL_ORDER=6` in `xen/common/Kconfig:97`). Not guest-controllable.
- `pdx-compress` Xen boot option: **Enabled (`true`) by default** (`xen/common/pdx.c:98`); no Qubes override found in `qubes-vmm-xen/xen.spec.in`. Not guest-controllable.
- `CONFIG_DEBUG` / `NDEBUG`: `# CONFIG_DEBUG is not set` in `xen/.config:140`, so `NDEBUG` is defined (`xen/include/xen/config.h:88-89`), enabling the buggy fast paths. Not guest-controllable.
- `CONFIG_BIGMEM`: `# CONFIG_BIGMEM is not set` in `xen/.config:29`, setting the PV directmap ceiling `HYPERVISOR_VIRT_END - DIRECTMAP_VIRT_START` to 5 TiB (`xen/arch/x86/include/asm/config.h:189`). Not guest-controllable.
- PV64 stub domain (`is_pv_vcpu`): **Enabled by default** in Qubes OS for HVM qubes (`sys-net`, `sys-usb`, etc.; `qubes-vmm-xen` `1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch`). Not guest-controllable.
- Host physical SRAT/E820 memory map: Hardware/firmware-determined; **not** guest-controllable.

### Ratings
- `defect: high` — Clear, provable logic bug in `xen/arch/x86/domain_page.c:72, 234, 305` (and sibling `HYPERVISOR_VIRT_END - 1` checks in `setup.c`, `asm/mm.h`, `x86_64/mm.c`) introduced by making `CONFIG_PDX_OFFSET_COMPRESSION` the x86 default in Xen 4.22 (`r44`) without updating `__pa(HYPERVISOR_VIRT_END - 1)` comparisons that assumed a globally monotonic directmap inverse. Causes fatal Xen `#PF` crashes on Mode 1 SRAT layouts and unnecessary PV mapcache / global `vmap()` consumption on real Mode 2 hardware (such as the 4-socket Granite Rapids layout in commit `c5c45bcbd6`).
- `trigger under Qubes defaults: low` — Requires rare multi-terabyte sparse NUMA/SRAT server hardware (`> 5–6 TiB` physical address span across multiple nodes) that an untrusted guest cannot induce; typical Qubes OS desktop/laptop hardware has a single contiguous RAM range below 5 TiB where PDX offset compression does not activate (`pfn_pdx_compression_setup()` returns `false`). If Qubes OS runs on an affected Mode 1 server (with PVH dom0), a PV64 stub domain can trigger a host crash via normal MMU/grant/memory hypercalls.
