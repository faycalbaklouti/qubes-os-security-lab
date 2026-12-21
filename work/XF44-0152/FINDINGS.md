# Findings — X44-0152 (`xen/drivers/passthrough/amd/iommu_acpi.c`)

## Reachability Note Check (`scope.tsv`)

`scope.tsv` classifies `xen/drivers/passthrough/amd/iommu_acpi.c` as class `G` with the note:
> PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device

That runtime reachability note is inaccurate for this file:
- `xen/drivers/passthrough/amd/Makefile:5` builds this file as `obj-bin-y += iommu_acpi.init.o`, and `xen/Rules.mk:133` compiles `*.init.o` with `-DINIT_SECTIONS_ONLY`, placing all 37 functions and file-scope data (`user_ivmds`, `nr_ivmd`) into `.init.*` sections freed at the end of Xen boot before dom0 or any guest runs.
- All four external functions (`amd_iommu_detect_acpi`, `amd_iommu_get_ivrs_dev_entries`, `amd_iommu_update_ivrs_mapping_acpi`, `amd_iommu_get_supported_ivhd_type`) are `__init` and called only during early boot from `__init` functions (`acpi_ivrs_init` in `pci_amd_iommu.c:288` and `amd_iommu_prepare` in `iommu_init.c:1392`); the three `custom_param()` handlers (`parse_ivrs_ioapic`, `parse_ivrs_hpet`, `parse_ivmd_param`) run only during early Xen boot command-line parsing.
- Consequently, no HVM/PVH qube, PV stub domain, or driver domain can directly invoke any function in `iommu_acpi.c` or supply inputs to it. The file belongs in class `BOOT` for direct reachability, though boot-time defects in how it populates `ivrs_mappings[]` and `unity_map` still govern runtime IOMMU enforcement for dom0 and passthrough driver domains (as in `X44-0152-01`).

---

## LEAD X44-0152-01 | xen/drivers/passthrough/amd/iommu_acpi.c:417 | parse_ivmd_block swaps ACPI_IVMD_READ and ACPI_IVMD_WRITE flags, inverting IOMMU/P2M unity-map permissions

### Path from attacker to the line

Boot-time setup path (populates `ivrs_mappings[bdf].unity_map`):
1. `xen/arch/x86/setup.c:2110` (`__start_xen`) -> `iommu_setup()` (`xen/drivers/passthrough/iommu.c:550`)
2. `xen/drivers/passthrough/iommu.c:562` -> `iommu_hardware_setup()` (`xen/drivers/passthrough/x86/iommu.c:93`)
3. `xen/drivers/passthrough/x86/iommu.c:135` -> `iommu_init_ops->setup()` = `iov_detect()` (`xen/drivers/passthrough/amd/pci_amd_iommu.c:306`)
4. `xen/drivers/passthrough/amd/pci_amd_iommu.c:318` -> `amd_iommu_init(false)` (`xen/drivers/passthrough/amd/iommu_init.c:1455`) -> `amd_iommu_prepare(false)` (`xen/drivers/passthrough/amd/iommu_init.c:1392`) (also reached earlier via `iov_supports_xt()` -> `amd_iommu_prepare(true)` at `xen/drivers/passthrough/amd/iommu_intr.c:660`)
5. `xen/drivers/passthrough/amd/iommu_init.c:1443` -> `amd_iommu_update_ivrs_mapping_acpi()` (`xen/drivers/passthrough/amd/iommu_acpi.c:1299`)
6. `xen/drivers/passthrough/amd/iommu_acpi.c:1301` -> `acpi_table_parse(ACPI_SIG_IVRS, parse_ivrs_table)` -> `parse_ivrs_table()` (`xen/drivers/passthrough/amd/iommu_acpi.c:1074`)
7. `xen/drivers/passthrough/amd/iommu_acpi.c:1108` -> `parse_ivmd_block()` (`xen/drivers/passthrough/amd/iommu_acpi.c:378`), specifically lines `415-419`
8. `xen/drivers/passthrough/amd/iommu_acpi.c:429,433,437,441` -> `register_range_for_{all_devices,device,iommu_devices}()` -> `reserve_unity_map_for_device()` (`xen/drivers/passthrough/amd/iommu_acpi.c:147`), storing `unity_map->read = ir` and `unity_map->write = iw` at lines `189-190`.

Runtime path where a driver domain (`sys-net`/`sys-usb`) receives the inverted IOMMU mapping:
1. Toolstack assigns a PCI device to the driver domain via `XEN_DOMCTL_assign_device` (`xen/drivers/passthrough/pci.c:1802,1842`) -> `assign_device()` (`xen/drivers/passthrough/pci.c:1633`)
2. `hd->platform_ops->assign_device` = `amd_iommu_assign_device()` (`xen/drivers/passthrough/amd/pci_amd_iommu.c:522,529`) -> `amd_iommu_reserve_domain_unity_map()` (`xen/drivers/passthrough/amd/iommu_map.c:649`)
3. `xen/drivers/passthrough/amd/iommu_map.c:660-668` converts `map->read` to `p2m_access_r` and `map->write` to `p2m_access_w` and calls `iommu_identity_mapping()` (`xen/drivers/passthrough/x86/iommu.c:224`) -> `set_identity_p2m_entry()` (`xen/arch/x86/mm/physmap.c:67`) -> `p2m_add_identity_entry()` (`xen/arch/x86/mm/p2m.c:1245`) for HVM/PVH domains (or `iommu_legacy_map(..., p2m_access_to_iommu_flags(p2ma))` at `physmap.c:74-76` for PV dom0).
4. `p2m_access_to_iommu_flags()` (`xen/arch/x86/include/asm/p2m.h:976-998`) maps `p2m_access_r -> IOMMUF_readable` and `p2m_access_w -> IOMMUF_writable`, which `amd_iommu_map_page()` (`xen/drivers/passthrough/amd/iommu_map.c:448-450`) writes into AMD IOMMU PTE fields `pte.iw` and `pte.ir` (`xen/drivers/passthrough/amd/iommu-defs.h:464-465`).
5. At runtime, the compromised driver domain initiates DMA from its assigned PCI device against the unity-mapped host physical address range.

### What the attacker controls and what goes wrong

The attacker does not control the ACPI IVRS table (firmware provides it at boot). A driver domain (`sys-net` or `sys-usb`) controls DMA requests issued by its passed-through PCI device.

In `xen/include/acpi/actbl2.h:766-769`, the AMD IVMD flags match the AMD IOMMU specification (bit 1 = IR / I/O Read Permission, bit 2 = IW / I/O Write Permission):
```c
#define ACPI_IVMD_UNITY             (1)
#define ACPI_IVMD_READ              (1<<1)
#define ACPI_IVMD_WRITE             (1<<2)
#define ACPI_IVMD_EXCLUSION_RANGE   (1<<3)
```

In `xen/drivers/passthrough/amd/iommu_acpi.c:413-419`, `parse_ivmd_block()` assigns `ACPI_IVMD_READ` to `iw` (write) and `ACPI_IVMD_WRITE` to `ir` (read):
```c
    if ( ivmd_block->header.flags & ACPI_IVMD_EXCLUSION_RANGE )
        exclusion = true;
    else if ( ivmd_block->header.flags & ACPI_IVMD_UNITY )
    {
        iw = ivmd_block->header.flags & ACPI_IVMD_READ;
        ir = ivmd_block->header.flags & ACPI_IVMD_WRITE;
    }
```

Downstream in `reserve_unity_map_for_device()` (`xen/drivers/passthrough/amd/iommu_acpi.c:189-190`):
```c
    unity_map->read = ir;
    unity_map->write = iw;
```

And in `amd_iommu_reserve_domain_unity_map()` (`xen/drivers/passthrough/amd/iommu_map.c:660-668`):
```c
        p2m_access_t p2ma = p2m_access_n;

        if ( map->read )
            p2ma |= p2m_access_r;
        if ( map->write )
            p2ma |= p2m_access_w;

        rc = iommu_identity_mapping(d, p2ma, map->addr,
                                    map->addr + map->length - 1, flag);
```

Consequences:
- **Unauthorized DMA write to firmware-declared read-only IVMD memory (`shown`)**: When firmware declares an IVMD unity mapping with `ACPI_IVMD_UNITY | ACPI_IVMD_READ` (without `ACPI_IVMD_WRITE`), Xen sets `unity_map->read = false` and `unity_map->write = true`, installing `p2m_access_w` -> `IOMMUF_writable` (`pte.iw = 1, pte.ir = 0`) in the AMD IOMMU page table. A driver domain assigned a covered device (or any device if `ACPI_IVRS_TYPE_MEMORY_ALL` or `ACPI_IVRS_TYPE_MEMORY_IOMMU`) can issue DMA writes to reserved host/firmware memory that firmware marked read-only, while legitimate DMA reads fault.
- **Unauthorized DMA read from firmware-declared write-only IVMD memory (`shown`)**: When firmware declares an IVMD unity mapping with `ACPI_IVMD_UNITY | ACPI_IVMD_WRITE` (without `ACPI_IVMD_READ`), Xen sets `unity_map->read = true` and `unity_map->write = false`, installing `p2m_access_r` -> `IOMMUF_readable` (`pte.ir = 1, pte.iw = 0`). A driver domain assigned a covered device can issue DMA reads from a write-only reserved host physical region, leaking its contents, while legitimate DMA writes fault.
- **Host/firmware data corruption or information disclosure across domains sharing a global/IOMMU IVMD (`inferred`)**: If firmware uses a read-only or write-only `MEMORY_ALL` / `MEMORY_IOMMU` unity region containing platform or shared firmware data, a compromised driver domain's DMA write/read crosses the domain/platform isolation boundary.
- Note: IVMD entries with both `ACPI_IVMD_READ | ACPI_IVMD_WRITE` (including Xen's own `ivmd=` cmdline entries and `add_one_extra_ivmd()`) and `ACPI_IVMD_EXCLUSION_RANGE` entries are unaffected.

### Preconditions under Qubes defaults

- Host uses AMD CPU/platform with AMD-Vi IOMMU enabled (default `iommu_enable = 1` in `xen/drivers/passthrough/iommu.c:32`).
- Platform firmware provides an ACPI IVRS table containing an IVMD block (`0x20`..`0x23`) with `ACPI_IVMD_UNITY` set, `ACPI_IVMD_EXCLUSION_RANGE` clear, and asymmetric permission bits (either `ACPI_IVMD_READ` only or `ACPI_IVMD_WRITE` only).
- A PCI device covered by that IVMD block is assigned to a driver domain (`sys-net`, `sys-usb`, or another HVM qube with PCI passthrough); XSM is off (`# CONFIG_XSM is not set` in `xen/.config`).
- **Could not establish**: How many real-world AMD laptops/desktops running Qubes OS have BIOS/UEFI IVRS tables with read-only or write-only (asymmetric) IVMD unity blocks rather than read-write (`IR|IW`) or exclusion-range blocks.

### Decisive observation for a lab test

Boot Xen r44 (4.22.0-1) or r43 (4.19.6-9) on an AMD-Vi host or nested/emulated AMD-Vi environment with an ACPI IVRS table containing a read-only IVMD unity block (`flags = 0x03`, i.e., `ACPI_IVMD_UNITY | ACPI_IVMD_READ`) covering a test reserved page and a passed-through device. Inspect the domain's AMD IOMMU page table via Xen debug key (`xl debug-keys M`, calling `amd_dump_page_table_level()` in `xen/drivers/passthrough/amd/pci_amd_iommu.c:744-748`):
- Before fix: the PTE for the IVMD page prints `-w` (`pde->ir == 0, pde->iw == 1`) instead of `r-`.
- After fix (upstream commit `db85cf0d08`): the PTE prints `r-` (`pde->ir == 1, pde->iw == 0`).

### Duplicate search

- **Newest upstream Xen (`/srv/qubes-lab/repos/xen`, QubesOS/xen `dev-qubes`, 4.23-unstable)**: **Fixed upstream** after Xen 4.22.0 in commit `db85cf0d08a318444b4c28a0fc5fcb125e679a11` (2026-10-20, Stefano Stabellini, `"xen/amd/iommu: Don't swap the IVMD read and write permissions"`, `Fixes: e941abd7cab1 ("ACPI: eliminate duplicate IVRS definitions")`), which changes lines 417-418 to `iw = ivmd_block->header.flags & ACPI_IVMD_WRITE; ir = ivmd_block->header.flags & ACPI_IVMD_READ;`. Neither `r44` (`RELEASE-4.22.0` + `qubes-vmm-xen main`) nor `r43` (`RELEASE-4.19.6` + `qubes-vmm-xen release4.3`) has this commit backported.
- **`xsa-history.tsv`**: `xen/drivers/passthrough/amd/iommu_acpi.c` lists `XSA-36` and `XSA-378`. XSA-378 commit `8ea80530cd` touched lines 413-419 directly without noticing the pre-existing `ACPI_IVMD_READ`/`ACPI_IVMD_WRITE` swap introduced in `e941abd7cab1` (2011).
- **Tracker grep (`/srv/qubes-lab/tracker`)**: Grep for `parse_ivmd_block`, `ACPI_IVMD_READ`, `db85cf0d08`, and `iommu_acpi` returned only build logs and xenwave setup index files; no prior finding or advisory exists in the tracker.

### Comparison with `r43`

`r43` (`/srv/lanes/xenwave/trees/r43/xen/drivers/passthrough/amd/iommu_acpi.c:413-419`) has the **exact same vulnerable code**:
```c
    if ( ivmd_block->header.flags & ACPI_IVMD_EXCLUSION_RANGE )
        exclusion = true;
    else if ( ivmd_block->header.flags & ACPI_IVMD_UNITY )
    {
        iw = ivmd_block->header.flags & ACPI_IVMD_READ;
        ir = ivmd_block->header.flags & ACPI_IVMD_WRITE;
    }
```

### Variants

- `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_acpi.c:parse_ivmd_block -k 10`: returned `is_ivmd_block`, `parse_ivhd_block`, `parse_ivmd_device_{select,iommu,range}`, `parse_ivmd_param`, `add_one_extra_ivmd`, `parse_ivrs_table`, `is_ivhd_block`. Checked all hits: `parse_ivmd_param` (lines 1393-1394, 1413-1414) and `add_one_extra_ivmd` (line 1062) always set both `ACPI_IVMD_READ | ACPI_IVMD_WRITE`; no other function parses `ACPI_IVMD_READ` or `ACPI_IVMD_WRITE`.
- `xenidx.py query --tree r44 "parse ACPI IOMMU unity map read write permission flags" -k 10`: returned `p2m_get_iommu_flags` (`asm/p2m.h:1007`), `p2m_access_to_iommu_flags` (`asm/p2m.h:976`), `amd_iommu_reserve_domain_unity_map` (`iommu_map.c:649`), `parse_ivmd_device_iommu`, `amd_iommu_detect_one_acpi`, `register_range_for_iommu_devices`, `reserve_unity_map_for_device`, `amd_iommu_detect_acpi`, `get_iommu_capabilities`, `amd_iommu_assign_device`. Checked all hits plus VT-d `xen/drivers/passthrough/vtd/iommu.c`: `p2m_access_to_iommu_flags`, `amd_iommu_reserve_domain_unity_map`, `reserve_unity_map_for_device`, and `amd_iommu_map_page` all map read->IR and write->IW consistently; VT-d RMRRs have no R/W flag bits and are always mapped `p2m_access_rw` (`vtd/iommu.c:2341,2600,2901`). No other variant of the R/W swap exists.

### Optional features, modes, and Qubes defaults

- **AMD-Vi IOMMU (`iommu_enable`)**: Enabled by default (`bool __initdata iommu_enable = 1` in `xen/drivers/passthrough/iommu.c:32`). Guest cannot change it.
- **PCI passthrough RDM policy (`rdm.policy` / `XEN_DOMCTL_DEV_RDM_RELAXED`)**: `libxl__rdm_setdefault()` (`tools/libs/light/libxl_create.c:94-97`) defaults HVM `rdm.policy` to `LIBXL_RDM_RESERVE_POLICY_RELAXED`; `qubes-core-libvirt` patch `0007-libxl-plug-workaround-for-missing-pcidev-group-assig.patch` sets per-device `pcidev->rdm_policy = LIBXL_RDM_RESERVE_POLICY_RELAXED` when `nostrictreset` is enabled. Regardless of strict vs relaxed RDM policy, `amd_iommu_assign_device()` (`pci_amd_iommu.c:529`) calls `amd_iommu_reserve_domain_unity_map()` whenever a device's `unity_map` is non-NULL. Guest cannot change it.
- **Firmware ACPI IVMD flags**: Platform firmware dependent (cannot be changed by a guest); prevalence of asymmetric RO/WO IVMD entries on Qubes AMD hardware is `unknown`.

### Ratings

- `defect: high` — Unambiguous bug reversing read and write permission bits against the AMD IOMMU IVMD specification and `actbl2.h`, confirmed fixed upstream in Xen 4.23-unstable (`db85cf0d08`) while still present in Qubes r44 and r43.
- `trigger under Qubes defaults: low` — Requires an AMD host whose firmware ACPI IVRS table specifies a unity-mapped IVMD region with asymmetric permissions (RO-only or WO-only) covering a device passed through to a driver domain; guests cannot inject or modify ACPI IVRS entries, and symmetric RW IVMD entries are unaffected.

---

## LEAD X44-0152-02 | xen/drivers/passthrough/amd/iommu_acpi.c:1129 | parse_ivrs_table omits continue when idx == MAX_IO_APICS and !amd_iommu_perdev_intremap, causing OOB ioapic_sbdf[MAX_IO_APICS] read/write

### Path from attacker to the line

Boot-only path (no attacker reach from guest, stubdom, or driver domain):
1. `xen/arch/x86/setup.c:2110` (`__start_xen`) -> `iommu_setup()` (`xen/drivers/passthrough/iommu.c:550`) -> `iommu_hardware_setup()` (`xen/drivers/passthrough/x86/iommu.c:93,135`) -> `iov_detect()` (`xen/drivers/passthrough/amd/pci_amd_iommu.c:306,318`) -> `amd_iommu_init(false)` (`xen/drivers/passthrough/amd/iommu_init.c:1455`) -> `amd_iommu_prepare(false)` (`xen/drivers/passthrough/amd/iommu_init.c:1392`) (or via `iov_supports_xt()` at `xen/drivers/passthrough/amd/iommu_intr.c:660`)
2. `xen/drivers/passthrough/amd/iommu_init.c:1443` -> `amd_iommu_update_ivrs_mapping_acpi()` (`xen/drivers/passthrough/amd/iommu_acpi.c:1299`)
3. `xen/drivers/passthrough/amd/iommu_acpi.c:1301` -> `acpi_table_parse(ACPI_SIG_IVRS, parse_ivrs_table)` -> `parse_ivrs_table()` (`xen/drivers/passthrough/amd/iommu_acpi.c:1074`), specifically lines `1121-1154`.

### What the attacker controls and what goes wrong

No untrusted domain controls inputs to this path; it executes during early Xen boot using the firmware ACPI MADT/IVRS tables and the Xen boot command line.

`ioapic_sbdf` is declared with exactly `MAX_IO_APICS` elements (`xen/drivers/passthrough/amd/iommu.h:269`, `xen/drivers/passthrough/amd/iommu_intr.c:75`):
```c
struct ioapic_sbdf ioapic_sbdf[MAX_IO_APICS];
struct hpet_sbdf hpet_sbdf;
void *shared_intremap_table;
```

`ioapic_id_to_index()` (`xen/drivers/passthrough/amd/iommu_intr.c:97-109`) returns `MAX_IO_APICS` as a "not found" sentinel. In `parse_ivrs_table()` (`xen/drivers/passthrough/amd/iommu_acpi.c:1128-1153`):
```c
        idx = ioapic_id_to_index(IO_APIC_ID(apic));
        if ( idx == MAX_IO_APICS )
        {
            printk(XENLOG_ERR "IVHD Error: no information for IO-APIC %#x\n",
                   IO_APIC_ID(apic));
            if ( amd_iommu_perdev_intremap )
                return -ENXIO;
        }

        /* SB IO-APIC is always on this device in AMD systems. */
        if ( ioapic_sbdf[idx].sbdf.sbdf == PCI_SBDF(0, 0, 0x14, 0).sbdf )
            sb_ioapic = 1;

        if ( ioapic_sbdf[idx].pin_2_idx )
            continue;

        ioapic_sbdf[idx].pin_2_idx = xmalloc_array(
            u16, nr_ioapic_entries[apic]);
        if ( ioapic_sbdf[idx].pin_2_idx )
            memset(ioapic_sbdf[idx].pin_2_idx, -1,
                   nr_ioapic_entries[apic] * sizeof(*ioapic_sbdf->pin_2_idx));
```

When an active IO-APIC (`nr_ioapic_entries[apic] > 0`) is absent from the ACPI IVRS table (and not supplied via `ivrs_ioapic[...]`), `idx == MAX_IO_APICS`. If `amd_iommu_perdev_intremap` is `false` (via Xen boot command line `iommu=no-amd-iommu-perdev-intremap`), the `if ( idx == MAX_IO_APICS )` block does not `return` and is missing a `continue;`:
- **Out-of-bounds read past `ioapic_sbdf[MAX_IO_APICS]` (`shown`)**: Lines 1138 and 1141 read `ioapic_sbdf[MAX_IO_APICS].sbdf.sbdf` and `ioapic_sbdf[MAX_IO_APICS].pin_2_idx`, reading one struct element past the end of `ioapic_sbdf` in `.bss`.
- **Out-of-bounds write past `ioapic_sbdf[MAX_IO_APICS]` and memory leak (`shown`)**: If the out-of-bounds memory at `ioapic_sbdf[MAX_IO_APICS].pin_2_idx` is NULL (zero-initialized `.bss`), line 1144 allocates `xmalloc_array(u16, nr_ioapic_entries[apic])` and overwrites 8 bytes past the end of `ioapic_sbdf` in `.bss` (adjacent globals in `iommu_intr.c:75-78` include `hpet_sbdf`, `shared_intremap_table`, `shared_intremap_inuse`), corrupting hypervisor `.bss` state at boot.

### Preconditions under Qubes defaults

- Requires an AMD-Vi host with `iommu_intremap` enabled AND non-default Xen boot command line `iommu=no-amd-iommu-perdev-intremap` (setting `amd_iommu_perdev_intremap = false`).
- Requires a broken firmware ACPI IVRS table that omits an IO-APIC present in MADT with `nr_ioapic_entries[apic] > 0` (and no `ivrs_ioapic[...]` cmdline override for that ID).
- Under Qubes defaults, `amd_iommu_perdev_intremap` is `true` (`xen/drivers/passthrough/amd/iommu_init.c:38`), so line 1134 returns `-ENXIO` and lines 1138-1153 are not reached.
- Not reachable from any HVM/PVH qube, stub domain, or driver domain.

### Decisive observation for a lab test

Boot a Xen build (with UBSAN/KASAN or symbol inspection of `.bss` immediately following `ioapic_sbdf`) with `iommu=no-amd-iommu-perdev-intremap` on an AMD-Vi system or emulated IVRS table that omits one MADT IO-APIC:
- Before fix: Xen logs `IVHD Error: no information for IO-APIC ...` and then reads/writes `ioapic_sbdf[MAX_IO_APICS]` (triggering a UBSAN array-index-out-of-bounds report on `iommu_acpi.c:1138` and corrupting the adjacent `.bss` variable at `&ioapic_sbdf[MAX_IO_APICS].pin_2_idx`).
- After fix (adding `continue;` when `idx == MAX_IO_APICS` and `!amd_iommu_perdev_intremap`): Xen logs the error and skips indexing `ioapic_sbdf[idx]` cleanly with no out-of-bounds access.

### Duplicate search

- **Newest upstream Xen (`/srv/qubes-lab/repos/xen`, QubesOS/xen `dev-qubes`, 4.23-unstable)**: **Unfixed upstream**. `git log -L 1125,1155:xen/drivers/passthrough/amd/iommu_acpi.c` shows the bug was introduced in commit `f948ce4371cd935d0075d8c60309660bdd5ca178` (2016-12-12, `"AMD IOMMU: Support IOAPIC IDs larger than 128"`), which switched from direct `ioapic_sbdf[IO_APIC_ID(apic)]` indexing to `idx = ioapic_id_to_index(...)` returning `MAX_IO_APICS`, and remained unchanged through `6f323b323f` (2025-07-22).
- **`xsa-history.tsv`**: `XSA-36` (`94d4a1119d93`) originally introduced the `if ( amd_iommu_perdev_intremap )` check in this loop; the subsequent `f948ce4371cd` refactor broke the `!amd_iommu_perdev_intremap` branch.
- **Tracker grep (`/srv/qubes-lab/tracker`)**: Grep for `parse_ivrs_table`, `ioapic_sbdf`, and `iommu_acpi` returned only build logs, xen-devel list indices for `6f323b323f`, and xenwave setup files; no prior finding exists.

### Comparison with `r43`

`r43` (`/srv/lanes/xenwave/trees/r43/xen/drivers/passthrough/amd/iommu_acpi.c:1128-1154`) has the **same bug** (differing only in the pre-`6f323b323f` `.seg`/`.bdf` field layout instead of `.sbdf.sbdf`):
```c
        idx = ioapic_id_to_index(IO_APIC_ID(apic));
        if ( idx == MAX_IO_APICS )
        {
            printk(XENLOG_ERR "IVHD Error: no information for IO-APIC %#x\n",
                   IO_APIC_ID(apic));
            if ( amd_iommu_perdev_intremap )
                return -ENXIO;
        }

        if ( !ioapic_sbdf[idx].seg &&
             /* SB IO-APIC is always on this device in AMD systems. */
             ioapic_sbdf[idx].bdf == PCI_BDF(0, 0x14, 0) )
            sb_ioapic = 1;
```

### Variants

- `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_acpi.c:parse_ivrs_table -k 10`: returned `amd_iommu_get_ivrs_dev_entries`, `amd_iommu_update_ivrs_mapping_acpi`, `get_supported_ivhd_type`, `parse_ivrs_ioapic`, `detect_iommu_acpi`, `parse_ivhd_block`, `acpi_ivrs_init`, `parse_ivmd_block`. None of the other IVRS parsers index `ioapic_sbdf` with an unchecked sentinel.
- `xenidx.py query --tree r44 "IOAPIC id lookup returns MAX_IO_APICS sentinel indexed into array" -k 10` and `grep -rn ioapic_id_to_index xen/`: checked every caller of `ioapic_id_to_index()` in `r44`:
  - `iommu_acpi.c:699` (`parse_ivrs_ioapic`): checks `idx == MAX_IO_APICS`, allocates via `get_next_ioapic_sbdf_index()`, and returns `-EINVAL` if still `MAX_IO_APICS` (safe).
  - `iommu_acpi.c:800` (`parse_ivhd_device_special`): guards both accesses with `idx != MAX_IO_APICS && ...` and calls `get_next_ioapic_sbdf_index()` in the `else` branch checking `idx == MAX_IO_APICS` (safe).
  - `iommu_intr.c:331` (`amd_iommu_ioapic_update_ire`): checks `if ( idx == MAX_IO_APICS ) return;` (safe).
  - `iommu_intr.c:377` (`amd_iommu_read_ioapic_from_ire`): checks `if ( idx == MAX_IO_APICS ) return val;` (safe).
  - `iommu_intr.c:665` (`iov_supports_xt`): checks `if ( idx == MAX_IO_APICS ) return false;` (safe).
  `parse_ivrs_table:1129` is the sole caller missing the `MAX_IO_APICS` guard on fallthrough.

### Optional features, modes, and Qubes defaults

- **`amd_iommu_perdev_intremap` (`iommu=amd-iommu-perdev-intremap`)**: Default is `true` (`xen/drivers/passthrough/amd/iommu_init.c:38`, parsed in `xen/drivers/passthrough/iommu.c:129-131`). Checked `qubes-core-admin-linux`, `qubes-anaconda-addon`, `qubes-grub2`, `qubes-vmm-xen`: none disable `amd-iommu-perdev-intremap`. Guest cannot change it.
- **`iommu_intremap`**: Enabled by default when IOMMU is enabled. Guest cannot change it.

### Ratings

- `defect: high` — Unambiguous out-of-bounds read and heap-pointer write past the `MAX_IO_APICS`-element `.bss` array `ioapic_sbdf[]`, still unfixed upstream in Xen 4.23-unstable.
- `trigger under Qubes defaults: low` — Not a security issue under the threat model: boot-only `__init` code unreachable by any guest, stub domain, or driver domain, and gated behind the non-default Xen boot option `iommu=no-amd-iommu-perdev-intremap` plus a broken firmware ACPI IVRS table.
