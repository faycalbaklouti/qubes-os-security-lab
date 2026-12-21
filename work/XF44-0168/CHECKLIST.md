# Bug-Class Checklist: X44-0168

Chunk: `X44-0168` (`r44`, class `G`, 927 lines, 22 functions)
Files: `xen/drivers/passthrough/vtd/quirks.c:1-637`, `xen/drivers/passthrough/vtd/utils.c:1-290`

## Scope Reachability Check (`scope.tsv` vs Code)

`scope.tsv` describes both `vtd/quirks.c` and `vtd/utils.c` with the generic passthrough note:
`PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device`.

Checked against `r44`:
- Neither file contains pirq/MSI binding, EOI handling, MSI-X table write emulation, or device interrupt injection.
- In `vtd/quirks.c`, 10 of 17 functions are boot-only (`__init`: `cantiga_b3_errata_init`, `snb_errata_init`, `map_igd_reg`, `parse_snb_timeout`, `tylersburg_intremap_quirk`, `platform_quirks_init`, `quirk_iommu_caps`) or boot/dom0-S3-only (`is_igd_vt_enabled_quirk`, `is_azalia_tlb_enabled`), plus 2 functions gated on `snb_igd_timeout != 0` (`snb_vtd_ops_preamble`, `snb_vtd_ops_postamble`). The paths triggered by a driver domain (`sys-net`/`sys-usb`) are:
  - `vtd_ops_preamble_quirk`, `vtd_ops_postamble_quirk`, and `cantiga_vtd_ops_preamble` via `iommu_flush_iotlb` on driver-domain memory/grant hypercalls;
  - `me_wifi_quirk` and `map_me_phantom_function` via `domain_context_mapping_one` and `domain_context_unmap_one` during Wi-Fi assignment, deassignment, and driver-domain teardown (`pci_release_devices`);
  - `pci_vtd_quirk` installs XSA-36/XSA-59 chipset error-masking workarounds defending against driver-domain DMA/UR faults, though guests do not call it directly.
- In `vtd/utils.c`, 3 of 5 functions are boot/dom0-S3-only (`disable_pmr`), boot-only (`print_iommu_regs`), or dom0 debug keyhandler-only (`vtd_dump_iommu_info`, key `'V'`). Only `print_vtd_entries` and its helper `get_level_index` are triggered by driver-domain DMA faults (via `iommu_page_fault_do_one`), and only when `iommu_verbose` is enabled.

## Per-Class Review

### a. Sizes, counts, and indices from a guest
- Checked `quirks.c`:
  - `cantiga_vtd_ops_preamble` (`quirks.c:219`), `snb_vtd_ops_preamble` (`quirks.c:250-265`), `snb_vtd_ops_postamble` (`quirks.c:278-279`): fixed MMIO offsets `0x2050`, `0x2054`, `0x20A4`, `0x22AC`, `0x2700` inside the `0x3000`-byte `ioremap` created by `map_igd_reg` (`quirks.c:199`).
  - `parse_snb_timeout` (`quirks.c:312-332`): boot-only `custom_param` (`__init`); `int t = simple_strtoul(...)` followed by `snb_igd_timeout = MILLISECS(t)` can truncate values above 4294 ms into `unsigned int`, affecting only host boot cmdline.
  - `is_azalia_tlb_enabled` (`quirks.c:115-164`): checks `drhd->scope.devices_cnt != 1` before indexing `drhd->scope.devices[0]`; host ACPI DMAR data only.
  - `tylersburg_intremap_quirk` (`quirks.c:344-371`): fixed `bus < 0x100` loop at boot.
  - `pci_vtd_quirk` (`quirks.c:534-612`): PCI extended capability offsets come from `pci_find_{,next_}ext_capability` on Intel host bridges/root ports; DMIBAR `pa` masks bits 12..38 and maps `PAGE_SIZE`, setting bit `0x1c8 * 8 + 20` within `PAGE_SIZE`.
- Checked `utils.c`:
  - `print_iommu_regs` (`utils.c:63-68`): checks `cap_fault_reg_offset(cap) < PAGE_SIZE`; `cap_fault_reg_offset` is 16-byte aligned, so `+ 8` stays inside `PAGE_SIZE`.
  - `get_level_index` (`utils.c:82-88`): caller `print_vtd_entries` restricts `level` to `3` or `4` (`utils.c:134-135`) and decrements down to `1` (`utils.c:154`), shifting by 0..27 bits and masking with `LEVEL_MASK` (`0x1ff`), always yielding `0..511`.
  - `print_vtd_entries` (`utils.c:90-155`): `bus` (`PCI_BUS(source_id)`) and `devfn` (`PCI_DEVFN(source_id)`) are `0..255` from `u16 source_id` in `iommu_page_fault_do_one` (`vtd/iommu.c:998`), indexing 256-entry 4 KiB root and context tables. `l_index` is `0..511` in a 512-entry `u64` page. `val = dma_pte_addr(pte)` (`utils.c:153`) is passed to `map_vtd_domain_page` without checking `mfn_valid`.
  - `vtd_dump_iommu_info` (`utils.c:191-233, 263-278`): dom0-only debug keyhandler `'V'`; `nr_entry = 1 << ((irta & 0xF) + 1)` (`2..65536`), `GET_IREMAP_ENTRY` maps one page per `1 << IREMAP_ENTRY_ORDER` entries.
- Leads produced: `X44-0168-03` (unvalidated MFN from concurrent page-table UAF in `print_vtd_entries`).

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in both files:
  - `quirks.c:119`: `drhd->scope.devices[0]` (constant index 0, boot/S3 only).
  - `utils.c:110-118`: `root_entry[bus]` where `bus = PCI_BUS(source_id)` comes from hardware fault record (`0..255`, exact width of table).
  - `utils.c:122-132`: `ctxt_entry[devfn]` where `devfn = PCI_DEVFN(source_id)` (`0..255`, exact width of table).
  - `utils.c:145`: `l[l_index]` where `l_index = gmfn & LEVEL_MASK` (`0..511`, exact width of 512-entry table; masked by `0x1ff`, no conditional bounds branch to speculate past).
  - `utils.c:213`: `iremap_entries[i % (1 << IREMAP_ENTRY_ORDER)]` and `utils.c:252`: `mp_ioapics[apic]` (dom0-only keyhandler `'V'`, bounded loop counters).
- Leads produced: none.

### c. Guest memory double fetch / `copy_from_guest` / `copy_to_guest` / handles
- Neither `quirks.c` nor `utils.c` accesses guest virtual memory or calls `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`.
- Related hardware/table double-reads checked:
  - `quirks.c:450, 474` (`me_wifi_quirk`): re-reads live PCI config Vendor/Device ID (`pci_conf_read32(PCI_SBDF(0, bus, devfn), 0)`) from a guest-assigned PCIe Wi-Fi device at unmap/reassignment time instead of consulting cached quirk state from assignment time.
  - `utils.c:110-118` and `utils.c:122-132` (`print_vtd_entries`): reads `root_entry[bus]` three times and `ctxt_entry[devfn]` three times (`lo` at line 122, `context_present` at line 125, `context_address_width` at line 132) without holding `iommu->lock` or snapshotting the entry into a local copy.
- Leads produced: `X44-0168-01`, `X44-0168-03`.

### d. Locking, lock order, RCU, races with vCPU/domain teardown, use after free
- Checked `quirks.c`:
  - `igd_lock` (`quirks.c:64, 171, 291, 308`): initialized in `snb_errata_init` via `platform_quirks_init` (`vtd/iommu.c:2640`) before `init_vtd_hw` (`vtd/iommu.c:2734`). Acquired in `vtd_ops_preamble_quirk` and released in `vtd_ops_postamble_quirk` under the same boot-immutable `snb_igd_timeout != 0` guard. All 5 call sites in `vtd/iommu.c` (`634/640`, `651/657`, `677/683`, `862/877`, `889/901`) strictly pair preamble and postamble with no intermediate `return` paths and acyclic lock order (`p2m_lock -> igd_lock -> register_lock/qinval_lock`).
  - `me_wifi_quirk` / `map_me_phantom_function` (`quirks.c:410-495`): called with `pcidevs_lock` held (`vtd/iommu.c:1513, 1869`) and `iommu->lock` already released (`vtd/iommu.c:1626, 1915`). However, skipping `map_me_phantom_function(..., UNMAP_ME_PHANTOM_FUNC)` when live `pci_conf_read32` returns `0xffffffff` leaves `00:03.7`/`00:16.7` pointing at freed VT-d/EPT page tables after domain teardown (IOMMU page-table use-after-free).
- Checked `utils.c`:
  - `disable_pmr` (`utils.c:32-50`): holds `iommu->register_lock` across write and `IOMMU_WAIT_OP` (`val` is read before lock at line 37, boot/S3 single-threaded only).
  - `print_vtd_entries` (`utils.c:90-155`): runs in the `do_iommu_page_fault` tasklet without `iommu->lock`, `hd->arch.mapping_lock`, `p2m_lock`, or a domain reference. Races with concurrent `domain_context_mapping_one` / `domain_context_unmap_one`, `iommu_free_pgtables`, and `p2m_free_ptp` / domain teardown, allowing use-after-free reads of freed VT-d/EPT page-table pages and dereferencing attacker-controlled physical addresses via `map_vtd_domain_page`.
  - `vtd_dump_iommu_info` (`utils.c:157-281`): dom0-only debug keyhandler `'V'`; reads IRTEs without `iommu->intremap.lock` and reads IOAPIC register 1 with `__io_apic_read` without `ioapic_lock` (dom0-only).
- Leads produced: `X44-0168-01`, `X44-0168-03`.

### e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU, grants)
- Checked both files for any page, domain, RCU, or grant reference manipulation:
  - Neither `quirks.c` nor `utils.c` directly calls `get_page`, `put_page`, `get_domain`, `put_domain`, `rcu_lock_domain*`, or grant helpers.
  - `map_me_phantom_function` delegates to `domain_context_mapping_one` / `domain_context_unmap_one` which manage `prev_dom` RCU references internally (`vtd/iommu.c:1532-1534, 1563, 1583, 1675`).
  - `print_vtd_entries` (`utils.c:108-154`) calls `map_vtd_domain_page` / `unmap_vtd_domain_page` balanced on every return path (`113`, `119`, `127`, `133`, `146`), and `vtd_dump_iommu_info` (`utils.c:207, 235`) unmaps `iremap_entries` on page switch and loop exit. `pci_vtd_quirk` (`quirks.c:597-602`) balances `ioremap`/`iounmap`. `map_igd_reg` (`quirks.c:199`) creates a permanent boot-time mapping once.
  - Missing domain/page-table lifetime protection in `print_vtd_entries` is captured under class d (`X44-0168-03`).
- Leads produced: none additional (lifetime issue tracked in `X44-0168-03`).

### f. Error paths leaving state half-updated
- Checked `quirks.c`:
  - `map_me_phantom_function` (`quirks.c:410-434`): passes `drhd->iommu` without checking `drhd == NULL` (crash before any update or rollback). When `domain_context_mapping_one` for Wi-Fi calls `me_wifi_quirk` (`vtd/iommu.c:1651`) and `me_wifi_quirk` returns an error, `vtd/iommu.c:1653-1672` rolls back the Wi-Fi context entry. When `me_wifi_quirk` fails to match a wedged Wi-Fi device (`0xffffffff`) during `UNMAP_ME_PHANTOM_FUNC` (`vtd/iommu.c:1919`) or reassignment (`vtd/iommu.c:1651`), it returns `0` instead of unmapping/updating `00:03.7`/`00:16.7`, leaving the Wi-Fi device unmapped/reassigned while the ME phantom function stays mapped to the old domain.
  - `pci_vtd_quirk` (`quirks.c:497-614`): `vtd_resume()` (`vtd/iommu.c:3016-3053`) restores VT-d DMAR registers on S3 resume but never re-invokes `pci_vtd_quirk`, leaving chipset error-masking state un-restored after sleep.
- Checked `utils.c`:
  - `disable_pmr` (`utils.c:32-50`), `print_iommu_regs` (`utils.c:52-80`), `print_vtd_entries` (`utils.c:90-155`), `vtd_dump_iommu_info` (`utils.c:157-281`): no partial state mutations on error paths (`vtd_dump_iommu_info` omits NULL check on `ioapic_to_iommu()` at `utils.c:252`, dom0-only).
- Leads produced: `X44-0168-01`, `X44-0168-02`, `X44-0168-04`.

### g. Hypercall continuations, preemption, unbounded work
- Neither file implements hypercall continuations.
- Checked all loops for bounds and preemption:
  - `snb_vtd_ops_preamble` (`quirks.c:254-263`): busy-wait bounded by `start_time + snb_igd_timeout` (default `snb_igd_timeout == 0`, so loop is not reached by default).
  - `tylersburg_intremap_quirk` (`quirks.c:344`): fixed 256 iterations at boot.
  - `pci_vtd_quirk` (`quirks.c:538-548`): `pci_find_next_ext_capability` has an internal loop bound (480 caps) and only runs on Intel chipset devices.
  - `disable_pmr` (`utils.c:44`): `IOMMU_WAIT_OP` bounded by `DMAR_OPERATION_TIMEOUT` (1s), boot/S3 only.
  - `get_level_index` (`utils.c:84`) and `print_vtd_entries` (`utils.c:141-154`): bounded to at most 4 iterations (`level` in `{3, 4}`). However, `print_vtd_entries` uses bare unratelimited `printk()` (`utils.c:98, 110, 114, 123, 128, 137, 147`) unlike `iommu_page_fault_do_one`'s `XENLOG_G_WARNING`, allowing repeated unratelimited console logging if faults are spaced >10 ms apart to evade `pci_check_disable_device` (`pci.c:1192`) under `iommu=verbose`.
  - `vtd_dump_iommu_info` (`utils.c:200, 250, 263`): up to 65536 IRTEs without `process_pending_softirqs()`, dom0-only debug keyhandler `'V'`.
- Leads produced: `X44-0168-03` (secondary consequence: unratelimited `printk` under `iommu=verbose`).

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked both files for assertions/panics/crashes:
  - Zero direct `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` calls in `quirks.c` or `utils.c`.
  - Checked indirect calls:
    - `IOMMU_WAIT_OP` in `disable_pmr` (`utils.c:44`) calls `panic("DMAR hardware malfunction\n")` on hardware timeout (`vtd/dmar.h:134`), boot/S3 only.
    - `map_me_phantom_function` (`quirks.c:426, 430`) calls `domain_context_mapping_one` and `domain_context_unmap_one`. In `domain_context_mapping_one` (`vtd/iommu.c:1593-1597`), if a stale `00:03.7`/`00:16.7` context entry left behind by `me_wifi_quirk` has its old `did` reassigned to the new domain (`prev_dom == domain`), `ASSERT(lctxt.full == context->full)` fires in debug builds while release builds (`# CONFIG_DEBUG is not set`) silently skip updating the stale `pgd_maddr` and return `rc = !!pdev = 0`.
    - `map_me_phantom_function` (`quirks.c:426, 430`) can trigger a NULL pointer dereference crash (`drhd->iommu`) if `drhd == NULL`.
    - `print_vtd_entries` (`utils.c:143-145`) can trigger a Xen page fault / host crash by dereferencing an unmapped direct-map address read from a concurrently freed/recycled page-table page.
    - `vtd_dump_iommu_info` (`utils.c:252-254`): missing NULL check on `ioapic_to_iommu()` (dom0-only debug key `'V'`).
- Leads produced: `X44-0168-01`, `X44-0168-03`, `X44-0168-04`.

### i. Uninitialised data copied to a guest
- Neither `quirks.c` nor `utils.c` copies any structure or data buffer to guest memory.
- Checked `printk` outputs in `print_vtd_entries` (`utils.c:98-149`): prints to Xen console ring buffer only (readable by dom0, not unprivileged guests).
- Leads produced: none.

### j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- No 32-bit compat entry points exist in either file (`CONFIG_PV32` is unset in `xen/.config`).
- Checked PV / HVM / PVH differences:
  - Under Qubes defaults, `sys-net` and `sys-usb` are HVM domains with PV64 Linux stub domains (`virt_mode: hvm`). On Intel systems other than SandyBridge (`quirk_iommu_caps`), HVM domains share EPT and VT-d page tables (`iommu_hap_pt_share = true`, `xen/drivers/passthrough/iommu.c:61`).
  - In `print_vtd_entries` (`utils.c:141-154`), shared EPT/VT-d page tables mean concurrent EPT modifications (`ept_set_entry` / `p2m_free_ptp` / domain teardown) on other vCPUs race directly with the `do_iommu_page_fault` tasklet's lockless page-table walk.
  - In `me_wifi_quirk` (`quirks.c:436-495`), leaving `00:03.7`/`00:16.7` mapped past HVM/PVH domain teardown affects both dedicated VT-d tables (SandyBridge/CougarPoint where `quirk_iommu_caps` disables EPT sharing) and shared EPT/VT-d tables (Cantiga/Ironlake).
- Leads produced: `X44-0168-01`, `X44-0168-03`.

### k. XSM checks
- Checked all entry paths into `quirks.c` and `utils.c`:
  - `vtd_dump_iommu_info` (`utils.c:157`): reached via `XEN_SYSCTL_debug_keys`, gated by `xsm_sysctl(XSM_PRIV, ...)` (`xen/common/sysctl.c`), restricting it to dom0.
  - `pci_add_device` / `pci_remove_device` (`pci_vtd_quirk`, `me_wifi_quirk`): gated by `xsm_resource_plug_pci` / `xsm_resource_unplug_pci` (`XSM_PRIV`), dom0-only.
  - `XEN_DOMCTL_assign_device` / `deassign_device`: gated by `xsm_assign_device` (`XSM_PRIV`), dom0-only.
  - `XENPF_enter_acpi_sleep` (`vtd_resume` -> `is_igd_vt_enabled_quirk`, `is_azalia_tlb_enabled`, `disable_pmr`): gated by `xsm_platform_op` (`XSM_PRIV`), dom0-only.
  - Driver-domain reachable paths (`iommu_flush_iotlb` via memory/grant ops, `pci_release_devices` via domain teardown, `do_iommu_page_fault` via hardware DMA fault) are not privileged hypercalls requiring additional XSM checks; no missing `xsm_*` checks found.
- Leads produced: none.

### l. Chunk's own XSA history (`xsa-history.tsv`)
`xsa-history.tsv` lists four XSAs touching `xen/drivers/passthrough/vtd/quirks.c` (and none for `utils.c`):
1. **XSA-36 (`6890cebc6a98` + follow-ups):**
   - Added `tylersburg_intremap_quirk()` (`quirks.c:339-372`, boot-only `__init`, updated by `517a90d1ca` to cover steppings `< 0x22` on 5500/5520 and all steppings on X58, disabling `iommu_enable` when interrupt remapping is enabled). Checked completeness: runs once at boot and keeps `iommu_enable = false` permanently; complete.
   - `pci_vtd_quirk()` lines `517-523` (VT-d fault escalation mask `0x1AC` bit 31 on Tylersburg/JasperForest/SandyBridge-EP): NOT re-applied in `vtd_resume()` after S3 suspend/resume -> `X44-0168-02`.
2. **XSA-59 (`d061d200eb92` + 27 commits, including `5786718fba`, `d6cb14b34f`, `f8ecf31c31`, `1cc37ba8db`, `3e2331d271`, `cdc6204b77`):**
   - Masked PCIe Unsupported Request / Advisory Non-Fatal error signaling on server host bridges/root ports (`PCI_ERR_UNCOR_MASK`, `PCI_ERR_COR_MASK`, vendor AER cap, `XPUNCERRMSK` `0x20c` bit 4) and desktop/client host bridge `DMIBAR + 0x1c8` bit 20 (Nehalem through Skylake) in `pci_vtd_quirk()` (`quirks.c:525-613`).
   - Checked completeness: `5786718fba` moved `pci_vtd_quirk()` from boot-only to device setup time (`domain_context_mapping` and `intel_iommu_enable_device`), but `vtd_resume()` (`vtd/iommu.c:3016-3053`) never re-applies `pci_vtd_quirk()` after S3 suspend/resume, losing chipset config (`0x1AC`, vendor AER, `0x20c`) and `DMIBAR` MMIO (`0x1c8` bit 20) masking on resume -> `X44-0168-02`.
3. **XSA-304 (`6dacdcd439c1` + follow-ups):**
   - Added `quirk_iommu_caps()` (`quirks.c:616-637`) clearing VT-d superpage capability bits (`SLLPS`, bits 37:34) in `iommu->cap` on `INTEL_SANDYBRIDGE` (`6/0x2A`) and `INTEL_SANDYBRIDGE_X` (`6/0x2D`), preventing EPT/IOMMU page-table sharing on SandyBridge.
   - Checked completeness: `iommu->cap` is cached once in `iommu_alloc()` (`vtd/iommu.c:1279`) and not re-read in `vtd_resume()`, so the masked capability persists across S3 resume; complete.
4. **XSA-400 (`8f41e481b485` + follow-ups `eb19326a32`, `608394b906`):**
   - Converted `domain_context_mapping_one()`, `me_wifi_quirk()`, and `map_me_phantom_function()` to direct atomic reassignment (`mode` flags + `UNMAP_ME_PHANTOM_FUNC`) and fixed NULL `pdev` dereferences on `domain_context_mapping_one()` error paths (`608394b906`).
   - Checked completeness:
     - `map_me_phantom_function()` (`quirks.c:421-431`) still dereferences `drhd->iommu` without checking `drhd == NULL` (`X44-0168-04`).
     - `me_wifi_quirk()` (`quirks.c:450, 474`) still re-reads live PCI vendor/device ID from the guest-assigned Wi-Fi hardware during both reassignment (`domain_context_mapping_one`) and unmap (`domain_context_unmap_one`), allowing an unresponsive/wedged Wi-Fi device (`0xffffffff`) to bypass unmapping/reassignment of ME phantom function `00:03.7`/`00:16.7` and leave it pointing to freed page tables (`X44-0168-01`).
- Leads produced: `X44-0168-01`, `X44-0168-02`, `X44-0168-04`.
