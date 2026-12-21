# Findings: X44-0168

Chunk: `X44-0168` (`r44`, `xen/drivers/passthrough/vtd/quirks.c:1-637`, `xen/drivers/passthrough/vtd/utils.c:1-290`)

---

## LEAD X44-0168-01 | xen/drivers/passthrough/vtd/quirks.c:450 | me_wifi_quirk re-reads live PCI ID on unmap/reassignment, leaving ME phantom function mapped to freed page tables

### Path from attacker to line
1. Host runs on an Intel Cantiga (`0x2a408086`), Ironlake (`0x0040/0044/0062/006a`), or Cougar Point / SandyBridge (`0x0100/0104`, e.g., ThinkPad X220/T420) platform with ME present (`00:03.0` or `00:16.0`) and an affected Intel integrated Wi-Fi adapter (e.g., Centrino 6205 `0x00828086`/`0x00858086`, 6300 `0x42388086`/`0x422b8086`) assigned to an untrusted driver domain (`sys-net`).
2. At assignment time, dom0 maps the Wi-Fi device into `sys-net`:
   - `XEN_DOMCTL_assign_device` -> `assign_device()` (`xen/drivers/passthrough/pci.c:1633`)
   - `intel_iommu_assign_device()` -> `reassign_device_ownership()` (`xen/drivers/passthrough/vtd/iommu.c:2779`)
   - `domain_context_mapping()` (`xen/drivers/passthrough/vtd/iommu.c:1753`)
   - `domain_context_mapping_one()` (`xen/drivers/passthrough/vtd/iommu.c:1651`) -> `me_wifi_quirk()` (`xen/drivers/passthrough/vtd/quirks.c:436`) -> `map_me_phantom_function()` (`xen/drivers/passthrough/vtd/quirks.c:461` or `487`) -> `domain_context_mapping_one(sys-net, me_iommu, 0, PCI_DEVFN(dev, 7), NULL, sys-net->domain_id, sys-net_pgd_maddr, mode)` (`xen/drivers/passthrough/vtd/quirks.c:426`).
   - This installs a present VT-d context entry for ME phantom function `00:03.7` (Cantiga) or `00:16.7` (Ironlake/Cougar Point) pointing to `sys-net`'s `pgd_maddr` and `did`.
3. While running, `sys-net` has direct access to the Wi-Fi device's MMIO registers and PCIe power/reset state. When `sys-net` shuts down, crashes, or has the Wi-Fi device deassigned/quarantined:
   - `domain_kill()` -> `domain_relinquish_resources()` -> `pci_release_devices()` (`xen/drivers/passthrough/pci.c:988`) -> `deassign_device()` (`xen/drivers/passthrough/pci.c:938`)
   - `reassign_device_ownership()` (`xen/drivers/passthrough/vtd/iommu.c:2763, 2794`): under Qubes default `CONFIG_IOMMU_QUARANTINE_BASIC=y` (`QUARANTINE_SKIP(dom_io, 0)` is true), calls `domain_context_unmap()` (`xen/drivers/passthrough/vtd/iommu.c:1969`) -> `domain_context_unmap_one()` (`xen/drivers/passthrough/vtd/iommu.c:1919`) -> `me_wifi_quirk(domain, bus, devfn, DOMID_INVALID, 0, UNMAP_ME_PHANTOM_FUNC)` (`xen/drivers/passthrough/vtd/quirks.c:436`).
   - If quarantine is disabled or `dom0` directly reclaims the device, the same call occurs via `domain_context_mapping_one()` (`xen/drivers/passthrough/vtd/iommu.c:1651`).

### What the attacker controls and what goes wrong
`me_wifi_quirk()` (`xen/drivers/passthrough/vtd/quirks.c:449-492`) does not cache on `struct pci_dev` whether the ME phantom function was mapped for that device. Instead, on every map, reassignment, and unmap it performs a live hardware PCI config read of Vendor/Device ID (`offset 0`) from the guest-exposed Wi-Fi device:

```c
/* xen/drivers/passthrough/vtd/quirks.c:449-465 (Cantiga; identical pattern at 473-491 for ILK/CPT) */
        /* if device is WLAN device, map ME phantom device 0:3.7 */
        id = pci_conf_read32(PCI_SBDF(0, bus, devfn), 0);
        switch (id)
        {
            case 0x42328086:
            ...
            case 0x423d8086:
                rc = map_me_phantom_function(domain, 3, domid, pgd_maddr, mode);
                break;
            default:
                break;
        }
```

If the Wi-Fi device stops answering PCI config reads with its original Vendor/Device ID (returning `0xffffffff`, e.g., because the driver domain left the PCIe endpoint wedged, in unrecovered link-down/D3cold, or in reset at teardown time), `switch (id)` falls into `default: break;` and `me_wifi_quirk()` returns `0` without calling `map_me_phantom_function(..., UNMAP_ME_PHANTOM_FUNC)`.

Consequences:
- **Stale VT-d context entry / IOMMU page-table use-after-free (`shown`):** `domain_context_unmap_one()` returns `0` (`vtd/iommu.c:1919-1935`), `deassign_device()` succeeds, and domain teardown runs `iommu_free_pgtables()` (`passthrough/x86/iommu.c:612`, or `p2m_teardown()` when sharing EPT) and `iommu_domain_teardown()` -> `cleanup_domid_map()` (`vtd/iommu.c:2047`). The VT-d context entry for `00:03.7`/`00:16.7` remains present in hardware pointing to the freed `pgd_maddr` (now recycled back to the Xen domheap allocator for reuse by Xen, dom0, or another qube) and a freed `did`.
- **Arbitrary DMA translation via recycled page-table root (`inferred`):** Any subsequent DMA issued under requester ID `00:03.7`/`00:16.7` (Intel ME wireless manageability path that this quirk exists to map) causes the VT-d engine to walk the recycled physical page at the old `pgd_maddr` as a VT-d page table.
- **Persistent `-ESRCH` assignment failure or silent preservation of freed `pgd_maddr` on later reassignment (`shown`):** If the Wi-Fi card recovers and is reassigned later:
  - When the old `did` in `00:03.7`/`00:16.7` is currently free in `me_iommu->domid_bitmap`, `domain_context_mapping_one()` (`vtd/iommu.c:1525-1543`) sees `context_present(lctxt)`, maps `prev_did` to `DOMID_INVALID`, gets `prev_dom == NULL`, and fails with `-ESRCH`, preventing reassignment until reboot.
  - When the old `did` has been reallocated to the new target `domain` (`prev_dom == domain`), `domain_context_mapping_one()` (`vtd/iommu.c:1593-1597`) hits `ASSERT(lctxt.full == context->full); rc = !!pdev; goto unlock;`. In Qubes release builds (`# CONFIG_DEBUG is not set`), `ASSERT` is compiled out and `pdev` is `NULL` (`quirks.c:427`), so `domain_context_mapping_one()` returns `0` (success) while leaving the stale freed `pgd_maddr` installed in `00:03.7`/`00:16.7`. In debug builds, the `ASSERT` panics Xen.

### Preconditions under Qubes defaults
- Host must be an Intel Cantiga (`0x2a40`), Ironlake (`0x0040/0044/0062/006a`), or Cougar Point / SandyBridge (`0x0100/0104`) system with ME enabled (`00:03.0` or `00:16.0` present) and one of the listed Intel Wi-Fi cards passed through to `sys-net` (HVM with PV64 stubdom, default in `qubes-mgmt-salt-dom0-virtual-machines/qvm/sys-net.sls:38`).
- XSM is disabled (`# CONFIG_XSM is not set`); `CONFIG_IOMMU_QUARANTINE_BASIC=y` is enabled in `xen/.config`.
- Could not be established by source review alone: which exact subset of the listed Centrino Wi-Fi cards can be reliably forced by an unprivileged HVM driver domain (via device MMIO/firmware/PMCSR/FLR without root-port control) to return `0xffffffff` on host `pci_conf_read32(..., 0)` across `pci_release_devices()` timing, and under what conditions Intel ME actively initiates DMA with source ID `00:03.7`/`00:16.7` after the Wi-Fi endpoint is down.

### Decisive observation for a lab test
On an affected Cantiga/Ironlake/Cougar Point host with a listed Intel Wi-Fi card assigned to a guest, verify via `xl debug-keys V` or VT-d context table inspection that `00:03.7`/`00:16.7` becomes present with the guest's `did` and `pgd_maddr` on assignment; then force the Wi-Fi endpoint into a state where host PCI config offset 0 reads `0xffffffff` prior to guest destruction (`xl destroy`) and observe that `00:03.7`/`00:16.7`'s VT-d context entry remains present pointing to the destroyed domain's freed `pgd_maddr` after teardown, and that a subsequent reassignment fails with `-ESRCH` (or keeps the stale `pgd_maddr` if the `did` is reused).

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 436,495:xen/drivers/passthrough/vtd/quirks.c` shows the last commit touching `me_wifi_quirk` is `54a71fe63b` (`PCI: replace "secondary" flavors of PCI_{DEVFN,BDF,SBDF}()`), identical to `r44`. Not fixed upstream.
- `xsa-history.tsv`: `XSA-400` (`8f41e481b485`) refactored `me_wifi_quirk` to accept `mode` and `UNMAP_ME_PHANTOM_FUNC`, and `eb19326a32` / `608394b906` updated its arguments, without caching the quirk decision.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing advisory, proof, or finding mentions `me_wifi_quirk`.

### Comparison with r43
`diff -u trees/r43/.../quirks.c trees/r44/.../quirks.c` confirms `me_wifi_quirk` (lines 436-495) is identical in `r43` (Xen 4.19.6) and `r44` (Xen 4.22.0).

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/drivers/passthrough/vtd/quirks.c:me_wifi_quirk -k 10`: checked `map_me_phantom_function` (`quirks.c:410`, see `X44-0168-04`), `apply_quirks` (`xen/drivers/passthrough/pci.c:282-316`, cleanly reads PCI IDs once at `alloc_pdev` and caches `pdev->ignore_bars = true` — demonstrating the proper cached pattern), `pci_vtd_quirk` (`quirks.c:497`, host bridges/root ports only).
- `xenidx.py query --tree r44 "re-reading live PCI config vendor device ID during IOMMU unmap or teardown instead of cached device state" -k 10`: checked `domain_context_unmap` (`vtd/iommu.c:1938-2023`, uses cached `pdev->type` and `pdev->phantom_stride`), `intel_iommu_remove_device` (`vtd/iommu.c:2373-2410`), and `amd_iommu_remove_device` (`amd/pci_amd_iommu.c:658-697`). None re-read live PCI vendor/device IDs to decide whether to tear down a phantom context entry.

### Optional features, modes, or parameters
- `CONFIG_IOMMU_QUARANTINE_BASIC=y` (Qubes default in `xen/.config`): sets `iommu_quarantine = IOMMU_quarantine_basic`, taking the `domain_context_unmap_one` path; guest cannot change it. (Bug also triggers under `iommu=quarantine=no` via `domain_context_mapping_one` back to dom0.)
- `sys-net` PCI passthrough of an affected Intel Wi-Fi card (`virt_mode: hvm`, default in `qubes-mgmt-salt-dom0-virtual-machines/qvm/sys-net.sls:38`): hardware-dependent (legacy 2008-2011 Intel platforms); guest cannot change host chipset/device assignment.

### Ratings
- `defect: high` — Unmapping/reassignment of a security-critical IOMMU context entry (`00:03.7`/`00:16.7`) is gated on a live PCI config read from an untrusted guest-controlled endpoint, directly causing a VT-d page-table use-after-free and release-build silent stale-mapping preservation in `domain_context_mapping_one`.
- `trigger under Qubes defaults: low` — Limited to legacy Cantiga/Ironlake/Cougar Point hardware (2008-2011, e.g., ThinkPad X220/T420) with ME active and a specific Intel Wi-Fi card passed through to `sys-net`, and requires the guest to wedge/drop the endpoint so offset 0 reads `0xffffffff` across teardown.

---

## LEAD X44-0168-02 | xen/drivers/passthrough/vtd/quirks.c:497 | pci_vtd_quirk XSA-36/XSA-59 chipset error-masking workarounds are not re-applied after S3 suspend/resume

### Path from attacker to line
1. At boot and PCI device addition, Xen applies XSA-36 and XSA-59 chipset error-masking workarounds via:
   - `setup_hwdom_device()` (`vtd/iommu.c:2415`) / `intel_iommu_add_device()` (`vtd/iommu.c:2350`) -> `domain_context_mapping()` (`vtd/iommu.c:1848`) -> `pci_vtd_quirk()` (`xen/drivers/passthrough/vtd/quirks.c:497`).
   - `pci_add_device()` (`passthrough/pci.c:813`) -> `iommu_enable_device()` (`passthrough/pci.c:1533`) -> `intel_iommu_enable_device()` (`vtd/iommu.c:2363`) -> `pci_vtd_quirk()` (`xen/drivers/passthrough/vtd/quirks.c:497`).
2. Under normal Qubes OS laptop use, the host suspends to RAM (ACPI S3) and resumes via:
   - `XENPF_enter_acpi_sleep` -> `enter_state()` -> `device_power_up()` (`xen/arch/x86/acpi/power.c:121`) -> `iommu_resume()` (`xen/drivers/passthrough/iommu.c:625`) -> `vtd_resume()` (`xen/drivers/passthrough/vtd/iommu.c:3016-3053`).
3. After S3 resume, an untrusted driver domain (`sys-net` or `sys-usb`, HVM with PCI passthrough) issues faulting DMA / malformed MSI-region DMA (Unsupported Request) from its passed-through PCIe device, hitting the unmasked host chipset error-escalation path that `pci_vtd_quirk()` was supposed to keep masked.

### What the attacker controls and what goes wrong
`pci_vtd_quirk()` (`xen/drivers/passthrough/vtd/quirks.c:497-614`) sets chipset-specific mask bits that prevent non-fatal VT-d faults and PCIe Unsupported Request (UR) completions triggered by a malicious guest's PCI passthrough device from escalating to fatal platform errors (NMI/MCE/SERR/host crash):

```c
/* xen/drivers/passthrough/vtd/quirks.c:511-523 (XSA-36) */
    case 0x342e: /* Tylersburg chipset (Nehalem / Westmere systems) */
    case 0x3728: /* Xeon C5500/C3500 (JasperForest) */
    case 0x3c28: /* Sandybridge */
        val = pci_conf_read32(pdev->sbdf, 0x1AC);
        pci_conf_write32(pdev->sbdf, 0x1AC, val | (1U << 31));
        printk(XENLOG_INFO "Masked VT-d error signaling on %pp\n", &pdev->sbdf);
        break;
```

```c
/* xen/drivers/passthrough/vtd/quirks.c:574-577 (XSA-59 server chipsets) */
        /* XPUNCERRMSK Send Completion with Unsupported Request */
        val = pci_conf_read32(pdev->sbdf, 0x20c);
        pci_conf_write32(pdev->sbdf, 0x20c, val | (1 << 4));
```

```c
/* xen/drivers/passthrough/vtd/quirks.c:581-604 (XSA-59 Nehalem through Skylake client chipsets) */
    case 0x0040: case 0x0044: case 0x0048: /* Nehalem/Westmere */
    ...
    case 0x1910: case 0x1918: case 0x191f: /* Skylake */
        bar = pci_conf_read32(pdev->sbdf, 0x6c);
        bar = (bar << 32) | pci_conf_read32(pdev->sbdf, 0x68);
        pa = bar & 0x7ffffff000UL; /* bits 12...38 */
        if ( (bar & 1) && pa &&
             page_is_ram_type(paddr_to_pfn(pa), RAM_TYPE_RESERVED) )
        {
            u32 __iomem *va = ioremap(pa, PAGE_SIZE);

            if ( va )
            {
                __set_bit(0x1c8 * 8 + 20, va);
                iounmap(va);
```

However, `vtd_resume()` (`xen/drivers/passthrough/vtd/iommu.c:3016-3053`) only restores VT-d DMAR unit registers (`DMAR_FEDATA_REG`, `DMAR_FEADDR_REG`, `DMAR_FEUADDR_REG`, `init_vtd_hw(true)`, `DMAR_FECTL_REG`, `iommu_enable_translation`) and **never re-invokes `pci_vtd_quirk()`** across host PCI devices (nor does `device_power_up()` in `xen/arch/x86/acpi/power.c:112-141`). Host bridges and root ports are never reassigned after boot, so neither `domain_context_mapping()` nor `intel_iommu_enable_device()` runs for them again after S3 resume.

Consequences:
- **Loss of XSA-36 and XSA-59 hardware error-masking bits after S3 resume (`shown` in Xen code; hardware register reset on S3 `inferred`):** When chipset power is removed during ACPI S3 sleep, firmware re-initializes chipset PCI config registers and host bridge `DMIBAR` MMIO registers to BIOS defaults on resume. Linux dom0's generic PCI PM does not save/restore chipset-specific config registers (`0x1AC`, vendor-specific AER cap `PCI_EXT_CAP_ID_VNDR` ID 4 rev 1, `XPUNCERRMSK` `0x20c`) or `DMIBAR` MMIO (`0x1c8` bit 20).
- **Re-exposure to guest-triggered host crash / platform DoS after S3 (`inferred`):** On affected Intel Nehalem through Skylake client platforms (and Tylersburg/JasperForest/Romley server platforms) whose BIOS leaves UR/VT-d error escalation unmasked by default, a compromised driver domain (`sys-net`/`sys-usb`) can once again trigger XSA-36/XSA-59 host crashes after a single suspend/resume cycle.

### Preconditions under Qubes defaults
- Host must be an affected Intel chipset listed in `quirks.c:517-590` (Nehalem through Skylake client host bridges, or Tylersburg/JasperForest/SandyBridge-EP server chipsets) whose firmware leaves the XSA-36/XSA-59 error-masking bits cleared across S3 resume.
- Host undergoes at least one ACPI S3 suspend/resume cycle (routine on Qubes OS laptops).
- An untrusted driver domain (`sys-net` or `sys-usb`, default HVM with PCI passthrough) is running.
- Could not be established by source review alone: on specific OEM BIOSes (e.g., ThinkPad / Coreboot), whether firmware re-clears `DMIBAR + 0x1c8` bit 20 on S3 resume and whether error escalation causes an immediate host hang/reboot/MCE on a specific board (depends on OEM ACPI/BIOS error routing).

### Decisive observation for a lab test
On an affected Intel Nehalem..Skylake laptop running Qubes OS, read host bridge `DMIBAR + 0x1c8` bit 20 (or `0x1AC` bit 31 / `0x20c` bit 4 on server chipsets) immediately after boot (confirming bit is `1` as set by `pci_vtd_quirk`), perform an S3 suspend and resume (`systemctl suspend`), and re-read the same register after resume: observe that the mask bit has reverted to `0` (and Xen logs no `Masked UR signaling` / `Masked VT-d error signaling` message on resume).

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 497,614:xen/drivers/passthrough/vtd/quirks.c` and grep of `vtd_resume` confirm `pci_vtd_quirk` is still called only from `domain_context_mapping` and `intel_iommu_enable_device`, never from `vtd_resume`. Last commit on `pci_vtd_quirk` is `c1f0c43262` (`PCI: pass pdev to pci_find_{,next_}ext_capability()`). Not fixed upstream.
- `xsa-history.tsv`: `XSA-36` (`6890cebc6a98`) and `XSA-59` (`d061d200eb92` + 27 commits, including `5786718fba` "apply quirks at device setup time rather than only at boot" and `cdc6204b77` extending to Skylake) introduced this workaround; none wired it into `vtd_resume()`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing advisory, proof, or finding mentions `pci_vtd_quirk` or S3 loss of XSA-59/XSA-36 quirks.

### Comparison with r43
`diff -u trees/r43/.../quirks.c trees/r44/.../quirks.c` shows only the `pdev->sbdf` -> `pdev` parameter change in `pci_find_{,next_}ext_capability()` calls; `pci_vtd_quirk` and `vtd_resume()` have the exact same omission in `r43` (Xen 4.19.6) and `r44` (Xen 4.22.0).

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/drivers/passthrough/vtd/quirks.c:pci_vtd_quirk -k 10`: checked `tylersburg_intremap_quirk` (`quirks.c:339`, software `iommu_enable` flag persists across S3), `platform_quirks_init` (`quirks.c:375`, software flags `rwbf_quirk`, `is_cantiga_b3`, `is_snb_gfx` persist; `igd_reg_va` BAR mapping persists assuming firmware restores IGD BAR0/1 to same address), `apply_quirks` (`passthrough/pci.c:282`, sets software flag `pdev->ignore_bars`, persists across S3).
- `xenidx.py query --tree r44 "IOMMU suspend resume restoring hardware error masking or chipset PCI quirks after S3 sleep" -k 10`: checked `iommu_resume` (`passthrough/iommu.c:622`), `amd_iommu_resume` (`amd/iommu_init.c:1595-1618`, reprograms IOMMU control registers via `enable_iommu`; AMD-Vi has no equivalent chipset PCI error-masking quirk), and `vtd_suspend`/`vtd_resume` (`vtd/iommu.c:2952-3053`).

### Optional features, modes, or parameters
- ACPI S3 suspend/resume: enabled by default on Qubes OS Intel laptops; initiated by dom0/user, not by a guest (though once the user suspends/resumes, the regression persists until reboot).
- PCI passthrough to `sys-net` / `sys-usb`: enabled by default in Qubes OS (`qubes-mgmt-salt-dom0-virtual-machines/qvm/sys-net.sls:38`, `sys-usb.sls:60`); guest cannot change it.
- Note on hardware coverage: `cdc6204b77` extended `pci_vtd_quirk` through Skylake (`0x1900..0x191f`); whether post-Skylake client platforms (Kaby Lake+) fixed the DMI UR escalation in silicon or also require masking could not be established from source alone (`unknown`).

### Ratings
- `defect: high` — Security-critical XSA-36 and XSA-59 hardware register workarounds (`0x1AC`, vendor AER, `0x20c`, `DMIBAR+0x1c8`) are explicitly applied once at device setup and omitted from `vtd_resume()`, violating S3 persistence for hardware-state mitigations.
- `trigger under Qubes defaults: medium` — Directly relevant to real Qubes OS laptops on Nehalem through Skylake (e.g., ThinkPad X220–X260, T420–T460) that routinely use S3 suspend/resume with `sys-net`/`sys-usb` PCI passthrough; actual host crash depends on the board's BIOS leaving UR escalation unmasked on S3 resume.

---

## LEAD X44-0168-03 | xen/drivers/passthrough/vtd/utils.c:122 | print_vtd_entries walks VT-d context and VT-d/EPT page tables without locking or MFN validation in fault tasklet

### Path from attacker to line
1. An untrusted driver domain (`sys-net` or `sys-usb`, HVM with PCI passthrough) initiates a faulting DMA transaction from its assigned PCIe device to an unmapped guest physical address `addr`.
2. VT-d hardware raises a fault interrupt:
   - `iommu_page_fault()` (`xen/drivers/passthrough/vtd/iommu.c:1112`) schedules the `do_iommu_page_fault` tasklet (`vtd/iommu.c:1092`).
   - `do_iommu_page_fault()` -> `__do_iommu_page_fault()` (`vtd/iommu.c:1023`) -> `iommu_page_fault_do_one()` (`vtd/iommu.c:960`).
   - At `vtd/iommu.c:997-999`, when `iommu_verbose` is enabled (`iommu=verbose` or `iommu=debug`):
     `print_vtd_entries(iommu, PCI_BUS(source_id), PCI_DEVFN(source_id), addr >> PAGE_SHIFT)` (`xen/drivers/passthrough/vtd/utils.c:90`).

### What the attacker controls and what goes wrong
The driver domain controls the faulting DMA address (`gmfn = addr >> PAGE_SHIFT`), the timing of DMA faults, and (on other vCPUs) concurrent memory/P2M/grant/teardown operations that modify or free its VT-d / shared-EPT page tables. `print_vtd_entries()` (`xen/drivers/passthrough/vtd/utils.c:90-155`) walks the root table, context table, and multi-level page tables in tasklet context with **no locks held** (`iommu->lock`, `hd->arch.mapping_lock`, `p2m_lock`) and **no domain reference or `mfn_valid()` check**:

```c
/* xen/drivers/passthrough/vtd/utils.c:118-154 */
    val = root_entry[bus].val;
    unmap_vtd_domain_page(root_entry);
    ctxt_entry = map_vtd_domain_page(val);

    val = ctxt_entry[devfn].lo;
    printk("    context[%02x] = %"PRIx64"_%"PRIx64"\n",
           devfn, ctxt_entry[devfn].hi, val);
    if ( !context_present(ctxt_entry[devfn]) )
    {
        unmap_vtd_domain_page(ctxt_entry);
        printk("    ctxt_entry[%02x] not present\n", devfn);
        return;
    }

    level = agaw_to_level(context_address_width(ctxt_entry[devfn]));
    unmap_vtd_domain_page(ctxt_entry);
    if ( level != VTD_PAGE_TABLE_LEVEL_3 &&
         level != VTD_PAGE_TABLE_LEVEL_4)
    {
        printk("Unsupported VTD page table level (%d)!\n", level);
        return;
    }

    do
    {
        l = map_vtd_domain_page(val);
        l_index = get_level_index(gmfn, level);
        pte.val = l[l_index];
        unmap_vtd_domain_page(l);
        printk("    l%u[%03x] = %"PRIx64" %c%c\n", level, l_index, pte.val,
               dma_pte_read(pte) ? 'r' : '-',
               dma_pte_write(pte) ? 'w' : '-');

        if ( !dma_pte_present(pte) || dma_pte_superpage(pte) )
            break;
        val = dma_pte_addr(pte);
    } while ( --level );
```

Consequences:
- **Lockless page-table use-after-free and unmapped direct-map dereference -> host panic (`shown`):** Because `print_vtd_entries()` holds neither `iommu->lock`, `hd->arch.mapping_lock`, nor `p2m_lock`, a concurrent unmap, superpage replacement (`queue_free_pt` / `p2m_free_ptp`), or domain teardown (`domain_context_unmap_one` -> `iommu_free_pgtables`, `passthrough/x86/iommu.c:612`) can free a VT-d/EPT page-table page back to the Xen domheap allocator while `print_vtd_entries()` holds its physical address `val`. If the freed page is recycled (e.g., to a guest RAM page containing a value with bits 0-1 set, bit 7 clear, and a non-RAM / unmapped physical address in bits 12..51), line 153 extracts `val = dma_pte_addr(pte)` with no `mfn_valid()` check, line 143 maps it via `map_vtd_domain_page(val)` -> `mfn_to_virt(mfn_x(mfn))` (`xen/arch/x86/domain_page.c:73, 78`), and line 145 dereferences `l[l_index]`, causing a Xen hypervisor page fault and immediate host crash.
- **Double-read TOCTOU on `ctxt_entry[devfn]` (`shown`):** Lines 122, 125, and 132 perform three separate unsynchronized reads of `ctxt_entry[devfn]`. If `domain_context_mapping_one()` populates the entry between line 122 and line 125, `val` is `0` while `context_present()` is true and `level` is 3 or 4, causing line 143 to map and walk physical page 0 (MFN 0). Similarly, `CONTEXT_TT_PASS_THRU` entries (which have `present = 1`, `slptptr = 0`, valid `agaw`) are not rejected, causing a walk of MFN 0.
- **Unratelimited `printk` console flood (`shown`):** Unlike `iommu_page_fault_do_one()` (`vtd/iommu.c:971, 994`, which uses guest-ratelimited `XENLOG_G_WARNING`), `print_vtd_entries()` uses bare `printk()` (`XENLOG_INFO`, unratelimited) for up to 7 lines per fault. Because `pci_check_disable_device()` (`passthrough/pci.c:1191-1195`) halves `pdev->fault.count` whenever consecutive faults are more than 10 ms apart, a driver domain pacing faults >10 ms apart avoids bus-master disabling and can emit unratelimited Xen console output continuously when `iommu=verbose` is active.

### Preconditions under Qubes defaults
- Requires `iommu=verbose` or `iommu=debug` on the Xen boot command line (`iommu_verbose` is `false` by default in `xen/drivers/passthrough/iommu.c:35`, and Qubes OS's default `GRUB_CMDLINE_XEN_DEFAULT` in `qubes-anaconda/qubesos.conf:56` does **not** set `iommu=verbose` or `iommu=debug`).
- Requires a driver domain (`sys-net`/`sys-usb`) with PCI passthrough capable of generating DMA faults concurrently with page-table teardown/freeing.
- XSM is disabled (`# CONFIG_XSM is not set`); Qubes builds Xen with `NDEBUG` (`# CONFIG_DEBUG is not set`), so `map_domain_page()` takes the direct-map fast path (`xen/arch/x86/domain_page.c:71-78`).
- Could not be established by source review alone: exact race window width between `do_iommu_page_fault` tasklet execution and domheap page reallocation under real system load.

### Decisive observation for a lab test
Boot Xen with `iommu=verbose`; trigger continuous DMA faults from a passed-through PCI device in a driver domain concurrently with rapid domain destroy/recreate or page-table unmapping/ballooning (or inspect `print_vtd_entries` output on a `CONTEXT_TT_PASS_THRU` device): observe either unratelimited console lines from `print_vtd_entries` when faults are spaced >10 ms apart, walking of MFN 0 (`l4[...]` reading BIOS/IVT RAM) on a `CONTEXT_TT_PASS_THRU` or racing context entry, or a Xen page fault at `print_vtd_entries` (`l[l_index]`) when a freed intermediate page-table page is overwritten with an unmapped MFN address.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 90,155:xen/drivers/passthrough/vtd/utils.c` shows the last commit touching `print_vtd_entries` is `54a71fe63b` (2022) and before that `893335807d` (2021, which removed the `== NULL` checks on `map_vtd_domain_page`). Not fixed upstream.
- `xsa-history.tsv`: no XSAs listed for `xen/drivers/passthrough/vtd/utils.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing advisory, proof, or finding mentions `print_vtd_entries`.

### Comparison with r43
`diff -u trees/r43/.../utils.c trees/r44/.../utils.c` is completely empty (`utils.c` is byte-for-byte identical in `r43` and `r44`).

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/drivers/passthrough/vtd/utils.c:print_vtd_entries -k 10`:
  - **Variant found:** `xen/drivers/passthrough/amd/iommu_map.c:552-594` (`amd_iommu_print_entries`), called on AMD-Vi `IO_PAGE_FAULT` under `if ( iommu_verbose )` (`amd/iommu_init.c:573`), has the exact same class of bug: unsynchronized multi-read of `dt[dev_id]` (`tv`, `pt_root`, `paging_mode`), lockless walk of `map_domain_page(pt_mfn)` with no `mfn_valid()` check, and bare unratelimited `printk()`.
  - Checked `vtd_dump_page_tables` / `vtd_dump_page_table_level` (`vtd/iommu.c:3055-3102`) and `amd_dump_page_table_level` (`amd/pci_amd_iommu.c:708-752`): dom0-only debug keyhandler `'o'`, not guest-triggered.
- `xenidx.py query --tree r44 "walking IOMMU or EPT page tables in fault handler without holding locks or validating MFN" -k 10`: checked `__do_iommu_page_fault` (`vtd/iommu.c:1023`), `intel_iommu_lookup_page` (`vtd/iommu.c:2272`, holds `hd->arch.mapping_lock`), `ept_walk_table` (`p2m-ept.c:1119`, requires `p2m_locked_by_me`).

### Optional features, modes, or parameters
- `iommu=verbose` (or `iommu=debug`): defaults to `false` (`xen/drivers/passthrough/iommu.c:35`), NOT set in Qubes OS `GRUB_CMDLINE_XEN_DEFAULT` (`qubes-anaconda/qubesos.conf:56`); guest cannot change it (Xen boot cmdline only).
- `iommu=sharept` (`iommu_hap_pt_share`): defaults to `true` (`xen/drivers/passthrough/iommu.c:61`, except SandyBridge); guest cannot change it.

### Ratings
- `defect: high` — Lockless page-table walk in a guest-triggerable fault tasklet with double-read TOCTOU, missing `mfn_valid()` check before direct-map dereference, missing `CONTEXT_TT_PASS_THRU` check, and unratelimited `printk`.
- `trigger under Qubes defaults: low` — Gated behind `iommu_verbose` (`vtd/iommu.c:997`), which is disabled under Qubes OS defaults (`qubes-anaconda/qubesos.conf:56`) and cannot be enabled by a guest; only affects hosts explicitly booted with `iommu=verbose` or `iommu=debug`.

---

## LEAD X44-0168-04 | xen/drivers/passthrough/vtd/quirks.c:426 | map_me_phantom_function dereferences drhd->iommu without checking NULL from pci_get_pdev/acpi_find_matched_drhd_unit

### Path from attacker to line
1. On a Cantiga (`0x2a40`), Ironlake (`0x0040/0044/0062/006a`), or Cougar Point (`0x0100/0104`) host with an affected Intel integrated Wi-Fi card:
   - `domain_context_mapping_one()` (`vtd/iommu.c:1651`) or `domain_context_unmap_one()` (`vtd/iommu.c:1919`) — reached via `XEN_DOMCTL_assign_device`, `XEN_DOMCTL_deassign_device`, `PHYSDEVOP_pci_device_add`/`remove`, or driver-domain (`sys-net`) teardown (`pci_release_devices()` -> `deassign_device()` -> `reassign_device_ownership()`).
   - Calls `me_wifi_quirk()` (`xen/drivers/passthrough/vtd/quirks.c:436`) -> `map_me_phantom_function()` (`xen/drivers/passthrough/vtd/quirks.c:461` or `487`).

### What the attacker controls and what goes wrong
`me_wifi_quirk()` verifies ME presence using a raw PCI config read (`pci_conf_read32(PCI_SBDF(0, 0, dev, 0), 0) != 0xffffffff`, `quirks.c:446, 470`), whereas `map_me_phantom_function()` looks up the ME device in Xen's registered `pci_dev` list via `pci_get_pdev()` and then looks up its DRHD via `acpi_find_matched_drhd_unit()`, dereferencing `drhd->iommu` without checking for `NULL`:

```c
/* xen/drivers/passthrough/vtd/quirks.c:420-433 */
    /* find ME VT-d engine base on a real ME device */
    pdev = pci_get_pdev(NULL, PCI_SBDF(0, 0, dev, 0));
    drhd = acpi_find_matched_drhd_unit(pdev);

    /* map or unmap ME phantom function */
    if ( !(mode & UNMAP_ME_PHANTOM_FUNC) )
        rc = domain_context_mapping_one(domain, drhd->iommu, 0,
                                        PCI_DEVFN(dev, 7), NULL,
                                        domid, pgd_maddr, mode);
    else
        rc = domain_context_unmap_one(domain, drhd->iommu, 0,
                                      PCI_DEVFN(dev, 7));
```

`acpi_find_matched_drhd_unit(pdev)` (`xen/drivers/passthrough/vtd/dmar.c:200, 234`) returns `NULL` if `pdev == NULL` (ME device not yet registered in Xen's PCI list or removed via `PHYSDEVOP_pci_device_remove`) or if no ACPI DRHD unit covers `00:03.0`/`00:16.0` (and there is no `include_all` DRHD).

Consequences:
- **NULL pointer dereference in Xen (`shown`):** Dereferencing `drhd->iommu` at `quirks.c:426` or `quirks.c:430` immediately panics the Xen hypervisor. Every other caller of `acpi_find_matched_drhd_unit()` in `vtd/iommu.c` (`199`, `1703`, `1739`, `1944/1963`, `2361`, `2786`, `3178`) and `vtd/intremap.c:621` checks `drhd` for `NULL`.

### Preconditions under Qubes defaults
- Host must be Cantiga, Ironlake, or Cougar Point with ME responding in raw PCI config space (`!= 0xffffffff`) and a listed Intel Wi-Fi card present.
- `pci_get_pdev(NULL, PCI_SBDF(0, 0, dev, 0))` or `acpi_find_matched_drhd_unit(pdev)` must return `NULL`. Reaching this after boot requires dom0 to remove the ME device (`PHYSDEVOP_pci_device_remove`, e.g., `echo 1 > /sys/bus/pci/devices/0000:00:16.0/remove`), or broken firmware ACPI DMAR tables lacking an `include_all` DRHD and omitting `00:03.0`/`00:16.0` (which would crash during dom0 boot).
- An untrusted guest alone cannot remove `00:03.0`/`00:16.0` from Xen's `pci_dev` list, though if dom0 removes it while `sys-net` owns the Wi-Fi card, `sys-net` shutting down triggers the NULL dereference at `quirks.c:430`.

### Decisive observation for a lab test
On a Cantiga/Ironlake/Cougar Point host with an affected Intel Wi-Fi card, remove `00:03.0` or `00:16.0` from dom0 PCI sysfs (`PHYSDEVOP_pci_device_remove`, while raw PCI config still answers `!= 0xffffffff`), then assign or deassign the Wi-Fi card (or shut down `sys-net`): observe a Xen NULL pointer dereference page fault in `map_me_phantom_function` at `drhd->iommu`.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 410,434:xen/drivers/passthrough/vtd/quirks.c` shows the last commit is `a37f9ea7a6` (`PCI: fold pci_get_pdev{,_by_domain}()`). Not fixed upstream.
- `xsa-history.tsv`: `XSA-400` (`8f41e481b485`) and `608394b906` (`VT-d: avoid NULL deref on domain_context_mapping_one() error paths`) touched `map_me_phantom_function()` without adding a `if ( !drhd ) return -ENODEV;` check.
- Tracker grep (`/srv/qubes-lab/tracker`): no existing advisory, proof, or finding mentions `map_me_phantom_function`.

### Comparison with r43
`diff -u trees/r43/.../quirks.c trees/r44/.../quirks.c` confirms `map_me_phantom_function` (lines 410-434) is identical in `r43` (Xen 4.19.6) and `r44` (Xen 4.22.0).

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/drivers/passthrough/vtd/quirks.c:map_me_phantom_function -k 10` and `xenidx.py query --tree r44 "dereferencing acpi_find_matched_drhd_unit or pci_get_pdev return value without NULL check" -k 10`:
  - Checked all other `acpi_find_matched_drhd_unit()` call sites (`vtd/iommu.c:199, 1686, 1943, 2360, 2784, 3177` and `vtd/intremap.c:619`): all check `if ( !drhd )` before dereferencing `drhd->iommu`.
  - Checked `vtd/utils.c:252` (`vtd_dump_iommu_info`, dom0-only debug key `'V'`): `ioapic_to_iommu()` is dereferenced without a NULL check (dom0-only bug).
  - Checked `vtd/intremap.c:627` (`intel_setup_hpet_msi`, boot-only `__init`): `hpet_to_iommu()` is dereferenced without a NULL check (boot-only).

### Optional features, modes, or parameters
- Legacy Intel Cantiga/Ironlake/Cougar Point hardware with ME + Intel Wi-Fi; `PHYSDEVOP_pci_device_remove` is dom0-only (`xsm_resource_unplug_pci`), not guest-changeable.

### Ratings
- `defect: medium` — Clear missing NULL check on `drhd` returned by `acpi_find_matched_drhd_unit(pci_get_pdev(...))`, inconsistent with every other caller in `vtd/iommu.c` and `vtd/intremap.c`.
- `trigger under Qubes defaults: low` — Requires dom0 removing the host ME PCI device (`00:03.0`/`00:16.0`) or broken ACPI DMAR tables on legacy 2008-2011 Intel hardware; not triggerable by an untrusted guest alone under normal Qubes defaults.
