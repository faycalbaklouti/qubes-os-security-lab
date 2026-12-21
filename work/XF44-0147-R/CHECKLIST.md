# Bug-Class Checklist — Chunk X44-0147 (`xen/arch/x86/msi.c:1-1443`, tree `r44`)

Scope note cross-check (`scope.tsv`): `xen/arch/x86/msi.c` is class `G`. The `scope.tsv` note covers passthrough pirq/MSI binding from the stub domain, EOI/MSI-X table writes from the HVM qube, and hardware interrupts. Code inspection confirms those paths and adds two paths not spelled out in the note: (1) `XEN_DOMCTL_bind_pt_irq` / `XEN_DOMCTL_unbind_pt_irq` (`XSM_DM_PRIV`) from the stub domain reaching `guest_mask_msi_irq()` (`msi.c:423`), and (2) dom0 PV `xen-pciback` config-space writes proxied for the stub domain (`pv/emul-priv-op.c:264`, `pv/ro-page-fault.c:332` -> `pci_conf_write_intercept()` -> `pci_msi_conf_write_intercept()` at `msi.c:1270`). Eight functions in the chunk (`msi_get_mask_bit`, `pci_prepare_msix`, `msi_free_irqs`, `pci_cleanup_msi`, `disable_msi`, `pci_disable_msi_all`, `pci_reset_msix_state`, `early_msi_init`) are restricted to dom0 (`XSM_PRIV`), debug keyhandlers, shutdown/crash, or `__init` boot.

---

### a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `msix_fixmap_alloc()` (`msi.c:50-66`) and `msix_fixmap_free()` (`msi.c:68-74`): bitmap scan is bounded to `[0, FIX_MSIX_MAX_PAGES)` (512); free checks `idx >= FIX_MSIX_IO_RESERV_BASE`; indices only come from `msix_fixmap_alloc()`.
- Checked `msix_get_fixmap()` (`msi.c:76-105`): `nr_page = (entry_paddr >> PAGE_SHIFT) - (table_paddr >> PAGE_SHIFT)` subtracts two 52-bit values and checks `nr_page < 0 || nr_page >= MAX_MSIX_TABLE_PAGES` (`msi.c:84`).
- Checked `msix_put_fixmap()` (`msi.c:107-129`): loop bounded by `MAX_MSIX_TABLE_PAGES` (9); note that passing `idx == 0` would match an unused `table_idx[i] == 0` slot and decrement `table_refcnt[i]` from 0 to -1, though current callers pass non-zero `virt_to_fix()` (`msi.c:562`) or non-zero `adj_access_idx` (`msi.c:1101,1106`).
- Checked `msi_set_mask_bit()` (`msi.c:333-334`), `msi_get_mask_bit()` (`msi.c:398-399`), `msi_capability_init()` (`msi.c:643`), and `pci_msi_conf_write_intercept()` (`msi.c:1310,1316-1317`):
  - `entry->msi_attrib.entry_nr` for MSI is bounded by `nvec <= dev->msi_maxvec`; `dev->msi_maxvec` is populated from read-only hardware `PCI_MSI_FLAGS_QMASK` (`drivers/passthrough/msi.c:33`, spec max 32; hardware values 6/7 would yield `msi_maxvec` 64/128 and negative `32 - dev->msi_maxvec`, not guest-controllable).
  - `pci_msi_conf_write_intercept()` (`msi.c:1316-1317`) uses signed `1 << pos`, which overflows signed `int` when `nvec == 32` and `pos == 31`.
- Checked `alloc_msi_entry()` (`msi.c:479-498`): uses `xmalloc_array(struct msi_desc, nr)`; callers pass either literal `1` (`msi.c:789`) or `nvec` validated to `[1, MAX_MSI_IRQS]` in `allocate_pirq()` (`irq.c:2943`) or forced to `1` in `allocate_and_map_msi_pirq()` (`irq.c:3031`).
- Checked `read_pci_mem_bar()` (`msi.c:665-739`): checks `bir < PCI_SRIOV_NUM_BARS` (`:689`), `vf >= 0`, `stride != 0` before `%` and `/` (`:688,696-700`), `vf < num_vf` (`:702`), `bir < limit` (`:724`), and `++bir < limit` for 64-bit BARs (`:732`).
- Checked `msix_capability_init()` (`msi.c:834-850,867-888`):
  - `msix->pba.last` at `msi.c:847-848` adds `BITS_TO_LONGS(msix->nr_entries) - 1` (count of `unsigned long`s, missing `* sizeof(long)`) to byte address `pba_paddr`, under-calculating the end PFN of a PBA that crosses a page boundary.
  - Note on PCIe alignment: `table_offset & ~PCI_MSIX_BIRMASK` is 8-byte aligned while each entry is 16 bytes; a hardware device with table offset ending in `0xff8` would place `base + PCI_MSIX_ENTRY_VECTOR_CTRL_OFFSET` (`+12`) into the adjacent fixmap page (`msi.c:885-888`), though `table_offset` is a read-only hardware register and not guest-controlled.
- Checked `__pci_enable_msix()` (`msi.c:1070`): `msi->entry_nr >= pdev->msix->nr_entries` compares signed `int` against `unsigned int`, so negative values promote to `>= 0x80000000U` and return `-EINVAL`.
- Checked `_pci_cleanup_msix()` (`msi.c:1093`): `if ( !--msix->used_entries )` decrements `unsigned int msix->used_entries` with no zero/underflow check; extra calls from `__pci_enable_msi()` -> `__pci_disable_msix()` drive it to `0` prematurely and then wrap `0` to `UINT_MAX`.
- Checked `pci_restore_msi_state()` (`msi.c:1354-1355,1410`): indexes `&irq_desc[irq]` and `&irq_desc[entry[++i].irq]` without checking `irq >= 0`; concurrent `map_domain_pirq()` can leave `entry[1..nvec-1].irq == -1` or set `msi_desc->irq = -1` (`irq.c:2283,2371`), causing negative indexing `&irq_desc[-1]`.
- Leads produced: `X44-0147R-01`, `X44-0147R-02`, `X44-0147R-08`.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing operations in `msi.c`:
  - `msix_fixmap_pages` (`msi.c:56,61,72`): loop index `i` and internal `idx - FIX_MSIX_IO_RESERV_BASE`; not guest-controlled indices.
  - `msix->table_refcnt[nr_page]` and `msix->table_idx[nr_page]` (`msi.c:88,93,97,100`): `nr_page` is derived from `entry_nr` (validated in `__pci_enable_msix:1070`), checked at `msi.c:84`, and followed by `spin_lock(&msix->table_lock)` (`msi.c:87`) before indexing.
  - `pdev->physfn.vf_rlen[bir]` (`msi.c:690,705`): `bir` comes from hardware PCI MSI-X capability register, not guest input.
  - `entry[i]` (`msi.c:219,552,623-633,1402-1410`): indexed by internal loop counter `i < nvec` or `entry->msi_attrib.entry_nr`.
  - `irq_desc[irq]` (`msi.c:1355,1410`): `irq` comes from Xen-owned `entry->irq` (the `-1` OOB issue is a locking/lifetime defect tracked under class a and d, not a speculative-bounds bypass).
- Leads produced: none.

### c. Guest memory double fetch and `copy_from_guest` / `copy_to_guest`
- Checked the entire chunk (`msi.c:1-1443`): no calls to `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`. All hypercall structures are copied into kernel stack variables in `xen/arch/x86/physdev.c` and `xen/common/domctl.c` before invoking functions in `msi.c`.
- Leads produced: none.

### d. Locking, lock ordering, RCU, teardown races, and use-after-free
- Checked `msix_fixmap_lock` (`msi.c:47,54,70`) and `msix->table_lock` (`msi.c:87,111`): lock order is consistently `msix->table_lock` -> `msix_fixmap_lock`; neither is taken in IRQ context. Both `set_fixmap_nocache()` and `clear_fixmap()` run under `msix->table_lock` with local IRQs enabled.
- Checked `pdev->msi_list` and `pdev->msix` synchronization across all callers:
  - Commit `4f78438b45` changed `physdev_map_pirq()` (`physdev.c:125`) from `pcidevs_lock()` to `read_lock(&d->pci_lock)` + `write_lock(&d->event_lock)` (`irq.c:3056`), while `msi_capability_init()` (`msi.c:646`), `msix_capability_init()` (`msi.c:901`), `__pci_enable_msi()` (`msi.c:1024`), and error-path `msi_free_irq()` (`irq.c:2284,2372` -> `msi.c:564-565`) add, mutate, unlink, and `xfree()` entries on `pdev->msi_list` without `pcidevs_lock()`.
  - Meanwhile `pci_conf_write_intercept()` (`arch/x86/pci.c:94` -> `pci_msi_conf_write_intercept()` `msi.c:1270`), `PHYSDEVOP_restore_msi[_ext]` (`physdev.c:569,585` -> `pci_restore_msi_state()` `msi.c:1328`), and `pci_prepare_msix()` (`msi.c:1164`) acquire only `pcidevs_lock()`, holding neither `d->pci_lock` nor `d->event_lock`. This allows concurrent list traversal/dereference/mutation and `xfree(entry)` UAF on `pdev->msi_list`, plus `irq_desc[-1]` indexing in `pci_restore_msi_state()`.
- Checked `_pci_cleanup_msix()` (`msi.c:1098-1116`) vs `xen/arch/x86/hvm/vmsi.c` (`get_adjacent_idx()`, `adjacent_read()`, `adjacent_write()` at `vmsi.c:229-327`):
  - `vmsi.c` reads `msix->adj_access_idx[adj_type]` and accesses `fix_to_virt(fixmap_idx)` holding only `rcu_read_lock(&msixtbl_rcu_lock)`.
  - `_pci_cleanup_msix()` calls `msix_put_fixmap()` (`clear_fixmap()` + `msix_fixmap_free()`) at `msi.c:1103,1108` *before* zeroing `msix->adj_access_idx[]` at `msi.c:1104,1109` and without RCU synchronization; when triggered while `msixtbl_entry` is still live via `__pci_enable_msi()` -> `__pci_disable_msix()`, concurrent HVM adjacent MMIO reads/writes can dereference an unmapped or reallocated fixmap page.
- Checked `msi_set_mask_bit()` (`msi.c:339-378`), `setup_msi_irq()` (`msi.c:509-521`), `__pci_disable_msix()` (`msi.c:1124-1151`), and `pci_msi_conf_write_intercept()` (`msi.c:1287-1291,1311-1318`):
  - `msi_set_mask_bit()` holds only per-IRQ `desc->lock` while reading/writing per-device `pdev->msix->host_maskall`, `pdev->msix->warned_*`, and performing an RMW sequence on PCI config register `msix_control_reg(pos)`, racing with concurrent `msi_set_mask_bit()` calls on other vectors of the same device and with `setup_msi_irq()` / `__pci_disable_msix()` / `pci_msi_conf_write_intercept()`.
  - `pci_msi_conf_write_intercept()` (`msi.c:1313-1315`) writes `entry->msi_attrib.guest_masked` and reads `host_masked` without `desc->lock`, racing on the same bitfield byte as `msi_set_mask_bit()` (`msi.c:382-383`).
- Leads produced: `X44-0147R-01`, `X44-0147R-02`, `X44-0147R-05`.

### e. Reference counts (leaks and underflows on every path)
- Checked `msix->table_refcnt[]` in `msix_get_fixmap()` (`msi.c:88-100`) and `msix_put_fixmap()` (`msi.c:120-125`): `msix_get_fixmap()` decrements back on `msix_fixmap_alloc()` error; every mapped `msi_desc` puts its fixmap in `msi_free_irq()` (`msi.c:561`) and `adj_access_idx` puts its fixmaps in `_pci_cleanup_msix()` (`msi.c:1103,1108`).
- Checked `msix->used_entries` across `msix_capability_init()` (`msi.c:970`), `_pci_cleanup_msix()` (`msi.c:1093`), `pci_prepare_msix()` (`msi.c:1168,1172`), `__pci_enable_msi()` (`msi.c:1024`), and `__pci_disable_msix()` (`msi.c:1153`):
  - `__pci_enable_msi()` calls `__pci_disable_msix(old_desc)` -> `_pci_cleanup_msix(dev->msix)` without unlinking `old_desc`, allowing one active MSI-X entry to decrement `msix->used_entries` arbitrarily many times — prematurely reaching `0` (removing `mmio_ro_ranges` protection and freeing `adj_access_idx` while active MSI-X entries remain) and then underflowing `unsigned int` `0` to `UINT_MAX`.
- Checked domain/page/grant refcounts: none directly manipulated in `msi.c`.
- Leads produced: `X44-0147R-01`.

### f. Error paths leaving state half-updated
- Checked `msix_capability_init()` (`msi.c:760,775,780-884`): sets `msix->host_maskall = 1` at line 775, then returns early on five error paths (`:784`, `:794`, `:828`, `:858`, `:883`) without restoring `msix->host_maskall = maskall`.
- Checked `__pci_enable_msi()` (`msi.c:1020-1027`): calls `__pci_disable_msix(old_desc)` (mutating hardware mask bit, `host_maskall`, `used_entries`, `mmio_ro_ranges`, `table`/`pba`, `adj_access_idx`) before calling `msi_capability_init()`, which can fail (`-ENODEV`, `dev->msi_maxvec`, `-ENOMEM`), leaving `old_desc` on `pdev->msi_list` and MSI-X state torn down or corrupted.
- Checked `__pci_enable_msix()` (`msi.c:1081-1088`): calls `__pci_disable_msi(old_desc)` before `msix_capability_init()` (which can fail) and without unlinking `old_desc`, leaving mixed `PCI_CAP_ID_MSI` and `PCI_CAP_ID_MSIX` entries on `pdev->msi_list`.
- Checked `__setup_msi_irq()` (`msi.c:532-540`) and `setup_msi_irq()` (`msi.c:507-522`): cleanly restores `desc->handler`, `desc->msi_desc`, and MSI-X control register on error.
- Checked `msi_capability_init()` (`msi.c:614-618`): returns `-ENOMEM` with MSI disabled on `alloc_msi_entry()` failure.
- Checked `pci_restore_msi_state()` (`msi.c:1363-1393`): on error mid-list, disables MSI-X or leaves earlier entries restored; dom0-only hypercall, though reachable when dom0 restores a stubdom-corrupted mixed list.
- Leads produced: `X44-0147R-01`, `X44-0147R-06`, `X44-0147R-07`.

### g. Hypercall continuations, preemption, and unbounded work
- Checked all loops in `msi.c`:
  - `msix_fixmap_alloc()` (`msi.c:55`): at most `FIX_MSIX_MAX_PAGES` (512) iterations.
  - `msix_put_fixmap()` (`msi.c:112`): at most `MAX_MSIX_TABLE_PAGES` (9) iterations.
  - `alloc_msi_entry()` (`msi.c:488`), `msi_free_irq()` (`msi.c:550`), `msi_capability_init()` (`msi.c:621`), `pci_msi_conf_write_intercept()` (`msi.c:1311`), `pci_restore_msi_state()` (`msi.c:1399`): at most `nvec <= 32` iterations.
  - `find_msi_entry()` (`msi.c:574`), `msi_free_irqs()` (`msi.c:1216`), `pci_restore_msi_state()` (`msi.c:1350`): bounded by the number of mapped pirqs for the device (`<= d->nr_pirqs`).
- No hypercall continuations or guest-controlled loop bounds in `msi.c`.
- Leads produced: none.

### h. `ASSERT()`-only checks (gone in release builds) and guest-reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- Checked all `ASSERT()` / `BUG()` / `BUG_ON()` / `domain_crash()` sites in `msi.c` (Qubes builds with `CONFIG_DEBUG` unset, so `ASSERT()` is compiled out):
  - `write_msi_msg()` (`msi.c:247` `BUG()`): only reached if `entry->msi_attrib.type` is neither `PCI_CAP_ID_MSI` nor `PCI_CAP_ID_MSIX` (unreachable for valid PCI `msi_desc`).
  - `msi_maskable_irq()` (`msi.c:310` `BUG_ON(!entry)`): both callers guarantee non-NULL `entry`.
  - `msi_set_mask_bit()` (`msi.c:323` `BUG_ON(!entry || !entry->dev)`) and `guest_mask_msi_irq()` (`msi.c:425` unconditional `desc->msi_desc->msi_attrib.host_masked`): reachable with `desc->msi_desc == NULL` by a stub domain calling `XEN_DOMCTL_unbind_pt_irq` (`hvm.c:611`) or `XEN_DOMCTL_bind_pt_irq` (`hvm.c:406`) with `irq_type = PT_IRQ_TYPE_MSI` on a permitted GSI pirq -> NULL pointer dereference before even reaching `msi_set_mask_bit()`.
  - `mask_msi_irq()` (`msi.c:413`) and `shutdown_msi_irq()` (`msi.c:438`) `BUG_ON(!(desc->status & IRQ_DISABLED))`: `msi_set_mask_bit()` receives `host = 1`, so `flag = true` and it always returns `true` for MSI/MSI-X.
  - `msix_capability_init()` (`msi.c:965` `domain_crash(d)`): crashes only the device's owner domain `d` (stubdom's own target) if `used_entries == 0` with `desc != NULL` and `table.first != 0`.
  - `__pci_disable_msi()` (`msi.c:1039`) and `__pci_disable_msix()` (`msi.c:1138`) `BUG_ON(list_empty(&dev->msi_list))`: callers hold `entry` on `dev->msi_list` until `msi_free_irq()`.
  - `pci_restore_msi_state()` (`msi.c:1359,1373` `ASSERT()`, `msi.c:1404` `BUG()`): `ASSERT(!type || type == entry->msi_attrib.type)` at `:1373` is compiled out in Qubes release builds; when a stubdom leaves mixed MSI + MSI-X entries on `pdev->msi_list`, `:1380` skips MSI-X setup and `memory_decoded()` check, allowing `:1404` `BUG()` if `!memory_decoded(pdev)` and `!host_masked && !guest_masked`. Also a TOCTOU window exists between `:1386` `memory_decoded()` and `:1401` `msi_set_mask_bit()`.
  - Note on dom0-only `pci_prepare_msix()` (`msi.c:1168`): dereferences `pdev->msix->used_entries` without checking `pdev->msix != NULL` (dom0-only `XSM_PRIV` bug; not guest-reachable).
- Leads produced: `X44-0147R-03`, `X44-0147R-06`.

### i. Uninitialised data copied to a guest (or used internally)
- Checked `msi.c`: no structures are copied to guests from `msi.c`.
- Checked `alloc_msi_entry()` (`msi.c:479-498`): uses `xmalloc_array()` (unzeroed) and leaves `msi_attrib`, `union`, `gvec`, and `msg` uninitialised.
  - `msi_capability_init()` (`msi.c:621-636`) and `msix_capability_init()` (`msi.c:890-899`) initialise all `msi_attrib` and `union` fields before linking `entry` onto `dev->msi_list`; `entry->msg` is initialised in `setup_msi_irq()` -> `write_msi_msg()` (`msi.c:190`).
  - However, under the locking mismatch with `physdev_map_pirq()` (`X44-0147R-02`), `pci_restore_msi_state()` can read `entry->msg` (`msi.c:1396`) before `setup_msi_irq()` runs, while `entry->msg` still holds uninitialised heap memory.
- Leads produced: `X44-0147R-02`.

### j. 32-bit compat translation; PV / HVM / PVH path differences; multi-vCPU state
- Checked `xen/.config`: `CONFIG_PV32` is not set in Qubes (`r44`), so 32-bit PV compat paths are not built.
- Checked PV64 stubdom vs HVM target interaction: under Qubes defaults (`qubes-core-admin/templates/libvirt/xen.xml:196-197`, `libxl_pci.c:1324-1435,1652-1656`), `sys-net` and `sys-usb` are HVM domains paired with a PV64 Linux stubdom (`currd->target == d`), which grants the stubdom `XSM_DM_PRIV` for `PHYSDEVOP_map_pirq`, `PHYSDEVOP_unmap_pirq`, `XEN_DOMCTL_bind_pt_irq`, `XEN_DOMCTL_unbind_pt_irq`, and `XEN_DOMCTL_memory_mapping`, plus `iomem_permission` on BAR pages, `irq_permission` on legacy INTx GSIs, and `xen-pciback` `allow_interrupt_control`.
- Checked multi-vCPU interactions: concurrent vCPUs of the stubdom (and between stubdom and HVM target or dom0 `xen-pciback`) trigger the locking races in `X44-0147R-01`, `X44-0147R-02`, and `X44-0147R-05`.
- Leads produced: `X44-0147R-01`, `X44-0147R-02`, `X44-0147R-03`, `X44-0147R-05`.

### k. XSM checks
- Checked every `xsm_*` check in `msi.c` and its entry points (`xen/.config` has `CONFIG_XSM` unset, using `xen/include/xsm/dummy.h`):
  - `pci_restore_msi_state()` (`msi.c:1344`): calls `xsm_resource_setup_pci(XSM_PRIV, ...)` — dom0 only (note `physdev.c:569,585` acquires `pcidevs_lock()` and calls `pci_get_pdev()` before calling `pci_restore_msi_state()`, which is outside this chunk and tracked in `XF44-0011`).
  - `pci_prepare_msix()` (`msi.c:1156`): gated in `physdev.c:519` by `xsm_resource_setup_pci(XSM_PRIV, ...)` — dom0 only.
  - `pci_enable_msi()` / `pci_disable_msi()` (`msi.c:1186,1204`): gated in `physdev.c:112,145` by `xsm_map_domain_pirq(XSM_DM_PRIV, d)` / `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` — intentionally allows stubdom on its target `d`.
  - `guest_mask_msi_irq()` (`msi.c:423`): reachable via `XEN_DOMCTL_bind_pt_irq` / `unbind_pt_irq` (`domctl.c:624,662`, `XSM_DM_PRIV` + `irq_access_permitted`), which lacks an MSI-type check on the IRQ (`X44-0147R-03`).
- Leads produced: `X44-0147R-03`.

### l. Chunk's own XSA history (`XSA-129`, `XSA-237`, `XSA-337`)
- Checked `XSA-129` (`aa7c1fdf9d`, tracking `guest_maskall` and `host_maskall` across `msi_set_mask_bit()` and `pci_msi_conf_write_intercept()`) and `XSA-237` (`a46126fec2` + series, checking `memory_decoded()` and falling back to `host_maskall` when memory decoding is off):
  - Fix is incomplete: both `msi_set_mask_bit()` (`msi.c:363`) and `__pci_disable_msix()` (`msi.c:1142`) check `!(control & PCI_MSIX_FLAGS_MASKALL)` instead of `!maskall` (`!pdev->msix->host_maskall`). When `guest_maskall` has already set hardware `PCI_MSIX_FLAGS_MASKALL` and `memory_decoded()` is false, Xen fails to latch `host_maskall = true`, allowing the guest to later clear `guest_maskall` and unmask a host-masked or freed MSI-X vector.
  - Furthermore, `msix_capability_init()` (`msi.c:775,780-884`) fails to restore `host_maskall` on early error exits, and `msi_set_mask_bit()` mutates `host_maskall` and `msix_control_reg` without a per-device lock.
- Checked `XSA-337` (`cb5e973086` + series, MSI-X table/PBA `mmio_ro_ranges` protection and removal of unsafe MMIO reads):
  - `mmio_ro_ranges` protection for `msix->table` and `msix->pba` is defeated by `_pci_cleanup_msix()` (`msi.c:1093`) combined with `__pci_enable_msi()` -> `__pci_disable_msix()` (`msi.c:1024,1153`), which removes the table and PBA from `mmio_ro_ranges` while MSI-X entries remain active and the device remains assigned to the guest.
  - `msix_capability_init()` (`msi.c:848`) under-calculates `msix->pba.last` by using `BITS_TO_LONGS()` without `* sizeof(long)`.
- Leads produced: `X44-0147R-01`, `X44-0147R-04`, `X44-0147R-05`, `X44-0147R-07`, `X44-0147R-08`.
