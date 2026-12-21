# Findings — X44-0115 (`xen/arch/x86/mm.c:5851-6701`, tree `r44`)

## LEAD X44-0115-01 | xen/arch/x86/mm.c:6221 | `__set_fixmap()` discards `map_pages_to_xen()` `-ENOMEM` on runtime L1 allocation for `idx >= 512`, leaving an unmapped MSI-X fixmap slot dereferenced by `msix_capability_init()`

### Attacker path to the line
1. Compromised PV64 stub domain (`current->domain->target == d`, e.g. `sys-net-dm` or `sys-usb-dm` for an HVM driver domain with PCI MSI-X passthrough) issues `HYPERVISOR_physdev_op(PHYSDEVOP_map_pirq, arg)` with `map.type = MAP_PIRQ_TYPE_MSI` (or `MAP_PIRQ_TYPE_MSI_SEG`), `map.domid = d->domain_id`, `map.table_base != 0`, and `map.entry_nr` selecting an unmapped MSI-X table page -> `do_physdev_op()` (`xen/arch/x86/physdev.c:317-352`).
2. `physdev_map_pirq()` (`xen/arch/x86/physdev.c:95-128`): passes `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`physdev.c:112`, allowed for `current->domain->target == d` under dummy XSM) and calls `allocate_and_map_msi_pirq()` (`physdev.c:126`).
3. `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:3020-3064`) -> `map_domain_pirq()` (`xen/arch/x86/irq.c:2264`) -> `pci_enable_msi()` (`xen/arch/x86/msi.c:1186-1197`) -> `__pci_enable_msix()` (`xen/arch/x86/msi.c:1057-1088`) -> `msix_capability_init()` (`xen/arch/x86/msi.c:751-888`).
4. `msix_capability_init()` (`xen/arch/x86/msi.c:868`) calls `msix_get_fixmap(msix, table_paddr, entry_paddr)` (`xen/arch/x86/msi.c:76-105`), which allocates a slot `idx` from `msix_fixmap_alloc()` (`msi.c:90`, returning `FIX_MSIX_IO_RESERV_BASE + i` in `[455, 966]`) and invokes `set_fixmap_nocache(idx, entry_paddr)` (`msi.c:96`, macro at `xen/arch/x86/include/asm/fixmap.h:82-83`).
5. `__set_fixmap(idx, entry_paddr >> PAGE_SHIFT, PAGE_HYPERVISOR_UCMINUS)` (`xen/arch/x86/mm.c:6217-6222`) calls `map_pages_to_xen(__fix_to_virt(idx), _mfn(mfn), 1, flags)` (`mm.c:6221`).
6. For any `idx >= 512` (which covers `FIX_MSIX_IO_RESERV_BASE + 57` through `FIX_MSIX_IO_RESERV_END`, i.e., 455 of the 512 MSI-X fixmap slots under Qubes's `CONFIG_XHCI=y`), `l2_fixmap` does not statically populate that L2 entry (`xen/arch/x86/boot/x86_64.S:161-171`), so `map_pages_to_xen()` (`xen/arch/x86/mm.c:5660-5665`) calls `virt_to_xen_l1e(virt)` (`xen/arch/x86/mm.c:5322-5358`) -> `alloc_mapped_pagetable(&l1mfn)` (`mm.c:5334`) -> `alloc_xen_pagetable()`.

### What the attacker controls and what goes wrong
The stub domain triggers MSI-X table page mapping for its target domain's assigned PCI device(s) and selects `msi->entry_nr` (bounded by `pdev->msix->nr_entries`, up to 8 table pages per device via `MAX_MSIX_TABLE_PAGES`). It does not control `idx` directly (`msix_fixmap_alloc()` assigns the lowest free bit in `msix_fixmap_pages`) and does not control `table_paddr` (`msi.c:803-804` restricts BAR/table initialization to the hardware domain).

In `xen/arch/x86/mm.c:6217-6222`:
```c
void __set_fixmap(
    enum fixed_addresses idx, unsigned long mfn, unsigned long flags)
{
    BUG_ON(idx >= __end_of_fixed_addresses || idx <= FIX_RESERVED);
    map_pages_to_xen(__fix_to_virt(idx), _mfn(mfn), 1, flags);
}
```
And in `xen/arch/x86/boot/x86_64.S:161-171`:
```asm
/* L2 mapping the fixmap.  Uses 1x 4k page. */
DATA_LOCAL(l2_fixmap, PAGE_SIZE)
        idx = 0
        .rept L2_PAGETABLE_ENTRIES
        .if idx == l2_table_offset(FIXADDR_TOP - 1)
        .quad sym_offs(l1_fixmap) + __PAGE_HYPERVISOR
        .else
        .quad 0
        .endif
        idx = idx + 1
        .endr
END(l2_fixmap)
```
Under Qubes `xen/.config` (`CONFIG_XHCI=y`, `CONFIG_XEN_GUEST=n`), `enum fixed_addresses` (`xen/arch/x86/include/asm/fixmap.h:37-71`) assigns:
- `FIX_RESERVED = 0`, `FIX_COM_BEGIN = 1`, `FIX_COM_END = 2`, `FIX_EHCI_DBGP = 3`
- `FIX_XHCI_BEGIN = 4` .. `FIX_XHCI_END = 259` (`MAX_XHCI_PAGES = 256`)
- `FIX_APIC_BASE = 260`, `FIX_IO_APIC_BASE_0 = 261` .. `388` (`MAX_IO_APICS = 128`)
- `FIX_ACPI_BEGIN = 389` .. `452` (`NUM_FIXMAP_ACPI_PAGES = 64`), `FIX_HPET_BASE = 453`, `FIX_TBOOT_SHARED_BASE = 454`
- `FIX_MSIX_IO_RESERV_BASE = 455` .. `FIX_MSIX_IO_RESERV_END = 966` (`FIX_MSIX_MAX_PAGES = 512`)
- `FIX_TBOOT_MAP_ADDRESS = 967`, `FIX_APEI_RANGE_BASE = 968` .. `1031`, `FIX_EFI_MPF = 1032`, `__end_of_fixed_addresses = 1033`.

Because `VMAP_VIRT_END` is 1 GiB aligned (`xen/arch/x86/include/asm/config.h:167-168`) and `FIXADDR_TOP = VMAP_VIRT_END - PAGE_SIZE`, the static `l1_fixmap` at `l2_fixmap[511]` covers only indices `0..511`. Indices `512..1023` fall in `l2_fixmap[510]` (initially `0`). When the first mapping with `idx >= 512` executes and `alloc_xen_pagetable()` inside `virt_to_xen_l1e()` fails due to memory exhaustion, `map_pages_to_xen()` returns `-ENOMEM` without installing the L1 table or PTE.

Consequences:
1. `[shown]` `__set_fixmap()` (`xen/arch/x86/mm.c:6221`) returns `void` and discards the `-ENOMEM` return code from `map_pages_to_xen()`, leaving `__fix_to_virt(idx)` unmapped (`l2_fixmap[510]` still zero).
2. `[shown]` `msix_get_fixmap()` (`xen/arch/x86/msi.c:96-104`) treats `set_fixmap_nocache(idx, entry_paddr)` as infallible, stores `msix->table_idx[nr_page] = idx` with `msix->table_refcnt[nr_page] == 1`, and returns positive `idx`.
3. `[shown]` `msix_capability_init()` (`xen/arch/x86/msi.c:885-888`) immediately executes:
   ```c
   base = fix_to_virt(idx) + (entry_paddr & (PAGE_SIZE - 1));
   /* Mask interrupt here */
   writel(1, base + PCI_MSIX_ENTRY_VECTOR_CTRL_OFFSET);
   ```
   Dereferencing the unmapped virtual address `base` in hypervisor ring 0 causes a non-present Xen page fault and host crash (DoS).
4. `[shown]` Even if `msix_get_fixmap()` was reached via the `adj_access_idx` path (`msi.c:912,927`) without an immediate `writel`, `msix->table_idx[nr_page]` and `msix->adj_access_idx[]` retain an unmapped fixmap index whose later MMIO pass-through access or `clear_fixmap()` fails/faults.

### Preconditions under Qubes defaults and unknowns
- Domain type: PV64 stub domain (`XSM_DM_PRIV` for its HVM target domain with PCI passthrough, e.g., `sys-net-dm` / `sys-usb-dm`), or dom0.
- Config: default Qubes `xen/.config` (`CONFIG_XHCI=y`, `CONFIG_XSM=n`, `CONFIG_PV=y`, `CONFIG_HVM=y`).
- Trigger preconditions:
  1. At least 57 MSI-X table pages must already be simultaneously mapped across host PCI devices so that `msix_fixmap_alloc()` hands out bit `i >= 57` (`idx >= 512`), AND no earlier boot/runtime caller (such as APEI ERST/EINJ using `FIX_APEI_RANGE_BASE = 968..1031` or `tboot` using `FIX_TBOOT_MAP_ADDRESS = 967`) has already populated `l2_fixmap[510]`. Once `l2_fixmap[510]` is allocated once, `clear_fixmap()` uses `map_pages_to_xen(..., 0)` which never frees intermediate L1 tables, so the failure window closes permanently for that boot.
  2. Xen's domheap (`alloc_domheap_page(NULL, 0)`) must be exhausted at the exact moment `virt_to_xen_l1e()` attempts to allocate the L1 page table for `l2_fixmap[510]`.
- Unknowns: whether typical Qubes desktop/laptop hardware ever exceeds 56 concurrently mapped MSI-X table pages (a single device maps at most `MAX_MSIX_TABLE_PAGES = 8` pages, so reaching `idx = 512` requires either many MSI-X PCI functions or >= 8 devices each exposing > 1,792 MSI-X vectors) and whether an unprivileged stubdom can independently drive Xen's domheap to OOM without dom0 cooperation.

### Decisive observation for a lab test
On a Xen build with `CONFIG_XHCI=y`, with `l2_fixmap[510]` still unpopulated, inject a one-shot failure into `alloc_xen_pagetable()` (or exhaust domheap) on the call where `msix_get_fixmap()` allocates `idx == 512` (`FIX_MSIX_IO_RESERV_BASE + 57`). Observe:
- Before fix: `map_pages_to_xen()` returns `-ENOMEM`, `__set_fixmap()` discards it, `msix_get_fixmap()` returns `512`, and Xen immediately panics with a fatal ring-0 page fault at `msix_capability_init()` (`writel` to `fix_to_virt(512) + ...`).
- After fix (either pre-populating fixmap L1 page tables at boot or having `__set_fixmap()` propagate `int` errors to `msix_get_fixmap()`, which rolls back `table_refcnt` and `msix_fixmap_free` and returns `-ENOMEM`): `PHYSDEVOP_map_pirq` cleanly returns `-ENOMEM` (or succeeds if pre-populated) with no Xen page fault and no leaked `msix_fixmap_pages` bit or `table_refcnt`.

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (4.23-unstable): `xen/arch/x86/mm.c:6176-6181` contains the identical `void __set_fixmap(...)` discarding `map_pages_to_xen()`'s return value. `git log -L 6176,+6:xen/arch/x86/mm.c` shows the last edit was `ac661ada11` ("x86: provide executable fixmap facility"), which added `|| idx <= FIX_RESERVED` to the `BUG_ON` and did not check `map_pages_to_xen()`. Not fixed upstream.
- `xsa-history.tsv`: no entries for `xen/arch/x86/mm.c` (`-`).
- Tracker grep (`/srv/qubes-lab/tracker` on `aws`): no advisory, finding, or issue for `__set_fixmap` / `msix_get_fixmap` / `set_fixmap_nocache`. `work/EXP-U39/covered-clean.md:19` reviewed `msix_get_fixmap` and marked it clean without noting that `__set_fixmap()` drops `-ENOMEM` for `idx >= 512`.

### Comparison with r43
`r43` has the exact same code:
- `/srv/lanes/xenwave/trees/r43/xen/arch/x86/mm.c:6307-6312` (`void __set_fixmap(...)` discarding `map_pages_to_xen()`)
- `/srv/lanes/xenwave/trees/r43/xen/arch/x86/include/asm/fixmap.h:37-71` (same `enum fixed_addresses` layout with `CONFIG_XHCI=y`, placing `FIX_MSIX_IO_RESERV_BASE = 455` and `FIX_MSIX_IO_RESERV_END = 966`)
- `/srv/lanes/xenwave/trees/r43/xen/arch/x86/msi.c:75-102` (`msix_get_fixmap()` calling `set_fixmap_nocache(idx, entry_paddr)` and returning `idx`).

### Variants checked
Ran `xenidx.py similar r44:xen/arch/x86/mm.c:__set_fixmap -k 15` and `xenidx.py query --tree r44 "set_fixmap map_pages_to_xen unchecked return value ENOMEM" -k 15`, plus direct grep of all `map_pages_to_xen(` calls in `xen/arch/x86/` and `set_fixmap` on other architectures:
- `xen/arch/x86/mm.c:6224-6229` (`__set_fixmap_x`): identical unchecked `map_pages_to_xen()` call, but has zero compiled callers under Qubes (`CONFIG_HYPERV_GUEST=n`) and its enum only has 1-2 entries (all within static `l1_fixmap_x`).
- `xen/arch/x86/mm.c:6511-6544` (`memguard_guard_stack`, `memguard_unguard_stack`): also ignore `map_pages_to_xen()` return values (`mm.c:6528,6535,6540,6543`) when shattering directmap superpages for CPU stacks; reachable only during boot or dom0 CPU hotplug, not by untrusted domains.
- `xen/drivers/acpi/apei/apei-io.c:78-97` (`apei_range_map`): calls `set_fixmap_nocache(FIX_APEI_RANGE_BASE + cur_nr, ...)` for `idx = 968..1031` (`l2_fixmap[510]`); `__init` boot-only.
- `xen/drivers/char/xhci-dbc.c:267-287` (`dbc_sys_map_xhc`): calls `set_fixmap_nocache(i, phys)` for `FIX_XHCI_BEGIN..FIX_XHCI_END` (`4..259`, all `< 512` inside static `l1_fixmap`, and boot-only).
- `xen/arch/x86/mpparse.c:720` (`efi_check_config`): calls `__set_fixmap(FIX_EFI_MPF, ...)` for `idx = 1032` (`l2_fixmap[509]`); `__init` boot-only.
- `xen/arch/arm/mmu/pt.c:192-198` and `xen/arch/riscv/pt.c:540-544` (`set_fixmap`): both check `map_pages_to_xen(...) != 0` with `BUG_ON` / `BUG()`, whereas x86 ignores the return value silently.

### Optional features, modes, and parameters
- `CONFIG_XHCI`: enabled (`CONFIG_XHCI=y`) in Qubes `qubes-vmm-xen/config:120` (and `/srv/lanes/xenwave/trees/r44/xen/.config`); guest cannot change it. Note that even if `CONFIG_XHCI` were off, `FIX_MSIX_IO_RESERV_BASE` would be `199` and `FIX_MSIX_IO_RESERV_END` would be `710`, still crossing `512` (199 slots in `l2_fixmap[510]`).
- `CONFIG_XSM`: disabled (`# CONFIG_XSM is not set`) in Qubes `qubes-vmm-xen/config:83`, so Xen uses the dummy XSM policy (`xen/include/xsm/dummy.h:449-454`), where `XSM_DM_PRIV` allows a stub domain to call `PHYSDEVOP_map_pirq` on its target domain; guest cannot change it.
- HVM mode + PV64 Linux stub domain for PCI passthrough qubes (`sys-net`, `sys-usb`): enabled by default in Qubes (`qubes-core-admin/qubes/vm/qubesvm.py:261-263` sets `_default_virt_mode` to `"hvm"` whenever PCI devices are assigned, and `qubes-core-admin/templates/libvirt/xen.xml:187` runs HVM qubes with a stub domain); guest cannot change it.
- Hardware / runtime parameter (>= 57 simultaneously mapped MSI-X table pages across host devices + domheap exhaustion): depends on host PCI hardware topology and host memory state; a guest cannot add physical PCI devices.

### Ratings
- `defect: medium` — `__set_fixmap()` (`xen/arch/x86/mm.c:6221`) unconditionally discards the `-ENOMEM` return code of `map_pages_to_xen()` even though 521 of the 1,032 valid x86 fixmap indices (`idx = 512..1032`, including 455 of the 512 runtime-allocated `FIX_MSIX_IO_RESERV_*` slots) are not statically backed by `l1_fixmap` and require dynamic page-table allocation; failure leaves the VA unmapped and causes an immediate ring-0 page fault in `msix_capability_init()`.
- `trigger under Qubes defaults: low` — although a PV64 stub domain with PCI passthrough reaches `__set_fixmap()` via `PHYSDEVOP_map_pirq`, hitting `idx >= 512` requires >= 57 concurrently mapped MSI-X table pages across host PCI devices (at most 8 pages per device), `l2_fixmap[510]` must not already have been populated earlier in boot, and Xen's domheap must simultaneously fail a single order-0 page allocation.
