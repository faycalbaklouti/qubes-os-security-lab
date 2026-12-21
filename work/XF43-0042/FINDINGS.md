# Findings — Chunk X43-0042 (`xen/arch/x86/mm.c:5524-6779`, tree `r43`)

## LEAD X43-0042-01 | xen/arch/x86/mm.c:6311 | __set_fixmap() ignores map_pages_to_xen() failure on unpopulated fixmap slots

### Consequences
- Ring-0 hypervisor page fault / host crash when `msix_capability_init()` dereferences an unmapped fixmap virtual address (`shown`).

### Path from attacker to the line
1. Compromised PV64 stub domain invokes hypercall `HYPERVISOR_physdev_op(PHYSDEVOP_map_pirq, arg)` with `map.domid` set to its target HVM domain (e.g., `sys-net` or `sys-usb` with an assigned PCI device having MSI-X), `map.type = MAP_PIRQ_TYPE_MSI` (or `MAP_PIRQ_TYPE_MSI_SEG`), non-zero `map.table_base`, and `map.entry_nr`: `xen/arch/x86/physdev.c:165` (`do_physdev_op`) -> `xen/arch/x86/physdev.c:291-326` (`case PHYSDEVOP_map_pirq`).
2. `physdev_map_pirq()` (`xen/arch/x86/physdev.c:91`) checks `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`xen/arch/x86/physdev.c:108`), which succeeds in the dummy XSM policy (`xen/include/xsm/dummy.h:93-95`: `src->target == target`), then calls `allocate_and_map_msi_pirq()` (`xen/arch/x86/physdev.c:122`).
3. `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:2998`) calls `map_domain_pirq()` (`xen/arch/x86/irq.c:3042`).
4. `map_domain_pirq()` (`xen/arch/x86/irq.c:2163`) looks up `pdev = pci_get_pdev(d, msi->sbdf)` (`xen/arch/x86/irq.c:2240`) and calls `pci_enable_msi(pdev, msi, &msi_desc)` (`xen/arch/x86/irq.c:2244`).
5. `pci_enable_msi()` (`xen/arch/x86/msi.c:1203`) dispatches to `__pci_enable_msix()` (`xen/arch/x86/msi.c:1214`) because `msi->table_base != 0`.
6. `__pci_enable_msix()` (`xen/arch/x86/msi.c:1076`) checks `msi->entry_nr >= pdev->msix->nr_entries` (`xen/arch/x86/msi.c:1089`) and calls `msix_capability_init()` (`xen/arch/x86/msi.c:1107`).
7. `msix_capability_init()` (`xen/arch/x86/msi.c:886-887`) computes `entry_paddr = table_paddr + msi->entry_nr * PCI_MSIX_ENTRY_SIZE` and calls `msix_get_fixmap(msix, table_paddr, entry_paddr)` (`xen/arch/x86/msi.c:73`).
8. On first mapping of a table page (`msix->table_refcnt[nr_page]++ == 0`), `msix_get_fixmap()` allocates a slot `idx = msix_fixmap_alloc()` in `[FIX_MSIX_IO_RESERV_BASE, FIX_MSIX_IO_RESERV_END]` (`xen/arch/x86/msi.c:47-63,87`) and calls `set_fixmap_nocache(idx, entry_paddr)` (`xen/arch/x86/msi.c:93`).
9. `set_fixmap_nocache()` (`xen/arch/x86/include/asm/fixmap.h:82-83`) expands to `__set_fixmap(idx, entry_paddr >> PAGE_SHIFT, PAGE_HYPERVISOR_UCMINUS)` (`xen/arch/x86/mm.c:6307-6312`), which calls `map_pages_to_xen(__fix_to_virt(idx), _mfn(mfn), 1, flags)` (`xen/arch/x86/mm.c:6311`) and discards its `int` return value.
10. When `idx >= 512`, `__fix_to_virt(idx)` lies below the single statically linked L1 table `l1_fixmap` in `l2_fixmap` (`xen/arch/x86/boot/x86_64.S:139-149`), so `map_pages_to_xen()` (`xen/arch/x86/mm.c:5744-5748`) calls `virt_to_xen_l1e()` (`xen/arch/x86/mm.c:5405-5423`) -> `alloc_mapped_pagetable()` (`xen/arch/x86/mm.c:5314-5320`) -> `alloc_xen_pagetable()`. If allocation fails, `map_pages_to_xen()` returns `-ENOMEM`.
11. Because `__set_fixmap()` ignores `-ENOMEM`, `msix_get_fixmap()` stores `msix->table_idx[nr_page] = idx` (`xen/arch/x86/msi.c:94`) and returns `idx > 0`. `msix_capability_init()` then computes `base = fix_to_virt(idx) + (entry_paddr & (PAGE_SIZE - 1))` and immediately executes `writel(1, base + PCI_MSIX_ENTRY_VECTOR_CTRL_OFFSET)` (`xen/arch/x86/msi.c:904-907`), accessing an unmapped Xen virtual address and triggering a fatal ring-0 page fault.

### What the attacker controls and what goes wrong
The stub domain supplies `map.domid`, `map.bus`/`map.devfn` (must match a PCI device assigned to its target domain), `map.table_base` (non-zero selects MSI-X; physical address is read by Xen from hardware BARs), and `map.entry_nr` (bounded by hardware `pdev->msix->nr_entries`, selecting up to `MAX_MSIX_TABLE_PAGES` = 8 distinct table pages per device).

In `xen/arch/x86/mm.c:6307-6312`:
```c
void __set_fixmap(
    enum fixed_addresses idx, unsigned long mfn, unsigned long flags)
{
    BUG_ON(idx >= __end_of_fixed_addresses || idx <= FIX_RESERVED);
    map_pages_to_xen(__fix_to_virt(idx), _mfn(mfn), 1, flags);
}
```

In `xen/arch/x86/boot/x86_64.S:139-149`, only one L1 page table (`l1_fixmap`, covering `idx = 0..511`, i.e., `l2_table_offset(FIXADDR_TOP - 1)`) is pre-populated in `l2_fixmap`:
```asm
/* L2 mapping the fixmap.  Uses 1x 4k page. */
l2_fixmap:
        idx = 0
        .rept L2_PAGETABLE_ENTRIES
        .if idx == l2_table_offset(FIXADDR_TOP - 1)
        .quad sym_offs(l1_fixmap) + __PAGE_HYPERVISOR
        .else
        .quad 0
        .endif
        idx = idx + 1
        .endr
```

Under Qubes' `xen/.config` (`CONFIG_XHCI=y`, `CONFIG_XEN_GUEST=n`), `enum fixed_addresses` (`xen/arch/x86/include/asm/fixmap.h:37-71`) assigns:
- `FIX_RESERVED = 0`, `FIX_COM_BEGIN = 1`, `FIX_COM_END = 2`, `FIX_EHCI_DBGP = 3`
- `FIX_XHCI_BEGIN = 4 .. FIX_XHCI_END = 259` (`MAX_XHCI_PAGES = 256`)
- `FIX_APIC_BASE = 260`, `FIX_IO_APIC_BASE_0..END = 261..388` (`MAX_IO_APICS = 128`)
- `FIX_ACPI_BEGIN..END = 389..452` (`NUM_FIXMAP_ACPI_PAGES = 64`)
- `FIX_HPET_BASE = 453`, `FIX_TBOOT_SHARED_BASE = 454`
- `FIX_MSIX_IO_RESERV_BASE = 455 .. FIX_MSIX_IO_RESERV_END = 966` (`FIX_MSIX_MAX_PAGES = 512`)

Thus 455 of the 512 MSI-X fixmap slots (`idx = 512..966`, i.e., `msix_fixmap_pages` bits `57..511`) reside in `l2_fixmap[l2_table_offset(FIXADDR_TOP - 1) - 1]`, which starts as zero. On the first call to `__set_fixmap()` targeting that L2 slot (provided boot-time `FIX_APEI_RANGE_BASE..END = 968..1031` did not already populate the same L2 slot), `map_pages_to_xen()` must allocate an L1 table via `virt_to_xen_l1e()` -> `alloc_xen_pagetable()`. If that allocation returns `INVALID_MFN`, `map_pages_to_xen()` returns `-ENOMEM`, `__set_fixmap()` drops the error, `msix_get_fixmap()` (`xen/arch/x86/msi.c:84-101`) records `msix->table_idx[nr_page] = idx` and returns `idx > 0`, and `msix_capability_init()` (`xen/arch/x86/msi.c:904-907`) dereferences `fix_to_virt(idx)`:
```c
        base = fix_to_virt(idx) + (entry_paddr & (PAGE_SIZE - 1));

        /* Mask interrupt here */
        writel(1, base + PCI_MSIX_ENTRY_VECTOR_CTRL_OFFSET);
```
Because the L2 entry is still non-present, this write faults in Xen ring 0 and crashes the host.

### Preconditions under Qubes defaults
- Domain type: a compromised PV64 stub domain attached to an HVM domain with at least one passed-through PCI device supporting MSI-X (`sys-net`, `sys-usb`, or another PCI driver qube).
- Config / XSM: `CONFIG_XHCI=y` (default in Qubes `qubes-vmm-xen/config:120`), `CONFIG_XSM` disabled (default in `qubes-vmm-xen/config:83`, so `XSM_DM_PRIV` grants the stub domain `PHYSDEVOP_map_pirq` on its target domain).
- Heavy additional preconditions required to hit the fault:
  1. Boot-time APEI IO mapping (`apei_range_map` using `FIX_APEI_RANGE_BASE..END = 968..1031`) must not have already populated `l2_fixmap[l2_table_offset(FIXADDR_TOP - 1) - 1]` (hardware/firmware dependent; could not establish across all Qubes hardware).
  2. At least 57 MSI-X table pages (`msix_fixmap_pages` bits `0..56`, corresponding to `idx = 455..511`) must already be simultaneously mapped host-wide so `msix_fixmap_alloc()` hands out `idx >= 512`. Each PCI device has at most `MAX_MSIX_TABLE_PAGES` = 8 table pages (and typical desktop/laptop NICs/USB controllers use 1 page), so reaching 57 simultaneous pages requires many MSI-X devices active at once.
  3. Xen's page-table allocator (`alloc_xen_pagetable()`, backed by Xen domheap) must return `INVALID_MFN` (host memory exhaustion) on the exact first touch of `l2_fixmap[l2_table_offset(FIXADDR_TOP - 1) - 1]`. Once that single L1 page is allocated once, `clear_fixmap()` does not free it (`map_pages_to_xen(..., 0, 0)` only clears the L1 entry), so subsequent calls cannot fail there.
  4. Could not establish whether any non-privileged guest can reliably exhaust Xen domheap pages needed by `alloc_xen_pagetable()` on a Qubes host without dom0 involvement.

### Decisive observation for a lab test
In a Xen build with `CONFIG_XHCI=y` where `l2_fixmap[l2_table_offset(FIXADDR_TOP - 1) - 1]` is zero (no APEI IO range mapped), inject a single failure in `alloc_xen_pagetable()` (or exhaust free pages) when `msix_get_fixmap()` allocates `idx = 512` (`FIX_MSIX_IO_RESERV_BASE + 57`) during `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MSI)`: observe `map_pages_to_xen()` returning `-ENOMEM`, `__set_fixmap()` returning silently without mapping `fix_to_virt(512)`, and Xen immediately panicking with a fatal page fault (`#PF` at `fix_to_virt(512) + offset`) on the `writel()` in `msix_capability_init()`. After a fix (either statically pre-populating all L1 tables covering `FIXADDR_START..FIXADDR_TOP` or propagating errors from `__set_fixmap()` through `msix_get_fixmap()`), `PHYSDEVOP_map_pirq` either succeeds using the pre-populated L1 table or cleanly returns `-ENOMEM` to the caller with no hypervisor crash and no leaked `msix->table_refcnt` / `msix_fixmap_pages` slot.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD): `git log -L :__set_fixmap:xen/arch/x86/mm.c` shows the last change was `ac661ada11` ("x86: provide executable fixmap facility"); `HEAD:xen/arch/x86/mm.c:6176-6181` still has the identical code discarding `map_pages_to_xen()`'s return value (not fixed upstream).
- `xsa-history.tsv`: no XSA recorded for `xen/arch/x86/mm.c` (`-`).
- Tracker grep (`/srv/qubes-lab/tracker`): **duplicate of r44 finding `X44-0115-01`** in `/srv/qubes-lab/tracker/work/XF44-0115/SUMMARY.md` (and verified in `/srv/qubes-lab/tracker/work/XV-013/VERIFY.md`), which identified the exact same unchecked `map_pages_to_xen()` return in `__set_fixmap()` on the r44 tree.

### Comparison with r44
Identical in `r44`:
- `trees/r44/xen/arch/x86/mm.c:6217-6222`: `__set_fixmap()` is byte-for-byte identical and discards `map_pages_to_xen()`'s return value.
- `trees/r44/xen/arch/x86/include/asm/fixmap.h:37-71`: identical enum layout (`FIX_MSIX_IO_RESERV_BASE = 455 .. FIX_MSIX_IO_RESERV_END = 966` under `CONFIG_XHCI=y`, `CONFIG_XEN_GUEST=n`).
- `trees/r44/xen/arch/x86/boot/x86_64.S:161-171`: `l2_fixmap` still statically maps only the single `l1_fixmap` page (`idx = 0..511`).

### Variants checked
- `xenidx.py similar r43:xen/arch/x86/mm.c:__set_fixmap -k 15`:
  - `__set_fixmap_x` (`xen/arch/x86/mm.c:6314-6319`): also ignores `map_pages_to_xen()` return value, but `l1_fixmap_x` statically covers all `enum fixed_addresses_x` entries (`__end_of_fixed_addresses_x <= 2 < 512`), and it has zero callers under Qubes (`CONFIG_HYPERV_GUEST=n`). Not affected.
  - `msix_get_fixmap` (`xen/arch/x86/msi.c:73-102`) / `msix_put_fixmap` (`xen/arch/x86/msi.c:104-126`): `msix_get_fixmap` is the runtime caller of this defect; `msix_put_fixmap` calls `clear_fixmap(idx)` (`flags = 0`, 1 page), which only clears an already-present L1 entry and never allocates a page table.
  - `apei_range_map` (`xen/drivers/acpi/apei/apei-io.c:78-97`): calls `set_fixmap_nocache(FIX_APEI_RANGE_BASE + cur_nr, ...)` for `idx = 968..1031` (also outside static `l1_fixmap`), ignoring errors; however, `apei_range_map` is `__init` (boot-only, unreachable by guests).
  - `efi_unmap_mpf` (`xen/arch/x86/mpparse.c:579-583`): calls `clear_fixmap(FIX_EFI_MPF)` at boot only.
- `xenidx.py query --tree r43 "map_pages_to_xen return value ignored when mapping fixmap or xen pages" -k 15`:
  - `dbc_sys_map_xhc` (`xen/drivers/char/xhci-dbc.c:267-287`): calls `set_fixmap_nocache(i, phys)` for `FIX_XHCI_BEGIN..FIX_XHCI_END` (`4..259`), which are all inside static `l1_fixmap` (`< 512`), and boot-only. Not affected.
  - `destroy_xen_mappings` (`xen/arch/x86/mm.c:6231-6234`): propagates `modify_xen_mappings()` return value (`return modify_xen_mappings(...)`), and unreachable post-boot/dom0.
  - `memguard_guard_stack` / `memguard_unguard_stack` (`xen/arch/x86/mm.c:6599-6625`): also ignore `map_pages_to_xen()` return value (when splitting directmap superpages for per-CPU stack guards), but are reachable only at boot or dom0 CPU hotplug (`smpboot.c:1030,1048`), not by any untrusted domain.
  - `vunmap` (`xen/common/vmap.c:263-274`): ignores `map_pages_to_xen(addr, INVALID_MFN, pages, _PAGE_NONE)` return value, which does not allocate page tables unless splitting a coalesced 2 MiB VMAP superpage partway through (impossible for separate allocations because `vm_alloc` leaves a 1-page guard gap between allocations, and a single `>= 2 MiB` allocation unmaps the entire aligned 2 MiB superpage in one L2E write).

### Optional features, modes, and parameters
- `CONFIG_XHCI`: Qubes default is `y` (`qubes-vmm-xen/config:120` and `trees/r43/xen/.config:120`); guest cannot change it. Setting `CONFIG_XHCI=y` consumes 256 fixmap slots (`MAX_XHCI_PAGES`), shifting `FIX_MSIX_IO_RESERV_BASE` to `455` so `idx = 512..966` spill past `l1_fixmap`.
- `CONFIG_XEN_GUEST`: Qubes default is not set (`trees/r43/xen/.config`); guest cannot change it.
- `CONFIG_XSM`: Qubes default is not set (`qubes-vmm-xen/config:83` and `trees/r43/xen/.config`); guest cannot change it. Dummy policy (`xen/include/xsm/dummy.h:93-95`) permits `XSM_DM_PRIV` for a stub domain targeting its HVM domain.
- `msi` Xen command-line option (`use_msi = -1` in `xen/arch/x86/msi.c:38-39`): enabled by default unless `msi=0` is passed on Xen cmdline; guest cannot change it.
- HVM + Linux PV64 stub domain for PCI-assigned qubes: Qubes default is `virt_mode = "hvm"` when PCI devices are assigned (`qubes-core-admin/qubes/vm/qubesvm.py:261-263`) with `linux-stubdom` enabled by default (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change it.
- Boot-time APEI IO range (`FIX_APEI_RANGE_BASE = 968..1031`): depends on host ACPI firmware tables (whether ERST/EINJ/HEST maps IO ranges at boot); Qubes default is `unknown` (hardware-dependent); guest cannot change it.

### Ratings
- `defect: medium` — `__set_fixmap()` has a real, clear error-handling bug: it discards `-ENOMEM` from `map_pages_to_xen()` even though fixmap slots `idx >= 512` (455 of 512 MSI-X fixmap slots under `CONFIG_XHCI=y`) lack a statically allocated L1 page table and therefore can fail at runtime, causing an immediate ring-0 hypervisor page fault in `msix_capability_init()`.
- `trigger under Qubes defaults: low` — Reaching the fault from a compromised stub domain requires three unlikely conditions simultaneously: (1) firmware did not map an APEI IO range into the same L2 slot at boot, (2) at least 57 MSI-X table pages are simultaneously mapped across host PCI devices so `msix_fixmap_alloc()` hands out `idx >= 512` (typical Qubes machines have far fewer PCI devices/MSI-X pages), and (3) host-wide `alloc_xen_pagetable()` OOM occurs on the exact first allocation of that single L1 table page.
