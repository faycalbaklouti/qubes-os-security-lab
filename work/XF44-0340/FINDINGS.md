# Findings — X44-0340

No guest-reachable security vulnerabilities were found in chunk `X44-0340` (`xen/arch/x86/setup.c:1130-2362`). All 5 functions remain class `BOOT` under Qubes OS defaults (`!CONFIG_XSM`, `!CONFIG_LATE_HWDOM`, `!CONFIG_PV_SHIM`, `!CONFIG_DEBUG`) and are placed in `.init.text`, which `init_done()` zeros, unmaps, and frees before dom0 or any guest runs.

One boot/dom0-only memory-safety defect in `__start_xen()` (`r44` Xen 4.22.0-1 and `r43` Xen 4.19.6-9, already fixed in newest upstream `dev-qubes` commit `f93ffa1309cd`) is recorded below as a `code-note` lead.

## LEAD X44-0340-01 | xen/arch/x86/setup.c:1909 | code-note: conditional xenheap_max_mfn() in __start_xen() leaves xenheap uncapped on >5 TiB memory hot-add

**Classification:** `code-note` (not security under the Qubes OS threat model; boot initialization paired with dom0-only `XENPF_mem_hotadd`).

**Path:**
- Boot path: `xen/arch/x86/boot/x86_64.S:101` (`tailcall __start_xen`) or `xen/arch/x86/efi/efi-boot.h:275` -> `__start_xen()` (`xen/arch/x86/setup.c:1134`) -> lines `1674-1675` and `1909-1915`.
- Runtime trigger path (dom0 only): `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:254`, enforces `xsm_platform_op(XSM_PRIV, op->cmd)`, permitting only `is_control_domain(current->domain)` under Qubes `!CONFIG_XSM`) -> `case XENPF_mem_hotadd:` (`platform_hypercall.c:789-793`) -> `memory_add()` (`xen/arch/x86/x86_64/mm.c:1206-1324`) -> `transfer_pages_to_heap()` (`mm.c:1137`) -> `init_domheap_pages()` -> buddy allocator -> `alloc_xenheap_pages()` (`xen/common/page_alloc.c:2509-2529`).

**Defect description:**
In `r44` (`xen/arch/x86/setup.c:1674-1675` and `1909-1915`), `__start_xen()` calls `xenheap_max_mfn()` only if `highmem_start` is non-zero or if boot-time `max_page - 1` already exceeds `virt_to_mfn(HYPERVISOR_VIRT_END - 1)` (5 TiB on non-`CONFIG_BIGMEM` builds, PML4 slots `262..271`):

```c
/* xen/arch/x86/setup.c:1674-1675 */
    if ( highmem_start )
        xenheap_max_mfn(PFN_DOWN(highmem_start - 1));
...
/* xen/arch/x86/setup.c:1909-1915 */
    if ( max_page - 1 > virt_to_mfn(HYPERVISOR_VIRT_END - 1) )
    {
        unsigned long lo = virt_to_mfn(HYPERVISOR_VIRT_END - 1);
        uint64_t mask = PAGE_SIZE - 1;

        if ( !highmem_start )
            xenheap_max_mfn(lo);
```

In release builds (`# CONFIG_DEBUG is not set`, i.e., `NDEBUG` defined in Qubes `xen/.config`), `highmem_start` is compiled out (`xen/arch/x86/setup.c:102-105`) and evaluates to `0`. On any system that boots with `<= 5 TiB` of RAM (`max_page - 1 <= virt_to_mfn(HYPERVISOR_VIRT_END - 1)`), `xenheap_max_mfn()` is never called, so `xenheap_bits` (`xen/common/page_alloc.c:2495-2502`) remains `0`.

`alloc_xenheap_pages()` (`xen/common/page_alloc.c:2516-2528`) relies on `xenheap_bits` to constrain xenheap allocations to MFNs addressable through the "short" directmap (`[DIRECTMAP_VIRT_START, HYPERVISOR_VIRT_END)`, PML4 slots `262..271`) that is present in PV guest page tables (`ROOT_PAGETABLE_PV_XEN_SLOTS`, `xen/arch/x86/include/asm/config.h:129-138,189-196`):

```c
/* xen/common/page_alloc.c:2516-2528 */
    if ( xenheap_bits && (memflags >> _MEMF_bits) > xenheap_bits )
        memflags &= ~MEMF_bits(~0U);
    if ( !(memflags >> _MEMF_bits) )
        memflags |= MEMF_bits(xenheap_bits);

    pg = alloc_domheap_pages(NULL, order, memflags | MEMF_no_scrub);
...
    return page_to_virt(pg);
```

If dom0 subsequently hot-adds physical memory above 5 TiB via `XENPF_mem_hotadd`, `memory_add()` maps those MFNs into the extended directmap (`>= HYPERVISOR_VIRT_END`, PML4 slots `>= 272`, `xen/arch/x86/x86_64/mm.c:1239-1247`) and hands them to the buddy allocator via `init_domheap_pages()` (`mm.c:1137,1319`). Because `xenheap_bits == 0`, `alloc_xenheap_pages()` can allocate those high MFNs and return virtual addresses `>= HYPERVISOR_VIRT_END`. While running on a PV guest CR3 (such as PV dom0 or a PV64 Linux stubdomain `*-dm`), PML4 slots `>= 272` belong to the PV guest rather than Xen, so Ring-0 dereferences of such xenheap pointers either fault (host `#PF` crash) or read/write PV guest-controlled mappings.

**Preconditions under Qubes defaults:**
- `CONFIG_DEBUG` unset (`NDEBUG`): **true** in Qubes `xen/.config` (`highmem_start` is always `0`).
- `CONFIG_ACPI_NUMA=y` and `XENPF_mem_hotadd` compiled in: **true** in Qubes `xen/.config`.
- `CONFIG_XSM` unset (dummy policy): **true** in Qubes `xen/.config`, so `do_platform_op(XENPF_mem_hotadd)` requires `is_control_domain()` (dom0 only); untrusted PVH/HVM qubes, stub domains, and driver domains cannot call it.
- Host must boot with `<= 5 TiB` RAM, firmware ACPI SRAT must advertise an `ACPI_SRAT_MEM_HOT_PLUGGABLE` NUMA range extending above 5 TiB (`mem_hotplug` / `valid_numa_range()`), and dom0 must execute `XENPF_mem_hotadd` for physical addresses above 5 TiB while PV domains (PV dom0 or PV64 stubdomains) are active.

**Duplicate search:**
- **Newest upstream tree (`aws:/srv/qubes-lab/repos/xen`, `QubesOS/xen` `dev-qubes`, HEAD `119f9b8f47`):** **Already fixed upstream** in commit `f93ffa1309cd` (*"x86: invoke xenheap_max_mfn() unconditionally"*, 2026-11-02, Jan Beulich, `Fixes: adc5afbf1c70`), which moves `if ( !highmem_start ) xenheap_max_mfn(virt_to_mfn(HYPERVISOR_VIRT_END - 1));` above the `if ( max_page - 1 > ... )` branch. Neither `r44` (`RELEASE-4.22.0` + qubes-vmm-xen `main` `9b0525df4bcc`) nor `r43` (`RELEASE-4.19.6` + qubes-vmm-xen `release4.3` `60777e871b5a`) carries this commit yet.
- **`xsa-history.tsv`:** lists `XSA-9, XSA-67, XSA-254, XSA-273, XSA-293, XSA-305, XSA-451, XSA-455, XSA-492` for `xen/arch/x86/setup.c`; all 9 fix commits were checked and none relates to `xenheap_max_mfn()`.
- **Tracker (`/srv/qubes-lab/tracker`):** 0 matches for `__start_xen`, `xenheap_max_mfn`, `init_xen_cap_info`, `remove_xen_ranges`, `io_bitmap_cb`, or `setup_io_bitmap`.

**Other tree (`r43`):**
- Affected identically at `xen/arch/x86/setup.c:1739-1745`.

**Variants checked (`xenidx.py`):**
- `xenidx.py similar r44:xen/arch/x86/setup.c:__start_xen -k 10` and `xenidx.py query --tree r44 "xenheap maximum mfn limit directmap memory hotplug" -k 15`: checked `xen/common/page_alloc.c:xenheap_max_mfn` (`:2495`), `xen/arch/x86/include/asm/mm.h:arch_mfns_in_directmap` (`:658`, used only by `alloc_boot_pages` at `page_alloc.c:619,628`), `xen/arch/x86/mm.c:get_upper_mfn_bound` (`:6605`, already accounts for `mem_hotplug`), `xen/arch/x86/domain_page.c:234` (already checks `!mem_hotplug`), and `xen/arch/x86/x86_64/mm.c:{alloc_hotadd_mfn,mem_hotadd_check,memory_add,transfer_pages_to_heap}`. No other call site of `xenheap_max_mfn()` exists in `r44`.

**Ratings:**
- `defect: high` — if triggered, `alloc_xenheap_pages()` can hand out xenheap virtual addresses in PML4 slots `>= 272` (`>= HYPERVISOR_VIRT_END`), which alias PV guest virtual address space under PV CR3 and cause Ring-0 `#PF` or arbitrary PV guest memory aliasing.
- `trigger under Qubes defaults: low` — requires dom0-privileged `XENPF_mem_hotadd` above 5 TiB on an ACPI SRAT hot-pluggable server that booted with `<= 5 TiB` RAM (unrealistic on typical Qubes OS hardware, unreachable by untrusted guests, and already fixed upstream in `dev-qubes` commit `f93ffa1309cd`).
- **Confidence:** `high` (directly visible in `r44`/`r43` source and confirmed by upstream fix `f93ffa1309cd`).

---

## Informational Notes (Non-Lead Observations)

- **Unchecked `reserve_e820_ram()` in `__start_xen()` (`setup.c:1650,1664-1668`):** `r44` ignores the return value of `reserve_e820_ram()` when reserving boot modules and the Xen image in `boot_e820`. Upstream hardened these calls to `panic()` in `dev-qubes` commit `b7c0ac4467` (*"x86/boot: Force error checking for reserve_e820_ram()"*, 2026-04-17). Not filed as a lead because failure can occur only from broken firmware/bootloader placement or an E820 map overflowing `E820MAX` (`1024`), neither of which is dom0- or guest-triggerable.
- **`setup_io_bitmap()` upper bound (`setup.c:2342`):** passes inclusive upper bound `0x10000` instead of `0xFFFF` (`MAX_IOPORTS - 1`) to `rangeset_report_ranges(d->arch.ioport_caps, 0, 0x10000, io_bitmap_cb, d)`. Harmless because all `ioports_permit_access()` callers (`dom0_build.c:496`, `domctl.c:241,703-704`) bound ranges strictly to `0..0xFFFF` and `d->arch.hvm.io_bitmap` is `HVM_IOBITMAP_SIZE = 3 * PAGE_SIZE` (`0x18000` bits).
