# Findings - X44-0329

No guest-, stubdom-, or driver-domain-reachable security vulnerabilities were found in chunk `X44-0329` (`xen/arch/x86/dom0_build.c:1-666` and `xen/arch/x86/e820.c:1-693`, tree `r44`). All 30 functions remain in class `BOOT` (`0` class changes): every function in both files is placed in `.init.text` (`__init`), invoked solely during host boot from `__start_xen()` (directly, via `.init.setup` `custom_param` callbacks during `cmdline_parse()`, or via boot-only ACPI/IOMMU/AMD BSP init), and zeroed and unmapped by `init_done()` (`xen/arch/x86/setup.c:853-869`) before dom0 is unpaused or any untrusted guest exists.

One clear boot-only physical-memory-map corruption bug in `xen/arch/x86/e820.c` (unfixed in `r43`, `r44`, and newest upstream `119f9b8f47`, where its copy-pasted sibling in `pvh_add_mem_range()` was fixed upstream in commit `5dbe9edbbffc` without fixing `e820_add_range()`) is recorded below as a `code-note` lead.

---

## LEAD X44-0329-01 | xen/arch/x86/e820.c:549 | code-note: e820_add_range lowers ei[i].addr without increasing ei[i].size when prepending to an adjacent same-type entry

**Classification:** `code-note` (not security under the Qubes OS threat model; `BOOT`-only host E820 update reachable only from firmware/ACPI/boot hardware setup).

**Defect description:**
When `e820_add_range(s, e, type)` finds an existing sorted entry `ei[i]` of the same `type` starting immediately at the end of the inserted range (`rs == e`), it attempts to merge `[s, e)` onto the front of `[rs, rs + size)` by updating `ei[i].addr = s`, but omits `ei[i].size += e - s;`:

```c
/* xen/arch/x86/e820.c:537-558 */
int __init e820_add_range(uint64_t s, uint64_t e, uint32_t type)
{
    unsigned int i;
    struct e820entry *ei = e820.map;

    for ( i = 0; i < e820.nr_map; ++i )
    {
        uint64_t rs = ei[i].addr;
        uint64_t re = rs + ei[i].size;

        if ( rs == e && ei[i].type == type )
        {
            ei[i].addr = s;
            return 1;
        }

        if ( re == s && ei[i].type == type &&
             (i + 1 == e820.nr_map || ei[i + 1].addr >= e) )
        {
            ei[i].size += e - s;
            return 1;
        }
```

Instead of expanding `[rs, rs + size)` to `[s, rs + size)`, this shifts the entry down to `[s, s + size)` and silently drops `(e - s)` bytes at the upper end of the existing entry `[max(s + size, rs), rs + size)` (and if `e - s > size`, drops `[s + size, e)` of the newly requested range as well) while returning `1` (success). For example:
- In `iommu_unity_region_ok()` (`xen/drivers/passthrough/x86/iommu.c:811`), if an ACPI RMRR or IVMD contains a page `[addr, addr + PAGE_SIZE)` missing from E820 (`RAM_TYPE_UNKNOWN`) immediately preceding an existing `E820_RESERVED` entry `[addr + PAGE_SIZE, addr + PAGE_SIZE + sz)`, `e820_add_range()` shifts that `E820_RESERVED` entry down by `PAGE_SIZE`, silently un-reserving the final page `[addr + sz, addr + PAGE_SIZE + sz)` of the existing firmware reserved region.
- In `get_fam10h_pci_mmconf_base()` (`xen/arch/x86/x86_64/mmconf-fam10h.c:138`), if a small `E820_RESERVED` region starts immediately after the chosen 256 MiB MMCFG window (`start + SIZE`), `e820_add_range()` leaves the entry with the small existing size rather than `SIZE + old_size`, leaving almost the entire MMCFG window and the original reserved region uncovered in `e820` while still enabling MMCFG.

**Path:**
1. `__start_xen()` (`xen/arch/x86/setup.c:1985`) -> `acpi_iommu_init()` -> `acpi_dmar_init()` / `amd_iommu_get_ivrs_dev_entries()` -> `acpi_parse_one_rmrr()` (`xen/drivers/passthrough/vtd/dmar.c:641`) or `parse_ivmd_block()` (`xen/drivers/passthrough/amd/iommu_acpi.c:409`) -> `iommu_unity_region_ok()` (`xen/drivers/passthrough/x86/iommu.c:811`) -> `e820_add_range()` (`xen/arch/x86/e820.c:547-551`).
2. `__start_xen()` (`xen/arch/x86/setup.c:2050`) -> `identify_cpu(&boot_cpu_data)` -> `init_amd()` (`xen/arch/x86/cpu/amd.c:1279`, AMD Family 10h only) -> `fam10h_check_enable_mmcfg()` (`xen/arch/x86/x86_64/mmconf-fam10h.c:170`) -> `get_fam10h_pci_mmconf_base()` (`mmconf-fam10h.c:138`) -> `e820_add_range()` (`xen/arch/x86/e820.c:547-551`).
(Two other callers, `xen/arch/x86/guest/hyperv/hyperv.c:195` and `xen/arch/x86/pv/shim.c:103`, are not compiled under Qubes defaults because `CONFIG_HYPERV_GUEST` and `CONFIG_XEN_GUEST` are disabled.)

**Preconditions (Qubes defaults):**
- Boot/firmware only (no guest, stubdom, or driver domain can reach this `__init` function).
- On bare-metal Qubes OS defaults (`CONFIG_ACPI=y`, IOMMU enabled, `CONFIG_XSM` disabled, `CONFIG_XEN_GUEST` disabled, `CONFIG_HYPERV_GUEST` disabled): triggered if firmware provides an ACPI RMRR (Intel VT-d) or IVMD (AMD-Vi) unity region containing a `RAM_TYPE_UNKNOWN` page immediately preceding an existing `E820_RESERVED` entry in `e820.map[]`, or on AMD Family 10h with `PCI_CHECK_ENABLE_AMD_MMCONF` enabled when an existing `E820_RESERVED` entry starts at `start + 256 MiB`.

**Duplicate search & variants:**
- Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, commit `119f9b8f47a2`): `xen/arch/x86/e820.c:547-551` is still unfixed and identical to `r44`. Introduced in commit `4297249197` ("x86-64/MMCFG: finally make Fam10 enabling work", 2011) and kept verbatim through MISRA cleanup `d0eabe3eaf` (2023).
- Upstream fix of copy-pasted variant: commit `5dbe9edbbffc` ("x86/PVH: correct PVH Dom0 E820 region merge", 2026-10-06) fixed the exact same missing `size += e - s;` bug in `pvh_add_mem_range()` (`xen/arch/x86/hvm/dom0_build.c:229-234`, chunk `X44-0332`), which had been copied from `e820_add_range()`, but did not fix `e820_add_range()` itself.
- Tree `r43` (`xen/arch/x86/e820.c:557-561`): identical defect (`ei[i].addr = s;` without `ei[i].size += e - s;`), and `r43`'s `pvh_add_mem_range()` (`xen/arch/x86/hvm/dom0_build.c:228-232`) also predates `5dbe9edbbffc`.
- `xsa-history.tsv`: no XSAs touch `xen/arch/x86/e820.c`.
- Tracker (`/srv/qubes-lab/tracker`): no prior finding or advisory reports this missing size update in `e820_add_range()`. (Only `XF44-0190`/`XV-020` checked `e820_add_range` for `e + 1` wraparound.)
- Variant check (`xenidx.py similar r44:xen/arch/x86/e820.c:e820_add_range` and `query`):
  - `xen/arch/x86/hvm/dom0_build.c:218` (`pvh_add_mem_range`): same bug in `r44` and `r43`, fixed upstream in `5dbe9edbbffc` (covered by chunk `X44-0332`).
  - `xen/common/rangeset.c:115` (`rangeset_add_range`): stores inclusive `[s, e]` endpoints (`x->s`, `x->e`) rather than `(addr, size)`, so updating `x->s = s` preserves `x->e` correctly.
  - `xen/arch/x86/e820.c:585` (`e820_change_range_type`): recalculates both `addr` and `size` explicitly in all split/merge cases.

**Ratings:**
- `defect: medium` — unambiguous upstream bug (the exact pattern upstream already fixed in `pvh_add_mem_range` via `5dbe9edbbffc`) that silently truncates existing `E820_RESERVED` regions in the host E820 table and drops reserved-memory coverage, though boot-only and not attacker-reachable.
- `trigger under Qubes defaults: low` — requires specific firmware E820/RMRR/IVMD layout (an RMRR/IVMD page with `RAM_TYPE_UNKNOWN` immediately adjacent below an existing `E820_RESERVED` entry) or AMD Family 10h MMCFG enablement; no untrusted guest can trigger it.

---

## Notes on remaining functions (no other leads)

- **Boot-only memory-safety review of `xen/arch/x86/dom0_build.c` (16 functions):**
  - All 16 functions are `__init` and freed in `init_done()`.
  - Parameter parsers (`parse_amt`, `parse_dom0_mem`, `parse_dom0_max_vcpus`, `parse_dom0_nodes`, `parse_arch_dom0_param`, `process_dom0_ioports_disable`) operate on NUL-terminated boot command-line buffers (`opt[MAX_PARAM_SIZE]` or `opt_dom0_ioports_disable[200]`) with bounded array writes (`dom0_nr_pxms >= ARRAY_SIZE(dom0_pxms)`). A minor non-memory-safety quirk exists in `parse_dom0_max_vcpus()` at line 161 (`else if ( *s++ == '-' && *s )`): a single trailing garbage character such as `dom0_max_vcpus=4x` is skipped by the post-increment so `*s == '\0'` and `0` is returned instead of `-EINVAL`, without any out-of-bounds read because `*s` was checked non-zero at line 159.
  - `dom0_compute_nr_pages()`, `dom0_paging_pages()`, `dom0_max_vcpus()`, `alloc_dom0_vcpu0()`, `initdom_check_parms()`, `dom0_setup_permissions()`, and `construct_dom0()` perform bounded loops (`dom0_nr_pxms`, `nr_ioapics`, `e820.nr_map`) and guard `parms` dereferences in `dom0_compute_nr_pages()` with `is_pv_domain(d)` (PVH passes `parms == NULL`).
- **Boot-only memory-safety review of `xen/arch/x86/e820.c` (remaining 13 functions):**
  - `sanitize_e820_map()` relies on its callers (`e820_raw` populated in `setup.c`, `efi-boot.h`, `pvh-boot.c`) to keep `*pnr_map <= E820MAX`; all callers enforce this bound, 64-bit `addr + size` wraparound is rejected before sorting (so every non-empty region has `start < end`, keeping `overlap_entries` balanced and `<= old_nr <= E820MAX`), and output stops cleanly when `++new_bios_entry >= ARRAY_SIZE(new_bios)`.
  - `add_memory_region()`, `clip_to_limit()`, `machine_specific_memory_setup()`, and `e820_change_range_type()` bounds-check all `e820.map[]` / `map->map[]` accesses and `memmove()` lengths against `ARRAY_SIZE(map->map)` (`E820MAX = 1024`).
  - `mtrr_top_of_ram()` uses `paddr_bits` (initialized to 36..`PADDR_BITS` before `init_e820()`) and performs no array indexing.
- **Historical XSAs (`xsa-history.tsv`):**
  - `xen/arch/x86/dom0_build.c` lists `XSA-46`, `XSA-55`, `XSA-77`, `XSA-125`, `XSA-222` (from the older combined `domain_build.c` before PV/PVH split): IRQ0 remains excluded (`irqs_permit_access(d, 1, nr_irqs_gsi - 1)` at line 500), dom0 IOMEM upper bound remains constrained to `domain_max_paddr_bits(d)` (line 498), and ELF checks were split to `pv/dom0_build.c` and `hvm/dom0_build.c`.
  - `xen/arch/x86/e820.c` has no historical XSAs.
