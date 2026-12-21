# Findings — X44-0158 (`xen/drivers/passthrough/amd/pci_amd_iommu.c:1-799`, tree `r44`)

## LEAD X44-0158-01 | xen/drivers/passthrough/amd/pci_amd_iommu.c:48 | `find_iommu_for_device()` locklessly copies `ivrs_mappings[bd0]` (live `spinlock_t`, `intremap_table`, `intremap_inuse`) into `ivrs_mappings[sbdf.bdf]` while splitting `dte_requestor_id`

### Path from attacker to line
1. **Unprivileged guest concurrent trigger (any PV, PVH, or HVM domain):**
   - `HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map, arg)` -> `do_memory_op()` (`xen/common/memory.c:1550,1995-2020`, no XSM or privilege check)
   - `iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/iommu.c:678-690`)
   - `amd_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/amd/iommu_map.c:694-723`), which takes and immediately drops `pcidevs_lock()` (`iommu_map.c:715-717`) and then calls `find_iommu_for_device(sbdf)` (`iommu_map.c:720`) locklessly for any `pdev` whose `ivrs_mappings[bdf].iommu == NULL`.
2. **Stubdom / driver-domain MSI update paths (racing against `bd0` or mutating shared `intremap_table`/`intremap_inuse`):**
   - Guest MSI-X table write or stubdom `PHYSDEVOP_map_pirq` / `DOMCTL_bind_pt_irq` -> `write_msi_msg()` (`xen/arch/x86/msi.c:206`) -> `iommu_update_ire_from_msi()` -> `amd_iommu_msi_msg_update_ire()` (`xen/drivers/passthrough/amd/iommu_intr.c:514,526`) -> `_find_iommu_for_device()` (`iommu_intr.c:498,506`) -> `find_iommu_for_device()` (`pci_amd_iommu.c:35-64`), and `update_intremap_entry_from_msi_msg()` (`iommu_intr.c:410-496`), which locks `&get_ivrs_mappings(seg)[req_id].intremap_lock` (`iommu_intr.c:119-124,425-426`).
3. **Device addition and removal paths exposing the corrupted `ivrs_mappings[sbdf.bdf]` entry:**
   - `amd_iommu_add_device()` (`pci_amd_iommu.c:582,604-631`) calls `find_iommu_for_device(pdev->sbdf)` and then skips `amd_iommu_alloc_intremap_table()` and `amd_iommu_set_intremap_table()` when `ivrs_mappings[bdf].intremap_table` is non-NULL (`:606`).
   - `amd_iommu_remove_device()` (`pci_amd_iommu.c:691-694`) frees `ivrs_mappings[bdf].intremap_table` and `intremap_inuse` via `amd_iommu_free_intremap_table()` (`iommu_intr.c:566-607`), which only zaps higher functions (`bdf + i`, `:580-586`).

### What the attacker controls and what goes wrong
`struct ivrs_mappings` (`xen/drivers/passthrough/amd/iommu.h:120-136`) contains per-device interrupt remapping pointers and a live `spinlock_t`:
```c
struct ivrs_mappings {
    uint16_t dte_requestor_id;
    bool valid:1;
    bool dte_allow_exclusion:1;
    bool block_ats:1;
    uint8_t device_flags;
    struct amd_iommu *iommu;
    struct ivrs_unity_map *unity_map;

    /* per device interrupt remapping table */
    void *intremap_table;
    unsigned long *intremap_inuse;
    spinlock_t intremap_lock;
};
```
When a non-zero PCI function `sbdf.bdf` (`func 1..7`) is absent from the ACPI IVRS table (`ivrs_mappings[sbdf.bdf].iommu == NULL`) while function 0 (`bd0`) is present (`ivrs_mappings[bd0].iommu != NULL`), `find_iommu_for_device()` (`pci_amd_iommu.c:42-61`) runs:
```c
    if ( unlikely(!ivrs_mappings[sbdf.bdf].iommu) && likely(init_done) )
    {
        unsigned int bd0 = sbdf.bdf & ~PCI_FUNC(~0);

        if ( ivrs_mappings[bd0].iommu && ivrs_mappings[bd0].iommu->sbdf.bdf != sbdf.bdf )
        {
            struct ivrs_mappings tmp = ivrs_mappings[bd0];

            tmp.iommu = NULL;
            if ( tmp.dte_requestor_id == bd0 )
                tmp.dte_requestor_id = sbdf.bdf;
            ivrs_mappings[sbdf.bdf] = tmp;

            printk(XENLOG_WARNING "%pp not found in ACPI tables;"
                   " using same IOMMU as function 0\n", &sbdf);

            /* write iommu field last */
            ivrs_mappings[sbdf.bdf].iommu = ivrs_mappings[bd0].iommu;
        }
    }
```
Consequences of this single defect:
1. **Shallow-copied `intremap_table` and `intremap_inuse` under split locks, defeating XSA-36 per-device isolation (`shown`):** With `amd_iommu_perdev_intremap = true` (default), `bd0` already has its per-device `intremap_table` and `intremap_inuse` allocated at boot (`iommu_init.c:1286-1295`). Copying `ivrs_mappings[bd0]` into `ivrs_mappings[sbdf.bdf]` copies both pointers while lines `:51-52` rewrite `dte_requestor_id` from `bd0` to `sbdf.bdf`. Thereafter, `get_intremap_lock(seg, req_id)` (`iommu_intr.c:119-124`) uses `&ivrs_mappings[bd0].intremap_lock` for function 0 and `&ivrs_mappings[sbdf.bdf].intremap_lock` for function N while both functions read and mutate the exact same `intremap_inuse` bitmap (`__set_bit`/`__clear_bit`) and `intremap_table` IRTE array. If `bd0` and `sbdf.bdf` belong to different domains (e.g., `bd0` in dom0 or one driver domain and `sbdf.bdf` in another driver domain), MSI updates on `sbdf.bdf` allocate/modify/free IRTEs in `bd0`'s live table without holding `bd0`'s lock.
2. **Skipped `amd_iommu_set_intremap_table()` on `amd_iommu_add_device()` (`shown`):** At `pci_amd_iommu.c:604-631`, `amd_iommu_add_device()` checks `!ivrs_mappings[bdf].intremap_table` (`:606`). Because `find_iommu_for_device()` copied `bd0`'s non-NULL pointer, `amd_iommu_add_device()` skips allocating a dedicated table and skips calling `amd_iommu_set_intremap_table()` for `dt[sbdf.bdf]`, leaving `dt[sbdf.bdf].it_root == 0` and `int_ctl == IOMMU_DEV_TABLE_INT_CONTROL_ABORTED`.
3. **Bitwise copy of a live `spinlock_t` (`shown`):** `tmp = ivrs_mappings[bd0]; ivrs_mappings[sbdf.bdf] = tmp;` copies `ivrs_mappings[bd0].intremap_lock` by value without `spin_lock_init()`. If another pCPU holds `ivrs_mappings[bd0].intremap_lock` at that instant (e.g., during an MSI/MSI-X update for `bd0`), `ivrs_mappings[sbdf.bdf].intremap_lock` is written in a locked ticket state that `bd0`'s unlock will never release. The next `spin_lock_irqsave(&ivrs_mappings[sbdf.bdf].intremap_lock, ...)` permanently deadlocks that pCPU with interrupts disabled (`inferred` timing race).
4. **Lockless race and missing store barrier on `ivrs_mappings[sbdf.bdf]` (`shown`):** There is no lock around lines `:42-61` and no `smp_wmb()`/`write_atomic()` before `:59` (`/* write iommu field last */`). Because `amd_iommu_get_reserved_device_memory()` drops `pcidevs_lock()` before calling `find_iommu_for_device()` (`iommu_map.c:717-720`), two vCPUs of any unprivileged guest calling `XENMEM_reserved_device_memory_map` (or a guest racing with `amd_iommu_add_device()`) can enter `:48-59` concurrently; the slower CPU's `ivrs_mappings[sbdf.bdf] = tmp` overwrites `.iommu` back to `NULL` and clobbers `intremap_lock`/`intremap_table` after the first CPU returned non-NULL.
5. **Use-after-free and double-free when either function is removed (`shown`):** In `amd_iommu_remove_device()` (`pci_amd_iommu.c:691-694`), removing `sbdf.bdf` (`func > 0`) before `bd0` matches `dte_requestor_id == bdf && intremap_table != NULL` and calls `amd_iommu_free_intremap_table()`, which only zaps forward (`bdf + i`, `iommu_intr.c:580-586`). It frees `bd0`'s live `intremap_inuse` (`xfree`) and `intremap_table` (`free_xenheap_pages`) while `ivrs_mappings[bd0]` and hardware `dt[bd0].it_root` remain active -> UAF on subsequent `bd0` MSI updates and interrupts, and double-free when `bd0` is removed. Conversely, removing `bd0` first zaps `ivrs_mappings[sbdf.bdf].intremap_table = NULL` and `intremap_inuse = NULL` while `sbdf.bdf` is still active -> NULL dereference on the next `sbdf.bdf` MSI update (`iommu_intr.c:138-139`).

### Preconditions under Qubes defaults
- Host uses an AMD CPU/platform with AMD-Vi IOMMU enabled (Qubes supports AMD hosts; `amd_iommu_perdev_intremap = true` and `iommu_intremap = iommu_intremap_full` are on by default, `CONFIG_XSM` is unset).
- A multi-function PCI device (or SR-IOV VF / hotplugged non-zero function) exists whose function 0 (`bd0`) is listed in the ACPI IVRS table (with MSI/MSI-X so `intremap_table` is allocated) while a non-zero function (`sbdf.bdf`, `func 1..7`) is omitted from IVRS so `ivrs_mappings[sbdf.bdf].iommu == NULL` after `init_done`.
- **Could not establish:** How common IVRS omissions of non-zero PCI functions are on current AMD hardware used with Qubes OS (this workaround exists specifically because real AMD firmware exhibits it, and dynamic SR-IOV/hotplug non-zero functions can also hit it).

### Decisive observation for a lab test
On an AMD-Vi host where a multi-function PCI device has function 0 in IVRS (with MSI/MSI-X) and function N (`N > 0`) omitted from IVRS (emitting `"not found in ACPI tables; using same IOMMU as function 0"` in `xl dmesg`), inspect `ivrs_mappings[bd0]` and `ivrs_mappings[sbdf.bdf]`: observe identical `intremap_table`/`intremap_inuse` pointers with distinct `dte_requestor_id` (`bd0` vs `sbdf.bdf`), `dt[sbdf.bdf].it_root == 0`, and either concurrent MSI updates / `XENMEM_reserved_device_memory_map` calls corrupting `intremap_inuse`/deadlocking `intremap_lock`, or removing function N causing UAF/double-free on function 0's `intremap_table`.

### Duplicate search
- **Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, commit `119f9b8f47`, Xen 4.23-unstable):** `diff -u` confirms `pci_amd_iommu.c` is byte-identical to `r44`. `git log -L 35,64:xen/drivers/passthrough/amd/pci_amd_iommu.c` shows the fallback copy was introduced in `a90bc1471a` (2013) and only mechanically updated (`757122c0cf`, `1ee1441835`, `54a71fe63b`, `a6b1b892e4`, `b301814c57`); the defect has never been fixed.
- **`xsa-history.tsv`:** `XSA-36` (`668635a35e65`) made `amd_iommu_perdev_intremap` the default; no XSA fixed `find_iommu_for_device()`.
- **Tracker grep (`/srv/qubes-lab/tracker`):** No advisory, lead, or prior finding mentions `find_iommu_for_device()` (only xen-devel mailing list index entries for refactor commit `b301814c57` and `X44-0158.tsv`).

### Comparison with `r43`
`r43` (`xen/drivers/passthrough/amd/pci_amd_iommu.c:35-64`) has the exact same vulnerable code (only differing in taking `(int seg, int bdf)` instead of `pci_sbdf_t sbdf`).

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/drivers/passthrough/amd/pci_amd_iommu.c:find_iommu_for_device`:
  - `xen/drivers/passthrough/amd/iommu_intr.c:_find_iommu_for_device` (`:498-512`): thin wrapper calling `find_iommu_for_device()`, directly exposes this bug on MSI update paths.
  - `xen/drivers/passthrough/amd/iommu_acpi.c:find_iommu_from_bdf_cap` (`:109-120`) and `parse_ivmd_device_iommu` (`:357-376`): `__init` read-only list lookups; no struct copy or variant.
  - `xen/drivers/passthrough/vtd/dmar.c:ioapic_to_iommu` (`:142-150`): read-only list lookup; no variant.
  - `xen/drivers/passthrough/amd/pci_amd_iommu.c:amd_iommu_add_device` (`:567-656`): directly affected at `:606` because it assumes non-NULL `intremap_table` means the table and DTE were already set up for `bdf`.
- `xenidx.py query --tree r44 "copying a struct containing a spinlock or interrupt remapping table pointer without lock"`:
  - `xen/drivers/passthrough/amd/iommu_intr.c:get_intremap_lock` (`:119-124`): confirmed it indexes `&get_ivrs_mappings(seg)[req_id].intremap_lock`, directly creating the split-lock corruption when `dte_requestor_id` is rewritten to `sbdf.bdf` while `intremap_table`/`intremap_inuse` stay shared with `bd0`.
  - Remaining hits (`xen/common/spinlock.c`, `xen/common/sched/core.c`): core spinlock primitives; no variant.

### Optional features, modes, and parameters
- **AMD-Vi IOMMU:** Qubes supports AMD platforms (`iommu_enable` defaults to `true` in `xen/drivers/passthrough/iommu.c`; `qubes-anaconda/qubesos.conf:56` sets `GRUB_CMDLINE_XEN_DEFAULT="console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096"`). Guest cannot change it.
- **`amd_iommu_perdev_intremap`:** Default `true` (`xen/drivers/passthrough/amd/iommu_init.c:38`, not overridden by Qubes). Guest cannot change it.
- **`iommu_intremap`:** Default `iommu_intremap_full` (`xen/drivers/passthrough/x86/iommu.c:38`, not overridden by Qubes). Guest cannot change it.
- **ACPI IVRS missing non-zero PCI function:** Platform firmware / PCI topology property; guest cannot change it.

### Ratings
- `defect: high` — Unambiguously copies a live `spinlock_t` and shallow-copies per-device heap pointers (`intremap_table`, `intremap_inuse`) without locking or memory barriers while rewriting `dte_requestor_id`, causing lock splitting, skipped DTE `it_root` programming, deadlock, UAF, and double-free.
- `trigger under Qubes defaults: medium` — All required Xen options (`iommu_enable`, `iommu_intremap`, `amd_iommu_perdev_intremap`, unprivileged `XENMEM_reserved_device_memory_map`) are active by default on AMD Qubes hosts, but triggering requires a platform whose ACPI IVRS omits a non-zero function of an MSI/MSI-X PCI device (or hotplugged non-zero function/VF).

---

## LEAD X44-0158-02 | xen/drivers/passthrough/amd/pci_amd_iommu.c:691 | `amd_iommu_remove_device()` double-frees shared phantom-function `intremap_table`/`intremap_inuse` and leaves `dte->it_root` dangling

### Path from attacker to line
1. **Boot setup of a PCI device with phantom functions (`pdev->phantom_stride != 0`):**
   - `amd_iommu_setup_device_table()` (`xen/drivers/passthrough/amd/iommu_init.c:1286-1312`) allocates `ivrs_mappings[bdf0].intremap_table` and `intremap_inuse` for the base function `bdf0` and copies both pointers into `ivrs_mappings[bdf0 + phantom_stride]`, etc. (`iommu_init.c:1307-1310`).
2. **Device removal (PCIe hot-unplug / dom0 `PHYSDEVOP_manage_pci_remove`):**
   - `do_physdev_op(PHYSDEVOP_manage_pci_remove)` (`xen/arch/x86/physdev.c:480-488`) -> `pci_remove_device()` (`xen/drivers/passthrough/pci.c:834-891`, requires `xsm_resource_unplug_pci(XSM_PRIV)`) -> `iommu_remove_device()` (`pci.c:1536-1568`).
   - `iommu_remove_device()` loops over phantom functions (`devfn = pdev->devfn + pdev->phantom_stride`, ...) **first** (`pci.c:1548-1563`), calling `amd_iommu_remove_device(phantom_devfn, pdev)`, and then calls `amd_iommu_remove_device(pdev->devfn, pdev)` **last** (`pci.c:1565-1567`).

### What the attacker controls and what goes wrong
In `amd_iommu_remove_device()` (`pci_amd_iommu.c:675,691-696`):
```c
    amd_iommu_disable_domain_device(pdev->domain, iommu, devfn, pdev);
...
    if ( amd_iommu_perdev_intremap &&
         ivrs_mappings[bdf].dte_requestor_id == bdf &&
         ivrs_mappings[bdf].intremap_table )
        amd_iommu_free_intremap_table(iommu, &ivrs_mappings[bdf], bdf);
```
And in `amd_iommu_free_intremap_table()` (`xen/drivers/passthrough/amd/iommu_intr.c:576-604`):
```c
        /*
         * PCI device phantom functions use the same tables as their "base"
         * function: Look ahead to zap the pointers.
         */
        for ( i = 1; PCI_FUNC(bdf + i) && bdf + i < ivrs_bdf_entries; ++i )
            if ( ivrs_mapping[i].intremap_table ==
                 ivrs_mapping->intremap_table )
            {
                ivrs_mapping[i].intremap_table = NULL;
                ivrs_mapping[i].intremap_inuse = NULL;
            }

        XFREE(ivrs_mapping->intremap_inuse);
        tblp = &ivrs_mapping->intremap_table;
...
    if ( *tblp )
    {
        unsigned int order = intremap_page_order(*tblp);

        intremap_page_order(*tblp) = 0;
        __free_amd_iommu_tables(*tblp, order);
        *tblp = NULL;
    }
```
Consequences:
1. **Guaranteed double-free on removal of any boot-initialized phantom-function device (`shown`):** `iommu_remove_device()` removes `bdf1 = bdf0 + phantom_stride` **before** `bdf0`. On the `bdf1` call, `ivrs_mappings[bdf1].dte_requestor_id == bdf1` and `intremap_table` is non-NULL; `amd_iommu_free_intremap_table()` only looks **forward** (`bdf1 + i`), so it does not clear `ivrs_mappings[bdf0].intremap_table` or `intremap_inuse`, and frees both `intremap_inuse` (`xfree`) and `intremap_table` (`free_xenheap_pages`, clearing `intremap_page_order` to 0). Immediately afterward, `pci.c:1567` calls `amd_iommu_remove_device()` for `bdf0`, which still holds the dangling non-NULL `intremap_table` and `intremap_inuse` pointers, and calls `amd_iommu_free_intremap_table()` a second time -> immediate double-free in `xfree()` and `free_xenheap_pages()`.
2. **Dangling `dte->it_root` left in the device table (`shown`):** `amd_iommu_disable_domain_device()` (`pci_amd_iommu.c:434-447`) sets `dte->int_ctl = IOMMU_DEV_TABLE_INT_CONTROL_ABORTED` without clearing `dte->it_root` or `dte->int_tab_len`, and `amd_iommu_remove_device()` frees `intremap_table` without calling `amd_iommu_set_intremap_table(dte, NULL, iommu, iommu_intremap)` or `amd_iommu_flush_intremap(iommu, bdf)`. The hardware DTE retains a dangling `it_root` pointing to freed xenheap pages; if a subsequent `amd_iommu_setup_domain_device()` runs without `amd_iommu_set_intremap_table()` overwriting `it_root` (for instance via `X44-0158-01`), `pci_amd_iommu.c:189-193` tests `if ( dte->it_root )` and re-enables `IOMMU_DEV_TABLE_INT_CONTROL_TRANSLATED` against freed xenheap memory (`inferred`).

### Preconditions under Qubes defaults
- Host uses AMD-Vi with default `amd_iommu_perdev_intremap = true` and `iommu_intremap = iommu_intremap_full`.
- `PHYSDEVOP_manage_pci_remove` is dom0-only (`xsm_resource_unplug_pci(XSM_PRIV)` at `pci.c:840`); an untrusted domain cannot invoke it directly unless a malicious/removable PCIe device (e.g., Thunderbolt/USB4/ExpressCard device with phantom functions) triggers dom0 PCI hot-unplug.
- Requires a boot-present PCI device with `pdev->phantom_stride != 0` and MSI/MSI-X (or `X44-0158-01` fallback aliasing).
- **Could not establish:** Whether any common Qubes hardware uses PCIe phantom functions on removable/hot-unplugged devices.

### Decisive observation for a lab test
On an AMD-Vi host (or nested VM with an emulated PCI device declaring phantom functions via PCIe Device Capabilities `PCI_EXP_DEVCAP_PHANTOM` and MSI/MSI-X), invoke `pci_remove_device()` (e.g., `echo 1 > /sys/bus/pci/devices/<bdf>/remove` in dom0) and observe the double-free / xenheap corruption or panic when `amd_iommu_remove_device()` frees the shared `intremap_inuse`/`intremap_table` for the phantom function and then again for the base function.

### Duplicate search
- **Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, commit `119f9b8f47`):** Byte-identical to `r44`. `git log -L 685,697:xen/drivers/passthrough/amd/pci_amd_iommu.c` shows commit `4e5e40fbd5` (2019, `"AMD/IOMMU: make phantom functions share interrupt remapping tables"`) introduced the forward-only loop assuming ascending BDF order (`iterate_ivrs_entries`) without checking `iommu_remove_device()`'s phantom-first order. Never fixed.
- **`xsa-history.tsv`:** No XSA covers this defect.
- **Tracker grep (`/srv/qubes-lab/tracker`):** No prior mention of `amd_iommu_remove_device`.

### Comparison with `r43`
`r43` (`xen/drivers/passthrough/amd/pci_amd_iommu.c:660-699`) has the exact same code and bug.

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/drivers/passthrough/amd/pci_amd_iommu.c:amd_iommu_remove_device`:
  - `xen/drivers/passthrough/vtd/iommu.c:intel_iommu_remove_device` (`:2373-2410`): VT-d uses a per-IOMMU shared IRTE table rather than per-device allocated tables; no variant.
  - `xen/drivers/passthrough/pci.c:iommu_remove_device` (`:1536-1568`): confirmed phantom-first removal loop (`:1548-1563`) followed by base `pdev->devfn` (`:1565-1567`).
- `xenidx.py query --tree r44 "free per-device interrupt remapping table for PCI phantom functions"`:
  - `xen/drivers/passthrough/amd/iommu_intr.c:amd_iommu_free_intremap_table` (`:566-607`): confirmed the forward-only zap loop (`for ( i = 1; PCI_FUNC(bdf + i) ... )`) is the direct half of this bug.
  - `xen/drivers/passthrough/vtd/intremap.c:free_remap_entry` (`:209-227`): per-entry IRTE clear only; no variant.

### Optional features, modes, and parameters
- **`amd_iommu_perdev_intremap`:** Default `true` (`xen/drivers/passthrough/amd/iommu_init.c:38`). Guest cannot change it.
- **`iommu_intremap`:** Default `iommu_intremap_full` (`xen/drivers/passthrough/x86/iommu.c:38`). Guest cannot change it.
- **PCIe phantom functions + dom0 `pci_remove_device`:** Hardware/hotplug dependent; guest cannot directly call `PHYSDEVOP_manage_pci_remove`.

### Ratings
- `defect: high` — Deterministic double-free of xenheap memory (`intremap_inuse` and `intremap_table`) on removal of any boot-present phantom-function MSI/MSI-X device, plus dangling `dte->it_root`.
- `trigger under Qubes defaults: low` — Requires dom0 `PHYSDEVOP_manage_pci_remove` (only reachable via dom0 hot-unplug of a removable PCIe device) and a device with PCIe phantom functions (or `X44-0158-01`).

---

## LEAD X44-0158-03 | xen/drivers/passthrough/amd/pci_amd_iommu.c:420 | `amd_iommu_disable_domain_device()` calls `disable_ats_device()` without `use_ats()`/`cap_pos` or `devfn == pdev->devfn` checks under `ats=1`

### Path from attacker to line
1. Administrator boots Xen with `ats=1` (`ats_enabled = true`).
2. A PCIe device with ATS extended capability is assigned to a driver domain (`sys-net`/`sys-usb`) and later deassigned/quarantined (`XEN_DOMCTL_deassign_device` or `XEN_DOMCTL_destroydomain` -> `pci_release_devices()` -> `deassign_device()` -> `reassign_device()` at `pci_amd_iommu.c:484`, when `QUARANTINE_SKIP(dom_io, pdev)` holds under `CONFIG_IOMMU_QUARANTINE_BASIC=y`) or removed (`amd_iommu_remove_device()` at `pci_amd_iommu.c:675`).
3. Both paths invoke `amd_iommu_disable_domain_device()` (`pci_amd_iommu.c:406-460`) for each phantom `devfn` and then `pdev->devfn`.

### What the attacker controls and what goes wrong
In `amd_iommu_setup_domain_device()` (`pci_amd_iommu.c:277-283`), ATS is enabled only when `use_ats(pdev, iommu, ivrs_dev)` (`!ivrs_dev->block_ats && iommu_has_cap(iommu, PCI_CAP_IOTLB_SHIFT) && pci_ats_device(pdev)`) holds and only for `devfn == pdev->devfn`:
```c
    if ( use_ats(pdev, iommu, ivrs_dev) && !pci_ats_enabled(pdev) )
    {
        if ( devfn == pdev->devfn )
            enable_ats_device(pdev, &iommu->ats_devices);

        amd_iommu_flush_iotlb(devfn, pdev, INV_IOMMU_ALL_PAGES_ADDRESS, 0);
    }
```
By contrast, `amd_iommu_disable_domain_device()` (`pci_amd_iommu.c:420-421`) checks neither `use_ats()` / `pdev->ats.cap_pos` nor `devfn == pdev->devfn`:
```c
    if ( pci_ats_device(pdev) && pci_ats_enabled(pdev) )
        disable_ats_device(pdev);
```
And `disable_ats_device()` (`xen/drivers/passthrough/ats.c:68-82`) asserts `pdev->ats.cap_pos` and unconditionally unlinks `pdev->ats.list` without clearing `cap_pos`:
```c
void disable_ats_device(struct pci_dev *pdev)
{
    uint16_t value;

    BUG_ON(!pdev->ats.cap_pos);

    value = pci_conf_read16(pdev->sbdf, pdev->ats.cap_pos + ATS_REG_CTL);
    value &= ~ATS_ENABLE;
    pci_conf_write16(pdev->sbdf, pdev->ats.cap_pos + ATS_REG_CTL, value);

    list_del(&pdev->ats.list);
```
Consequences (all require `ats=1`):
1. **Host crash via `BUG_ON(!pdev->ats.cap_pos)` (`shown`):** If a device has an ATS extended capability (`pci_ats_device(pdev) != 0`), `use_ats()` was false (either `ivrs_dev->block_ats == true` in ACPI IVRS or `!iommu_has_cap(iommu, PCI_CAP_IOTLB_SHIFT)`), so `enable_ats_device()` never ran (`pdev->ats.cap_pos == 0`), yet `ATS_ENABLE` is set in the device's PCIe `ATS_REG_CTL` register (e.g., left set by firmware/device or written by a compromised driver domain/stubdom if config writes reach extended capabilities), `amd_iommu_disable_domain_device()` calls `disable_ats_device(pdev)` and hits `BUG_ON(!pdev->ats.cap_pos)` (`ats.c:72`) -> immediate hypervisor crash.
2. **List-poison dereference / crash via double `list_del(&pdev->ats.list)` (`shown`):** If `iommu_dev_iotlb_flush_timeout()` (`pci.c:1738`) already called `disable_ats_device(pdev)` (leaving `pdev->ats.cap_pos` non-zero and `pdev->ats.list` poisoned) and the device still reads `ATS_ENABLE == 1` (or during phantom-function teardown where `amd_iommu_disable_domain_device()` runs repeatedly for each phantom `devfn` without checking `devfn == pdev->devfn`), a second call to `disable_ats_device(pdev)` executes `list_del(&pdev->ats.list)` on poisoned `next`/`prev` pointers -> host crash.

### Preconditions under Qubes defaults
- Requires non-default Xen boot parameter `ats=1` (`ats_enabled` defaults to `false` in `xen/drivers/passthrough/ats.c:21`; Qubes does not enable `ats=1`).
- Requires an AMD-Vi host with a passthrough PCIe device having an ATS extended capability, plus either `block_ats`/no IOTLB cap with `ATS_ENABLE` set, or a device reporting `ATS_ENABLE` set after `iommu_dev_iotlb_flush_timeout()` / across phantom functions.
- **Could not establish:** Whether Qubes `pciback`/QEMU filters writes to the PCIe ATS extended capability register (`0x100+`) from a driver domain or stub domain (even without guest config writes, firmware-enabled ATS on a `block_ats` device or a malicious PCIe device returning `ATS_ENABLE=1` triggers it).

### Decisive observation for a lab test
Boot an AMD-Vi host with `ats=1`, assign an ATS-capable PCIe device that has `block_ats` set in IVRS (so `pdev->ats.cap_pos == 0`) with `ATS_ENABLE` set in `ATS_REG_CTL` (or trigger an ATS IOTLB timeout while the device keeps `ATS_ENABLE` high), then deassign/destroy the domain and observe the Xen panic at `ats.c:72` (`BUG_ON(!pdev->ats.cap_pos)`) or page fault in `list_del(&pdev->ats.list)`.

### Duplicate search
- **Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, commit `119f9b8f47`):** Byte-identical to `r44`. `git log -L 415,430:xen/drivers/passthrough/amd/pci_amd_iommu.c` shows `388b5f1be6` moved the call earlier and `6ada70ef0f` refactored arguments to `pdev`; commit `d7032b4ca2` introduced `use_ats()` in `amd_iommu_setup_domain_device()` but missed `amd_iommu_disable_domain_device()`. Never fixed.
- **`xsa-history.tsv`:** No XSA covers this defect.
- **Tracker grep (`/srv/qubes-lab/tracker`):** No prior mention of `amd_iommu_disable_domain_device`.

### Comparison with `r43`
`r43` (`xen/drivers/passthrough/amd/pci_amd_iommu.c:421-423`) has the exact same defect (calling `pci_ats_device(iommu->seg, bus, pdev->devfn) && pci_ats_enabled(...)` -> `disable_ats_device(pdev)`).

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/drivers/passthrough/amd/pci_amd_iommu.c:amd_iommu_disable_domain_device`:
  - `xen/drivers/passthrough/vtd/iommu.c:domain_context_unmap` (`:1970-1971`): checks `devfn == pdev->devfn && ats_device(pdev, drhd) > 0` before `disable_ats_device(pdev)`, avoiding the missing `use_ats()` / phantom-function bug, though VT-d shares the `iommu_dev_iotlb_flush_timeout()` (`pci.c:1738`) -> later `disable_ats_device()` double `list_del()` if `disable_ats_device()` does not guard against already-unlinked `ats.list`.
- `xenidx.py query --tree r44 "disable or flush PCI ATS device IOTLB on IOMMU domain reassignment"`:
  - `xen/drivers/passthrough/pci.c:iommu_dev_iotlb_flush_timeout` (`:1734-1756`): calls `disable_ats_device(pdev)` directly on flush timeout without checking whether it was already disabled or clearing `cap_pos`, feeding directly into the double `list_del()` path.

### Optional features, modes, and parameters
- **`ats_enabled` (`ats=` Xen cmdline):** Default `false` (`xen/drivers/passthrough/ats.c:21`; absent from Qubes `GRUB_CMDLINE_XEN_DEFAULT` in `qubes-anaconda/qubesos.conf:56`). Guest cannot change it.
- **`CONFIG_IOMMU_QUARANTINE_BASIC=y`:** Qubes default (`r44/xen/.config`), so `QUARANTINE_SKIP(dom_io, pdev)` is true for devices without unity maps, causing deassignment to enter `amd_iommu_disable_domain_device()`.

### Ratings
- `defect: medium` — Clear asymmetry between `amd_iommu_setup_domain_device()` (`use_ats()` + `devfn == pdev->devfn`) and `amd_iommu_disable_domain_device()` (`pci_ats_device() && pci_ats_enabled()`), leading to `BUG_ON(!cap_pos)` or double `list_del()`.
- `trigger under Qubes defaults: low` — Requires non-default Xen command-line option `ats=1` (ATS is disabled by default and not security-supported by Xen).

---

## LEAD X44-0158-04 | xen/drivers/passthrough/amd/pci_amd_iommu.c:479 | In-place reassignment in `reassign_device()` + `amd_iommu_setup_domain_device()` omits device ATS IOTLB flush when ATS is already enabled under `ats=1`

### Path from attacker to line
1. Administrator boots Xen with `ats=1` (`ats_enabled = true`).
2. An ATS-capable PCIe device is active in `source` (`dom0` or a driver domain `domA`), with `dte->i == 1`, `ATS_ENABLE == 1`, and translations from `source` cached in the device's PCIe Address Translation Cache (ATC).
3. The device is reassigned to `target` where `!QUARANTINE_SKIP(target, pdev)` holds—i.e., either:
   - `XEN_DOMCTL_assign_device` -> `assign_device()` (`pci.c:1633`) -> `amd_iommu_assign_device()` (`pci_amd_iommu.c:532`) -> `reassign_device(dom0, domU, ...)` (for example, on a `no_strict_reset=True` device that does not undergo FLR before assignment), OR
   - `XEN_DOMCTL_deassign_device` / `XEN_DOMCTL_destroydomain` -> `deassign_device()` (`pci.c:938`) -> `reassign_device(domU, dom_io, ...)` for a device with an IVRS `unity_map` (under `CONFIG_IOMMU_QUARANTINE_BASIC=y`) or under `iommu=quarantine=scratch-page` (where `pdev->arch.amd.root_table != NULL`, so `QUARANTINE_SKIP(dom_io, pdev)` is false and no PCI reset occurs before deassignment).

### What the attacker controls and what goes wrong
In `reassign_device()` (`pci_amd_iommu.c:477-485`):
```c
    if ( !QUARANTINE_SKIP(target, pdev) )
    {
        rc = amd_iommu_setup_domain_device(target, iommu, devfn, pdev);
        if ( rc )
            return rc;
    }
    else
        amd_iommu_disable_domain_device(source, iommu, devfn, pdev);
```
Inside `amd_iommu_setup_domain_device()` (`pci_amd_iommu.c:206-283`):
```c
    else if ( dte->pt_root != mfn_x(page_to_mfn(root_pg)) )
    {
        domid_t prev_domid = dte->domain_id;
        ...
            rc = amd_iommu_set_root_page_table(
                     dte, page_to_maddr(root_pg), domid,
                     hd->arch.amd.paging_mode, sr_flags);
        ...
        spin_unlock_irqrestore(&iommu->lock, flags);

        amd_iommu_flush_device(iommu, req_id, prev_domid);
    }
...
    if ( use_ats(pdev, iommu, ivrs_dev) && !pci_ats_enabled(pdev) )
    {
        if ( devfn == pdev->devfn )
            enable_ats_device(pdev, &iommu->ats_devices);

        amd_iommu_flush_iotlb(devfn, pdev, INV_IOMMU_ALL_PAGES_ADDRESS, 0);
    }
```
And `amd_iommu_flush_device()` (`xen/drivers/passthrough/amd/iommu_cmd.c:367-379`) sends only `INVALIDATE_DEVTAB_ENTRY` and `INVALIDATE_IOMMU_PAGES`—never `INVALIDATE_IOTLB_PAGES`.

Consequences (require `ats=1`):
- **Stale `source`-domain translations retained in device ATC after reassignment (`shown`):** Because `reassign_device()` does not call `amd_iommu_disable_domain_device()` when `!QUARANTINE_SKIP(target, pdev)`, `pci_ats_enabled(pdev)` remains `true` and `dte->i` remains `1`. Consequently, the condition `!pci_ats_enabled(pdev)` at `pci_amd_iommu.c:277` is false, and `amd_iommu_flush_iotlb(devfn, pdev, INV_IOMMU_ALL_PAGES_ADDRESS, 0)` at `:282` is skipped. Unless an external PCI FLR cleared the device's ATC, translated DMA requests issued using stale ATC entries from `source` (`dom0` or prior VM) remain accepted by the IOMMU (`dte->i == 1`) after the device is handed to `target` (or quarantined in `dom_io`).

### Preconditions under Qubes defaults
- Requires non-default Xen boot parameter `ats=1` (`ats_enabled` defaults to `false` in `xen/drivers/passthrough/ats.c:21`; not set in Qubes `GRUB_CMDLINE_XEN_DEFAULT`).
- Requires an AMD-Vi host with IOTLB capability, an ATS-capable PCIe device without `block_ats`, and a reassignment without an intervening PCI reset (`no_strict_reset=True`, or guest teardown/quarantine of a device with `unity_map` / `quarantine=scratch-page`).
- Note: Upstream XSA-442 (`5fc98b97084a`) explicitly recorded that ATS device IOTLB flushing was not covered because Xen does not security-support ATS.

### Decisive observation for a lab test
On an AMD-Vi host booted with `ats=1` and an ATS-capable PCIe device (with `no_strict_reset` or an IVRS unity map / `quarantine=scratch-page`), trace IOMMU command-buffer submissions during `reassign_device()`: observe `INVALIDATE_DEVTAB_ENTRY` and `INVALIDATE_IOMMU_PAGES` issued by `amd_iommu_flush_device()`, with zero `INVALIDATE_IOTLB_PAGES` commands sent because `pci_ats_enabled(pdev)` is already true.

### Duplicate search
- **Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, commit `119f9b8f47`):** Byte-identical to `r44`. Introduced when XSA-400 (`1fa6e9aa3623`, `"AMD/IOMMU: re-assign devices directly"`) removed the unconditional `amd_iommu_disable_domain_device()` call from `reassign_device()`. XSA-442 (`5fc98b97084a`) explicitly noted: *"Device I/O TLB flushing when ATS are enabled is not covered by the current change, as ATS usage is not security supported."* Never fixed.
- **`xsa-history.tsv`:** Related to `XSA-400` and `XSA-442` (known unaddressed ATS gap).
- **Tracker grep (`/srv/qubes-lab/tracker`):** No prior finding for `reassign_device` / `amd_iommu_setup_domain_device` ATS flush omission.

### Comparison with `r43`
`r43` (`xen/drivers/passthrough/amd/pci_amd_iommu.c:277-284,479-486`) has the exact same code and behavior.

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/drivers/passthrough/amd/pci_amd_iommu.c:reassign_device`:
  - `xen/drivers/passthrough/vtd/iommu.c:reassign_device_ownership` (`:2756-2848`) -> `domain_context_mapping_one` (`:1628-1630`): VT-d's in-place reassignment flushes context and IOMMU IOTLB DSI (`iommu_flush_iotlb_dsi`) without calling `dev_invalidate_iotlb()` either—a VT-d variant of the same non-default `ats=1` gap.
- `xenidx.py query --tree r44 "disable or flush PCI ATS device IOTLB on IOMMU domain reassignment"`:
  - `xen/drivers/passthrough/amd/iommu_cmd.c:amd_iommu_flush_iotlb` (`:279-310`) and `amd_iommu_flush_all_iotlbs` (`:312-327`): only called on p2m page flushes (`_amd_iommu_flush_pages`) and initial ATS enable (`pci_amd_iommu.c:282`), not from `amd_iommu_flush_device()`.

### Optional features, modes, and parameters
- **`ats_enabled` (`ats=` Xen cmdline):** Default `false` (`xen/drivers/passthrough/ats.c:21`; absent from Qubes `GRUB_CMDLINE_XEN_DEFAULT` in `qubes-anaconda/qubesos.conf:56`). Guest cannot change it.
- **`no_strict_reset`:** Per-device Qubes option (`qubes-core-admin/qubes/ext/pci.py`, default `False`; sometimes enabled by users for devices lacking FLR). Guest cannot change it.
- **`CONFIG_IOMMU_QUARANTINE_BASIC=y`:** Qubes default (`r44/xen/.config`); `!QUARANTINE_SKIP(dom_io, pdev)` still holds on deassignment for devices with IVRS `unity_map` (or if `iommu=quarantine=scratch-page` is configured).

### Ratings
- `defect: medium` — In-place reassignment leaves `dte->i == 1` and `ATS_ENABLE == 1` without invalidating the device's ATC, violating domain isolation when `ats=1`.
- `trigger under Qubes defaults: low` — Requires non-default Xen boot parameter `ats=1` (explicitly unsupported by Xen and disabled by default in Qubes).

---

## LEAD X44-0158-05 | xen/drivers/passthrough/amd/pci_amd_iommu.c:462 | `reassign_device()` never sets `untrusted_msi = true` under `CONFIG_PV` when `!iommu_intremap`

### Path from attacker to line
1. Host runs AMD-Vi with `iommu_intremap == iommu_intremap_off` (either via `iommu=no-intremap` or because interrupt remapping failed to initialize while `force_iommu` is false).
2. A PCI device is assigned to an untrusted driver domain (`sys-net`/`sys-usb`): `XEN_DOMCTL_assign_device` -> `assign_device()` (`pci.c:1633`) -> `amd_iommu_assign_device()` (`pci_amd_iommu.c:532`) -> `reassign_device()` (`pci_amd_iommu.c:462-520`).
3. Inside `amd_iommu_setup_domain_device()` (`pci_amd_iommu.c:194`), `dte->iv = iommu_intremap;` writes `0`, so the AMD IOMMU passes MSI memory writes from that device through to the host LAPIC untranslated.
4. When a PV64 domain (dom0 or a PV64 Linux stubdom; `CONFIG_PV=y` in Qubes) runs on the host and takes vector `0x80` (`entry_int80` in `xen/arch/x86/x86_64/entry.S:464-468`), Xen checks `cmpb $0, untrusted_msi(%rip)` before calling `check_for_unexpected_msi(0x80)`.

### What the attacker controls and what goes wrong
In Intel VT-d `reassign_device_ownership()` (`xen/drivers/passthrough/vtd/iommu.c:2768-2777`):
```c
#ifdef CONFIG_PV
        /*
         * Devices assigned to untrusted domains (here assumed to be any domU)
         * can attempt to send arbitrary LAPIC/MSI messages. We are unprotected
         * by the root complex unless interrupt remapping is enabled.
         */
        if ( !iommu_intremap && !is_hardware_domain(target) &&
             !is_system_domain(target) )
            untrusted_msi = true;
#endif
```
In AMD `reassign_device()` (`pci_amd_iommu.c:462-520`), `untrusted_msi` is never set anywhere in `xen/drivers/passthrough/amd/`.

Consequences (only when `iommu_intremap == iommu_intremap_off` and `CONFIG_PV=y`):
- **Missing CVE-2011-1898 / unexpected-MSI mitigation on PV `int $0x80` (`shown`):** Because `untrusted_msi` remains `false`, `entry.S:464-468` skips `check_for_unexpected_msi(0x80)` (`BUG_ON(apic_isr_read(0x80))` at `xen/arch/x86/apic.c:1458-1461`). An untrusted passthrough device able to emit raw MSI writes targeting vector `0x80` (possible whenever `dte->iv == 0`) can trigger `entry_int80` on a CPU running a PV64 domain (dom0 or PV64 stubdom) without Xen detecting the unexpected hardware interrupt in the LAPIC ISR.

### Preconditions under Qubes defaults
- Host uses AMD-Vi with `CONFIG_PV=y` (true in Qubes `r44/xen/.config`; PV64 dom0 and PV64 Linux stubdomains run by default).
- Requires `iommu_intremap == iommu_intremap_off` while `iommu_enabled == true` (by default `iommu_intremap = iommu_intremap_full` in `xen/drivers/passthrough/x86/iommu.c:38`; this only becomes `off` if `iommu=no-intremap` is passed on the boot cmdline, or if AMD interrupt remapping init fails while `force_iommu` is `false`—note Qubes `GRUB_CMDLINE_XEN_DEFAULT` in `qubes-anaconda/qubesos.conf:56` does not pass `iommu=force`).
- Requires a compromised driver domain (`sys-net`/`sys-usb`) whose passthrough PCI device can generate arbitrary MSI writes (e.g., forged write to `0xfee00000` LAPIC range when `dte->iv == 0`).

### Decisive observation for a lab test
On an AMD-Vi host booted with `iommu=no-intremap`, assign a PCI device to an HVM/PVH domU via `xl pci-attach` / `XEN_DOMCTL_assign_device` and inspect Xen's `untrusted_msi` symbol (or trace `entry_int80` on a PV64 dom0/stubdom): observe `untrusted_msi` remains `0` on AMD-Vi, whereas the identical setup on Intel VT-d sets `untrusted_msi = 1`.

### Duplicate search
- **Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, commit `119f9b8f47`):** Byte-identical to `r44`. Commit `9cf1318a32` (2023, `"x86/iommu: make code addressing CVE-2011-1898 no VT-d specific"`) moved `untrusted_msi` to `xen/drivers/passthrough/x86/iommu.c:48` and explicitly noted: *"Although AMD iommus with interrupt remapping disabled are also affected, this case is not handled yet."* No follow-up commit ever added it to `pci_amd_iommu.c`.
- **`xsa-history.tsv`:** No XSA covers AMD `untrusted_msi`.
- **Tracker grep (`/srv/qubes-lab/tracker`):** No prior finding for AMD `untrusted_msi`.

### Comparison with `r43`
`r43` (`xen/drivers/passthrough/amd/pci_amd_iommu.c:464-522`) has the exact same omission.

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/drivers/passthrough/amd/pci_amd_iommu.c:reassign_device`:
  - `xen/drivers/passthrough/vtd/iommu.c:reassign_device_ownership` (`:2768-2777`): sets `untrusted_msi = true` under `#ifdef CONFIG_PV` when `!iommu_intremap && !is_hardware_domain(target) && !is_system_domain(target)`.
  - `xen/drivers/passthrough/pci.c:assign_device` (`:1593-1677`): does not set `untrusted_msi` in generic PCI code (so AMD never sets it).

### Optional features, modes, and parameters
- **`CONFIG_PV=y`:** Enabled by default in Qubes (`r44/xen/.config`; dom0 and Linux stubdomains are PV64). Guest cannot change it.
- **`iommu_intremap`:** Default `iommu_intremap_full` (`xen/drivers/passthrough/x86/iommu.c:38`). Guest cannot change it.
- **`force_iommu`:** Default `false` (`xen/drivers/passthrough/iommu.c`; Qubes `GRUB_CMDLINE_XEN_DEFAULT` in `qubes-anaconda/qubesos.conf:56` does not set `iommu=force`). Guest cannot change it.

### Ratings
- `defect: medium` — Confirmed incomplete CVE-2011-1898 parity gap on AMD-Vi (explicitly documented as unhandled in commit `9cf1318a32`, leaving `untrusted_msi == false` when `!iommu_intremap`).
- `trigger under Qubes defaults: low` — Interrupt remapping (`iommu_intremap`) is enabled by default on AMD-Vi; only reachable if `iommu=no-intremap` is configured or interrupt remapping fails to initialize without `iommu=force`.
