# Findings — Chunk X44-0142 (`xen/arch/x86/hvm/vmsi.c:1-1098`)

## LEAD X44-0142-01 | xen/arch/x86/hvm/vmsi.c:657 | Unvalidated stubdom gtable offset, alignment, and bounds in msixtbl_pt_register() bypass mmio_ro_ranges via adjacent_read()/adjacent_write()

- **Path from the attacker to the line:**
  1. PV64 stub domain (`XEN_DOMCTL_bind_pt_irq` hypercall) -> `do_domctl()` (`xen/common/domctl.c:539, 542`) -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:615-640`, authorized by `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` at `domctl.c:624`) -> `pt_irq_create_bind()` (`xen/drivers/passthrough/x86/hvm.c:282, 311-313`) -> `msixtbl_pt_register(d, info, pt_irq_bind->u.msi.gtable)` (`xen/arch/x86/hvm/vmsi.c:616, 657`) -> `add_msixtbl_entry(d, pdev, gtable, entry)` (`vmsi.c:585-599`).
  2. HVM guest MMIO read/write on the registered GPA page -> `hvm_mmio_internal()` / `hvm_io_intercept()` (`xen/arch/x86/hvm/intercept.c:243, 328`) -> `hvm_find_io_handler()` (`intercept.c:232`) -> `msixtbl_range()` (`vmsi.c:509-527`) and `hvm_process_io_intercept()` (`intercept.c:125, 191`) -> `msixtbl_read()` (`vmsi.c:347-353`) / `_msixtbl_write()` -> `msixtbl_write()` (`vmsi.c:420-426`) -> `adjacent_read()` (`vmsi.c:289-308`) / `adjacent_write()` (`vmsi.c:310-327`) -> `get_adjacent_idx()` (`vmsi.c:229-287`).

- **What the attacker controls and what goes wrong:**
  The stub domain supplies an arbitrary non-zero 64-bit `pt_irq_bind->u.msi.gtable` in `XEN_DOMCTL_bind_pt_irq`, and the HVM guest supplies MMIO `address`, `len` (`1, 2, 4, 8`), and `val`. Neither `pt_irq_create_bind()`, `msixtbl_pt_register()`, nor `add_msixtbl_entry()` validates that `PAGE_OFFSET(gtable)` matches the physical MSI-X table's page offset (`PAGE_OFFSET(table_paddr)`), that `gtable` is 16-byte (or even 8-byte) aligned, or that `gtable + entry->table_len` does not wrap 64-bit `unsigned long`:
  ```c
  /* xen/arch/x86/hvm/vmsi.c:594-598 */
  entry->table_len = pdev->msix->nr_entries * PCI_MSIX_ENTRY_SIZE;
  entry->pdev = pdev;
  entry->gtable = (unsigned long) gtable;
  list_add_rcu(&entry->list, &d->arch.hvm.msixtbl_list);
  ```
  ```c
  /* xen/arch/x86/hvm/vmsi.c:241-245, 305-307, 324-326 */
  if ( PFN_DOWN(addr) == PFN_DOWN(entry->gtable) && addr < entry->gtable )
      adj_type = ADJ_IDX_FIRST;
  else if ( PFN_DOWN(addr) == PFN_DOWN(entry->gtable + entry->table_len - 1) &&
            addr >= entry->gtable + entry->table_len )
      adj_type = ADJ_IDX_LAST;
  ...
  hwaddr = fix_to_virt(fixmap_idx) + PAGE_OFFSET(address);
  *pval = read_mmio(hwaddr, len);      /* adjacent_read */
  write_mmio(hwaddr, val, len);        /* adjacent_write */
  ```
  When dom0 `xen-pciback` prepares an MSI-X device (`PHYSDEVOP_prepare_msix` -> `msix_capability_init(pdev, NULL, NULL)` at `xen/arch/x86/msi.c:904-949`), Xen adds `msix->table.first .. msix->table.last` to `mmio_ro_ranges` (`msi.c:944`) specifically to prevent untrusted guests and stub domains from modifying the physical MSI-X table, and maps the first and/or last physical MSI-X table page into `msix->adj_access_idx[ADJ_IDX_FIRST]` (`PAGE_OFFSET(table_paddr) != 0`) and `msix->adj_access_idx[ADJ_IDX_LAST]` (`PAGE_OFFSET(table_paddr + msix->nr_entries * 16) != 0`, which holds whenever `nr_entries` is not a multiple of 256). Because `adjacent_read()` and `adjacent_write()` index the physical fixmap page using `PAGE_OFFSET(address)` while testing table membership against the unvalidated `entry->gtable`:
  - `shown`: If `PAGE_OFFSET(gtable)` differs from `PAGE_OFFSET(table_paddr)` (or if an unaligned `gtable` allows an aligned 4/8-byte access starting at `address < entry->gtable` to cross `entry->gtable`, or if `gtable > ULONG_MAX - table_len + 1` wraps `entry->gtable + entry->table_len` in `vmsi.c:244, 348, 421, 523`), guest MMIO accesses outside `[entry->gtable, entry->gtable + entry->table_len)` whose `PAGE_OFFSET(address)` falls inside the physical MSI-X table offsets execute `read_mmio()` in `adjacent_read()` directly against the hardware MSI-X table (even when PBA shares the same 4 KiB page, because `vmsi.c:271` gates the PBA check on `write`), disclosing physical MSI-X Message Address and Message Data words (host LAPIC IDs/vectors or physical IOMMU IRTE handles).
  - `shown`: On any device where the PBA does not share that 4 KiB physical page (`msix->table.last != msix->pba.first` / `msix->table.first != msix->pba.last`, `vmsi.c:271-275`), `adjacent_write()` executes `write_mmio()` directly to the physical hardware MSI-X table entries, bypassing `mmio_ro_ranges` (`msi.c:944`) and overwriting physical Vector Control mask bits (defeating `msi_attrib.host_masked` and `host_maskall`), Message Address, and Message Data in hardware.
  - `inferred`: Clearing hardware mask bits on a vector Xen masked (`host_masked = 1`) permits an unbounded physical IRQ storm (host denial of service); reprogramming physical Message Address/Data permits arbitrary host interrupt vector injection if IOMMU interrupt remapping is disabled/absent, or arbitrary IRTE handle/fault traffic under interrupt remapping.
  - `shown`: Any `gtable` that is not 16-byte aligned (including PCIe-legal 8-byte-aligned table offsets or arbitrary misaligned `gtable`) causes `offset = address & (PCI_MSIX_ENTRY_SIZE - 1)` in `msixtbl_read()` (`vmsi.c:358`), `msixtbl_write()` (`vmsi.c:435`), and `msixtbl_range()` (`vmsi.c:547, 564`) to misclassify `msi_ad[0..2]` accesses as `PCI_MSIX_ENTRY_VECTOR_CTRL_OFFSET` (`12`) and vice versa.

- **Preconditions under Qubes defaults:**
  - Compromised PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, or any HVM PCI-passthrough qube's device model) plus MMIO read/write from its HVM guest (or stubdom writing via target HVM memory/emulation).
  - An assigned MSI-X PCI device whose table does not both start and end on 4 KiB page boundaries (`nr_entries % 256 != 0` or `PAGE_OFFSET(table_paddr) != 0`; true of almost all real NIC, USB xHCI, Wi-Fi, and NVMe devices). For `adjacent_write()`, the physical PBA must reside on a different 4 KiB page or BAR than the targeted first/last MSI-X table page (standard on e.g. Intel 82574L/e1000e, Intel AX210, and most xHCI controllers; `adjacent_read()` works even when PBA shares the page).
  - Default Qubes XSM (`# CONFIG_XSM is not set`, `xen/include/xsm/dummy.h:470-475` `XSM_DM_PRIV` allows stubdom `XEN_DOMCTL_bind_pt_irq`). Note: even with FLASK XSM enabled, a device-model stubdom is granted `XEN_DOMCTL_bind_pt_irq` on its target HVM domain.
  - What could not be established from source alone: whether any shipped Qubes hardware lacks IOMMU interrupt remapping (which determines whether direct hardware MSI-X Message Address/Data writes escalate from host IRQ-storm/IR-fault DoS + host info leak to arbitrary host vector injection).

- **Decisive observation a lab test should look for:**
  On an HVM domain with an assigned MSI-X PCI device (where dom0 `xen-pciback` has run `PHYSDEVOP_prepare_msix` so `msix->adj_access_idx[ADJ_IDX_LAST]` is non-zero and PBA is on another page), when `XEN_DOMCTL_bind_pt_irq` binds an MSI-X pirq with `gtable` shifted within the page relative to `table_paddr`, a guest MMIO read at an adjacent GPA whose `PAGE_OFFSET` lands on physical entry 0 returns the physical `0xfee...` MSI-X Message Address / Message Data instead of `~0UL`, and a guest MMIO write to that GPA modifies the physical MSI-X table entry in hardware despite the PFN being present in `mmio_ro_ranges`.

- **Duplicate search:**
  - `git log --no-patch --oneline -L 229,327:xen/arch/x86/hvm/vmsi.c` and `-L 616,685:xen/arch/x86/hvm/vmsi.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `83d55dca3a`): `get_adjacent_idx`, `adjacent_read`, and `adjacent_write` were introduced in `b2cd07a044` (*"x86/hvm: Allow access to registers on the same page as MSI-X table"*) and refactored only cosmetically in `eb627dd6ea` (`read_mmio`/`write_mmio`); `msixtbl_pt_register` still performs no validation on `gtable`. Unfixed upstream.
  - `xsa-history.tsv`: only `XSA-112` (`c5397354b998`, `REP MOVS` NULL `entry` deref), unrelated.
  - Tracker grep (`/srv/qubes-lab/tracker` and `JUDGE-QUEUE`): no advisory, proof, or earlier lane reports unvalidated `gtable` page-offset aliasing into `adjacent_read`/`adjacent_write` (`EXP-U39/covered-clean.md:44` and `EXP-U55/covered-clean.md:38-41` marked `get_adjacent_idx`/`adjacent_read`/`adjacent_write` clean, overlooking both `xen-pciback`'s unconditional `PHYSDEVOP_prepare_msix` and stubdom-controlled `PAGE_OFFSET(gtable)`). New finding.

- **Comparison with `r43`:**
  `trees/r43/xen/arch/x86/hvm/vmsi.c` has identical `msixtbl_pt_register` (`657-726`), `add_msixtbl_entry` (`626-640`), and `get_adjacent_idx` (`229-287`) logic; `adjacent_read` (`289-329`) and `adjacent_write` (`331-369`) inline the `switch (len)` `readb/w/l/q` and `writeb/w/l/q` calls instead of `read_mmio`/`write_mmio`, with the exact same bug.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/hvm/vmsi.c:get_adjacent_idx -k 12` and `xenidx.py query --tree r44 "MSI-X table adjacent MMIO access via fixmap index" -k 12`.
  - Checked hits:
    - `xen/drivers/vpci/msix.c:adjacent_handle` (`263-278`), `adjacent_read` (`280-348`), `adjacent_write` (`418-476`): NOT affected because vPCI computes guest table bounds from the hardware MSI-X capability offset (`VMSIX_ADDR_IN_RANGE`, `vmsix_table_addr` in `drivers/vpci/private.h:116-120`), so guest and physical `PAGE_OFFSET` are locked together, and `vpci` is restricted to PVH dom0 on x86.
    - `xen/arch/x86/msi.c:msix_get_fixmap` (`76-105`): validates `nr_page >= 0 && nr_page < MAX_MSIX_TABLE_PAGES` under `msix->table_lock`.

- **Optional features / parameters and Qubes defaults:**
  - HVM PCI passthrough with PV64 stub domain: enabled by default for `sys-net` and `sys-usb` (`virt_mode = hvm` when PCI devices are attached in `qubes-core-admin`, device model in Linux stubdom via `libxl`). Guest cannot change `virt_mode`.
  - `PHYSDEVOP_prepare_msix`: called unconditionally by dom0 Linux `xen-pciback` (`drivers/xen/xen-pciback/pci_stub.c:431-442`, `pcistub_init_device`) whenever `dev->msix_cap` is non-zero; guest/stubdom cannot disable this preparation, and Xen enforces it (`xen/arch/x86/msi.c:962-965`).
  - `CONFIG_XSM`: disabled in Qubes `xen/.config` (`# CONFIG_XSM is not set`); `XSM_DM_PRIV` in `dummy.h:470-475` grants `XEN_DOMCTL_bind_pt_irq` to the stub domain.
  - IOMMU interrupt remapping (`iommu_intremap`): enabled by default in Xen (`xen/drivers/passthrough/iommu.c`) when hardware VT-d / AMD-Vi supports it; guest cannot change it.

- **Ratings:**
  - `defect: high` — `msixtbl_pt_register()` trusts an untrusted device-model `gtable` GPA without checking alignment, overflow, or `PAGE_OFFSET` equivalence with the physical MSI-X table, directly breaking `mmio_ro_ranges` isolation of physical MSI-X tables in `adjacent_read()` and `adjacent_write()`.
  - `trigger under Qubes defaults: high` — default `sys-net` and `sys-usb` run as HVM domains with a PV64 stub domain (`XSM_DM_PRIV`) and `xen-pciback` always populates `adj_access_idx` via `PHYSDEVOP_prepare_msix` for MSI-X devices whose table does not end on a page boundary.

---

## LEAD X44-0142-02 | xen/arch/x86/hvm/vmsi.c:260 | Unsynchronized msix->adj_access_idx fixmap access in get_adjacent_idx(), adjacent_read(), and adjacent_write() races with _pci_cleanup_msix() clear_fixmap()

- **Path from the attacker to the line:**
  1. Reader/writer vCPU (HVM guest MMIO trap on an adjacent byte of an MSI-X table page): `hvm_process_io_intercept()` (`xen/arch/x86/hvm/intercept.c:125, 191`) -> `msixtbl_read()` (`xen/arch/x86/hvm/vmsi.c:341, 350`) / `msixtbl_write()` (`vmsi.c:414, 423`) -> `adjacent_read()` (`vmsi.c:300-307`) / `adjacent_write()` (`vmsi.c:319-326`) -> `get_adjacent_idx()` (`vmsi.c:260, 286`).
  2. Concurrent teardown vCPU (compromised PV64 stub domain):
     - Path A (live device): `PHYSDEVOP_map_pirq` (`MAP_PIRQ_TYPE_MSI`, `table_base == 0`, `xen/arch/x86/physdev.c:112, 126`, `XSM_DM_PRIV`) -> `__pci_enable_msi()` (`xen/arch/x86/msi.c:1020-1025`) -> `__pci_disable_msix()` (`msi.c:1153`) -> `_pci_cleanup_msix()` (`msi.c:1093`, decrementing the `PHYSDEVOP_prepare_msix` reference without unlinking the MSI-X `msi_desc`), followed by `PHYSDEVOP_unmap_pirq` (`physdev.c:145, 161`, `XSM_DM_PRIV`) -> `unmap_domain_pirq()` (`xen/arch/x86/irq.c:2458`) -> `pci_disable_msi()` -> `__pci_disable_msix()` -> `_pci_cleanup_msix()` (`msi.c:1093, 1101-1110`) -> `msix_put_fixmap()` (`msi.c:120-125`, `clear_fixmap(idx); msix_fixmap_free(idx);`).
     - Path B (device release with leaked `msixtbl_entry` from `X44-0142-05`): dom0 `PHYSDEVOP_release_msix` (`physdev.c:513, 522`) -> `pci_prepare_msix(..., true)` (`msi.c:1172`) -> `_pci_cleanup_msix()`.

- **What the attacker controls and what goes wrong:**
  `msixtbl_read()` and `msixtbl_write()` hold only `rcu_read_lock(&msixtbl_rcu_lock)` while calling `adjacent_read()` / `adjacent_write()`:
  ```c
  /* xen/arch/x86/hvm/vmsi.c:260, 286, 300-307 */
  if ( !msix->adj_access_idx[adj_type] )
      ...
  return msix->adj_access_idx[adj_type];
  ...
  fixmap_idx = get_adjacent_idx(entry, address, false);
  if ( !fixmap_idx )
      return;
  hwaddr = fix_to_virt(fixmap_idx) + PAGE_OFFSET(address);
  *pval = read_mmio(hwaddr, len);
  ```
  Meanwhile `_pci_cleanup_msix()` (`xen/arch/x86/msi.c:1101-1110`) unmaps and frees the fixmap index *before* clearing `msix->adj_access_idx[...]` and without waiting for an `msixtbl_rcu_lock` grace period, while `adjacent_read()` / `adjacent_write()` do not take `msix->table_lock` or `pcidevs_lock`:
  ```c
  /* xen/arch/x86/msi.c:1101-1110 */
  if ( msix->adj_access_idx[ADJ_IDX_FIRST] )
  {
      msix_put_fixmap(msix, msix->adj_access_idx[ADJ_IDX_FIRST]);
      msix->adj_access_idx[ADJ_IDX_FIRST] = 0;
  }
  if ( msix->adj_access_idx[ADJ_IDX_LAST] )
  {
      msix_put_fixmap(msix, msix->adj_access_idx[ADJ_IDX_LAST]);
      msix->adj_access_idx[ADJ_IDX_LAST] = 0;
  }
  ```
  - `shown`: When `msix_put_fixmap()` (`msi.c:120-125`) drops `table_refcnt` to `0` and calls `clear_fixmap(idx)` after `get_adjacent_idx()` has read `msix->adj_access_idx[adj_type]` (or before line `1104`/`1109` stores `0`), `read_mmio(hwaddr, len)` / `write_mmio(hwaddr, val, len)` dereferences an unmapped hypervisor fixmap virtual address (`fix_to_virt(fixmap_idx)`), causing a fatal hypervisor page fault (`#PF`) and host crash.
  - `inferred`: Because `msix_put_fixmap()` immediately calls `msix_fixmap_free(idx)` (`msi.c:123`), returning `idx` to the global `msix_fixmap_pages` bitmap (`msi.c:68-74`), if another PCI device maps that fixmap index via `msix_get_fixmap()` before `read_mmio()` / `write_mmio()` executes, the HVM vCPU reads or writes the newly mapped physical MSI-X page of that other PCI device/domain.

- **Preconditions under Qubes defaults:**
  - HVM domain with a PV64 stub domain (`sys-net`, `sys-usb`) and an assigned PCIe device that supports both MSI and MSI-X capabilities (`pdev->msi_pos != 0 && pdev->msix_pos != 0`, standard on many Intel NICs and xHCI controllers) whose MSI-X table does not fill an exact multiple of 4 KiB (`adj_access_idx` non-zero after dom0 `xen-pciback` `PHYSDEVOP_prepare_msix`), or an MSI-X device going through `PHYSDEVOP_release_msix` while a stale `msixtbl_entry` remains (`X44-0142-05`).
  - Compromised stub domain (`XSM_DM_PRIV`) for Path A, or compromised stub domain + device detach/reset for Path B.
  - What could not be established from source alone: whether an uncompromised stubdom QEMU can be driven by the HVM guest alone into toggling MSI while an MSI-X vector remains mapped on dual MSI/MSI-X hardware (stock QEMU `xen_pt_msi_set` normally tears down MSI-X first, whereas a compromised stubdom invokes the hypercalls directly).

- **Decisive observation a lab test should look for:**
  With an HVM guest vCPU looping on aligned MMIO reads to an adjacent offset on an MSI-X table page (`addr >= gtable + table_len` on the same 4 KiB page) while the stub domain drives `msix->used_entries` to `0` on a dual MSI/MSI-X device (`PHYSDEVOP_map_pirq` MSI + `PHYSDEVOP_unmap_pirq` MSI-X), Xen panics with a hypervisor `FATAL PAGE FAULT` inside `adjacent_read()` / `read_mmio()` at a virtual address in the `FIX_MSIX_IO_RESERV_BASE .. FIX_MSIX_IO_RESERV_END` fixmap range.

- **Duplicate search:**
  - `git log --no-patch --oneline -L 229,327:xen/arch/x86/hvm/vmsi.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `83d55dca3a`): no locking or RCU synchronization has been added since `b2cd07a044`. Unfixed upstream.
  - `xsa-history.tsv`: only `XSA-112`, unrelated.
  - Tracker grep (`/srv/qubes-lab/tracker`): `EXP-U39/covered-clean.md:30, 44` noted C2 (`__pci_enable_msi` decrementing `used_entries` and removing `mmio_ro_ranges`, tracked as `advisories/02-outside-threat-model-worth-fixing/87-LOW-xen-msi-enable-leaves-next-qube-without-msix.md`), and `85-MEDIUM-xen-msix-descriptor-race-crashes-host.md` (`H3/kits/04-msix-desc-rcu`) covered the `msi_desc` RCU race, but neither advisory nor `04-msix-desc-rcu` identified or fixed the concurrent `adjacent_read()`/`adjacent_write()` fixmap unmap (`#PF`) and `msix_fixmap_free()` slot-reuse race in `vmsi.c:260-327`.

- **Comparison with `r43`:**
  Present in `trees/r43/xen/arch/x86/hvm/vmsi.c:229-369` and `trees/r43/xen/arch/x86/msi.c:1089-1116` with the same unsynchronized `adj_access_idx` read and `msix_put_fixmap()` teardown.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/hvm/vmsi.c:get_adjacent_idx -k 12` and `xenidx.py query --tree r44 "MSI-X table adjacent MMIO access via fixmap index" -k 12`.
  - Checked hits:
    - `xen/drivers/vpci/msix.c:adjacent_read` (`280-348`) and `adjacent_write` (`418-476`): holds `spin_lock(&vpci->lock)` across `get_table(vpci, slot)` and the `read_mmio`/`write_mmio` call (`vpci/msix.c:331-345, 461-473`), preventing concurrent unmapping.
    - `xen/arch/x86/msi.c:msi_set_mask_bit` / `read_msi_msg` / `write_msi_msg`: synchronize `entry->mask_base` accesses under `irq_desc->lock` / `pcidevs_lock`, unlike `vmsi.c`'s RCU-only `adjacent_read`/`adjacent_write`.

- **Optional features / parameters and Qubes defaults:**
  - Same default HVM + PV64 stubdom passthrough architecture (`sys-net`, `sys-usb`), default `xen-pciback` `PHYSDEVOP_prepare_msix`, and default `# CONFIG_XSM is not set` (`XSM_DM_PRIV`) as `X44-0142-01`.

- **Ratings:**
  - `defect: high` — `adjacent_read()` and `adjacent_write()` dereference a hardware fixmap virtual address with no lock or RCU lifetime guarantee preventing concurrent `clear_fixmap()` and global fixmap index reallocation.
  - `trigger under Qubes defaults: medium` — reachable under default Qubes `sys-net`/`sys-usb` stubdom permissions (`XSM_DM_PRIV`), requiring a race window while driving `msix->used_entries` to `0` (on a dual MSI/MSI-X device or across `PHYSDEVOP_release_msix` with an orphaned `msixtbl_entry`).

---

## LEAD X44-0142-03 | xen/arch/x86/hvm/vmsi.c:216 | Lockless pdev->msi_list traversal in msixtbl_addr_to_desc() and debug-only ASSERT in msixtbl_write() race with msi_free_irq()

- **Path from the attacker to the line:**
  1. Reader/writer vCPU (HVM guest MMIO trap on MSI-X table GPA): `hvm_find_io_handler()` / `hvm_process_io_intercept()` (`xen/arch/x86/hvm/intercept.c:125, 191, 232`) or `vcpu_ioreq_handle_completion()` (`xen/common/ioreq.c:226`) -> `msixtbl_range()` (`xen/arch/x86/hvm/vmsi.c:519-527`), `msixtbl_read()` (`vmsi.c:341, 382-391`), `msixtbl_write()` (`vmsi.c:414, 466-485`), or `msix_write_completion()` (`vmsi.c:772-775`) -> `msixtbl_addr_to_desc()` (`vmsi.c:201-222`).
  2. Concurrent unmapper vCPU (either a second vCPU of the same HVM driver domain toggling MSI-X Enable in emulated PCI config space so stock stubdom QEMU calls `PHYSDEVOP_unmap_pirq`, or a compromised PV64 stubdom calling `PHYSDEVOP_unmap_pirq` directly): `do_physdev_op(PHYSDEVOP_unmap_pirq)` (`xen/arch/x86/physdev.c:145, 161`, `XSM_DM_PRIV`) -> `unmap_domain_pirq()` (`xen/arch/x86/irq.c:2402, 2510`) -> `msi_free_irq()` (`xen/arch/x86/msi.c:564-565`).

- **What the attacker controls and what goes wrong:**
  The HVM guest controls the timing and GPA of MSI-X table MMIO reads/writes on one vCPU while triggering MSI-X vector unmaps on another vCPU (or from the stub domain). All four callers in `vmsi.c` hold only `rcu_read_lock(&msixtbl_rcu_lock)` (also note `msixtbl_find_entry()` at `vmsi.c:193` traverses `d->arch.hvm.msixtbl_list` with `list_for_each_entry` rather than `list_for_each_entry_rcu`):
  ```c
  /* xen/arch/x86/hvm/vmsi.c:216-220 */
  list_for_each_entry( desc, &entry->pdev->msi_list, list )
      if ( desc->msi_attrib.type == PCI_CAP_ID_MSIX &&
           desc->msi_attrib.entry_nr == nr_entry )
          return desc;
  ```
  ```c
  /* xen/arch/x86/hvm/vmsi.c:466-481 */
  msi_desc = msixtbl_addr_to_desc(entry, address);
  if ( !msi_desc || msi_desc->irq < 0 )
      goto out;
  desc = irq_to_desc(msi_desc->irq);
  ...
  spin_lock_irqsave(&desc->lock, flags);
  if ( !desc->msi_desc )
      goto unlock;
  ASSERT(msi_desc == desc->msi_desc);
  guest_mask_msi_irq(desc, !!(val & PCI_MSIX_VECTOR_BITMASK));
  ```
  Concurrently, `msi_free_irq()` (`xen/arch/x86/msi.c:564-565`) unlinks and frees `struct msi_desc` synchronously with no RCU grace period:
  ```c
  list_del(&entry->list);
  xfree(entry);
  ```
  - `shown`: `msixtbl_addr_to_desc()` can follow a poisoned `list.next` pointer (`LIST_POISON1`) during `list_del()` or read freed `struct msi_desc` memory after `xfree(entry)`, and `msixtbl_read()` (`387, 390`) / `msixtbl_write()` (`467, 470`) dereference the returned `msi_desc` outside any lock, causing a hypervisor `#GP` / `#PF` crash or use-after-free read.
  - `shown`: In `msixtbl_write()` (`470-481`), `msi_desc->irq` is read before `spin_lock_irqsave(&desc->lock, flags)`, and `ASSERT(msi_desc == desc->msi_desc)` (`479`) is compiled out in Qubes release builds (`# CONFIG_DEBUG is not set`); if the freed IRQ is reallocated to another MSI/MSI-X device before `desc->lock` is acquired, `guest_mask_msi_irq()` masks or unmasks the new owner's hardware interrupt (or triggers an assertion failure in debug builds).

- **Preconditions under Qubes defaults:**
  - Any HVM domain with an assigned MSI-X PCI device and at least two vCPUs (such as default `sys-net` or `sys-usb`), or any HVM passthrough domain with a compromised PV64 stub domain (even with 1 vCPU in the HVM guest, since the stubdom runs on its own vCPU).
  - Default Qubes release hypervisor config (`CONFIG_HVM=y`, `CONFIG_HAS_PASSTHROUGH=y`, `# CONFIG_DEBUG is not set`, `# CONFIG_XSM is not set`).
  - Nothing left unestablished.

- **Decisive observation a lab test should look for:**
  On a 2-vCPU HVM guest with a passed-through MSI-X PCI device, one vCPU repeatedly reads the Vector Control word of the highest MSI-X entry while the second vCPU toggles `PCI_MSIX_FLAGS_ENABLE` in PCI config space; Xen panics with a `#GP` or `#PF` in `msixtbl_addr_to_desc()` (`LIST_POISON1` dereference).

- **Duplicate search:**
  - `git log --no-patch --oneline -L 201,222:xen/arch/x86/hvm/vmsi.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `83d55dca3a`): unfixed upstream.
  - `xsa-history.tsv`: `XSA-112` only, unrelated.
  - Tracker grep: **duplicate of existing tracker advisory** `advisories/02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md` (`proofs/xenproject__xen__msix-desc-free-race/README.md`, `EXP-U55-01` / `EXP-U39-08`, also logged from the `physdev.c` side in `XF44-0011` `LEAD X44-0011-03`). Recorded here for chunk completeness because the primary vulnerable functions (`msixtbl_addr_to_desc` and `msixtbl_write`) live in `X44-0142`.

- **Comparison with `r43`:**
  Identical code in `trees/r43/xen/arch/x86/hvm/vmsi.c:201-222, 370-439, 441-531, 550-618, 799-834`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/hvm/vmsi.c:msixtbl_addr_to_desc -k 12` and `xenidx.py query --tree r44 "walk pdev msi_list to find msi_desc entry" -k 12`.
  - Checked hits:
    - `xen/arch/x86/msi.c:find_msi_entry` (`569-582`), `__pci_enable_msi` (`1002-1028`), `__pci_enable_msix` (`1057-1089`), `msi_free_irqs` (`1212-1221`), `pci_restore_msi_state` (`1328-1435`): all run with `pcidevs_lock` or `d->pci_lock` held (`ASSERT_PDEV_LIST_IS_READ_LOCKED`).
    - `xen/drivers/passthrough/msi.c:pdev_dump_msi` (`80-91`) and `xen/arch/x86/msi.c:dump_msi` (`1445-1520`): console debug keyhandlers (`pcidevs_trylock` / debug-only).
    - `msixtbl_addr_to_desc` in `vmsi.c` is the sole `pdev->msi_list` reader lacking `pci_lock`/`pcidevs_lock`.

- **Optional features / parameters and Qubes defaults:**
  - `vcpus >= 2` on `sys-net` / `sys-usb`: Qubes default (`qubes-core-admin` default `vcpus = 2` for net/usb HVM service qubes; with a compromised stubdom even `vcpus = 1` suffices).
  - `# CONFIG_DEBUG is not set`: Qubes default in `xen/.config` (disables `ASSERT` at `vmsi.c:479`).

- **Ratings:**
  - `defect: high` — clear lockless linked-list traversal and pointer return racing synchronous non-RCU `list_del()` + `xfree()`, plus a debug-only `ASSERT` guarding IRQ ownership.
  - `trigger under Qubes defaults: high` — triggerable directly from an unprivileged HVM driver domain (`sys-net` / `sys-usb`) with stock stubdom QEMU under default Qubes OS settings.

---

## LEAD X44-0142-04 | xen/arch/x86/hvm/vmsi.c:594 | Missing PCI_CAP_ID_MSIX and pdev->msix NULL check in msixtbl_pt_register() causes hypervisor NULL pointer dereference in add_msixtbl_entry()

- **Path from the attacker to the line:**
  PV64 stub domain (`XEN_DOMCTL_bind_pt_irq` hypercall with `irq_type = PT_IRQ_TYPE_MSI` and `u.msi.gtable != 0`) -> `do_domctl()` (`xen/common/domctl.c:539, 542`) -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:615-640`, `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)`) -> `pt_irq_create_bind()` (`xen/drivers/passthrough/x86/hvm.c:311-313`) -> `msixtbl_pt_register()` (`xen/arch/x86/hvm/vmsi.c:616-658`) -> `add_msixtbl_entry()` (`vmsi.c:585, 594`).

- **What the attacker controls and what goes wrong:**
  In `XEN_DOMCTL_bind_pt_irq`, the stub domain controls `bind->machine_irq` (a `pirq` previously mapped via `PHYSDEVOP_map_pirq` with `MAP_PIRQ_TYPE_MSI`, `table_base == 0`) and `bind->u.msi.gtable` (any non-zero 64-bit value). `pt_irq_create_bind()` calls `msixtbl_pt_register()` whenever `pt_irq_bind->u.msi.gtable != 0` (`passthrough/x86/hvm.c:311-313`). Inside `msixtbl_pt_register()` and `add_msixtbl_entry()`:
  ```c
  /* xen/arch/x86/hvm/vmsi.c:627-628, 645-657 */
  if ( !msixtbl_initialised(d) )
      return -ENODEV;
  ...
  msi_desc = irqd->msi_desc;
  if ( !msi_desc )
      goto out;

  pdev = msi_desc->dev;
  ...
  add_msixtbl_entry(d, pdev, gtable, entry);
  ```
  ```c
  /* xen/arch/x86/hvm/vmsi.c:594 */
  entry->table_len = pdev->msix->nr_entries * PCI_MSIX_ENTRY_SIZE;
  ```
  - `shown`: `msixtbl_pt_register()` checks `msixtbl_initialised(d)` and `msi_desc != NULL`, without checking `msi_desc->msi_attrib.type == PCI_CAP_ID_MSIX` or `pdev->msix != NULL`. Because `msixtbl_init(d)` is per-domain (`pdev_msix_assign` in `xen/drivers/passthrough/msi.c:10-16` initializes `d->arch.hvm.msixtbl_list` as soon as *any* MSI-X-capable device is assigned to `d`), if `d` also has an MSI-only PCI device (`pdev->msi_pos != 0` and `pdev->msix_pos == 0`, so `pdev->msix == NULL`), binding an MSI pirq of that MSI-only device with `u.msi.gtable != 0` dereferences `pdev->msix` (`NULL`) at `vmsi.c:594`, crashing the Xen hypervisor.
  - `shown`: Even when a single PCI device has both MSI and MSI-X capabilities (`pdev->msix != NULL`), binding a plain MSI pirq (`msi_desc->msi_attrib.type == PCI_CAP_ID_MSI`) with `u.msi.gtable != 0` registers a bogus `msixtbl_entry` for a device operating in MSI mode (without `PHYSDEVOP_prepare_msix` / `msix->table` setup).

- **Preconditions under Qubes defaults:**
  - Compromised PV64 stub domain (`XSM_DM_PRIV`) for an HVM passthrough domain `d`.
  - For the NULL pointer dereference: `d` must have (or previously have had during its lifetime, since `msixtbl_initialised(d)` stays true once initialized) at least one MSI-X-capable PCI device assigned, plus at least one MSI-only PCI device (`pdev->msix == NULL`) currently assigned. (Multi-device PCI passthrough occurs by default on `sys-net` when both Wi-Fi and Ethernet controllers are attached, or on `sys-usb` with multiple host controllers, whenever one assigned function lacks MSI-X.)
  - Nothing left unestablished.

- **Decisive observation a lab test should look for:**
  On an HVM domain that has both an MSI-X PCI device and an MSI-only PCI device assigned, calling `PHYSDEVOP_map_pirq` (plain MSI) followed by `XEN_DOMCTL_bind_pt_irq` (`PT_IRQ_TYPE_MSI`, `gtable = 0x1000`) from the stub domain for the MSI-only device produces a hypervisor `FATAL PAGE FAULT` at virtual address `0x0` inside `msixtbl_pt_register` / `add_msixtbl_entry`.

- **Duplicate search:**
  - `git log --no-patch --oneline -L 616,685:xen/arch/x86/hvm/vmsi.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `83d55dca3a`): unfixed upstream (`6d61981d36` added `if ( !msixtbl_initialised(d) )`, which still fails when `d` has another device with MSI-X).
  - `xsa-history.tsv`: `XSA-112` only, unrelated.
  - Tracker grep: **duplicate of existing tracker proof** `proofs/xenproject__xen__pt-irq-msi-type-checks/README.md` (bug 05, `EXP-U39-05`, documented in `docs/audits/exp-u39-2026-12-14.md`). Recorded here for chunk completeness because `msixtbl_pt_register()` and `add_msixtbl_entry()` are in `X44-0142`.

- **Comparison with `r43`:**
  Identical code in `trees/r43/xen/arch/x86/hvm/vmsi.c:626-640, 657-726`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/hvm/vmsi.c:msixtbl_pt_register -k 12` and `xenidx.py query --tree r44 "register passthrough MSI-X table entry for pirq and pdev->msix" -k 12`.
  - Checked hits:
    - `xen/arch/x86/msi.c:pci_prepare_msix` (`1156-1180`): line `1168` (`else if ( pdev->msix->used_entries != !!off )`) ALSO dereferences `pdev->msix` without checking `!pdev->msix`, though `PHYSDEVOP_prepare_msix` is `XSM_PRIV` (dom0-only).
    - `xen/drivers/passthrough/msi.c:pdev_msix_assign` (`6-19`): properly checks `if ( pdev->msix )` at line `10`.
    - `xen/arch/x86/msi.c:msix_capability_init` (`751-989`): checks `pos = dev->msix_pos; if ( !pos ) return -ENODEV;`.

- **Optional features / parameters and Qubes defaults:**
  - HVM + PV64 stubdom (`XSM_DM_PRIV`) is the Qubes default for PCI-passthrough qubes; multi-device assignment depends on host PCI topology (`sys-net` / `sys-usb` receive all network / USB controllers by default during Qubes installation).

- **Ratings:**
  - `defect: high` — missing capability/NULL check before `pdev->msix->nr_entries` dereference on an untrusted `XSM_DM_PRIV` domctl path.
  - `trigger under Qubes defaults: medium` — requires a compromised stub domain on a passthrough qube that has (or had) an MSI-X device plus an MSI-only PCI device (common on desktops/laptops with mixed PCI/PCIe controllers such as legacy audio/PCI bridges or older NICs alongside PCIe devices).

---

## LEAD X44-0142-05 | xen/arch/x86/hvm/vmsi.c:700 | msixtbl_pt_unregister() orphans stale msixtbl_entry across normal PCI detach when PHYSDEVOP_unmap_pirq runs first, and miscounts gtable==0 unbinds

- **Path from the attacker to the line:**
  1. Orphaned entry path: PV64 stub domain maps and binds an MSI-X pirq (`XEN_DOMCTL_bind_pt_irq`, `gtable != 0` -> `msixtbl_pt_register()` at `xen/arch/x86/hvm/vmsi.c:657`), then calls `PHYSDEVOP_unmap_pirq` (`xen/arch/x86/physdev.c:145, 161`, `XSM_DM_PRIV`) -> `unmap_domain_pirq()` (`xen/arch/x86/irq.c:2491, 2510`, clearing `desc->msi_desc = NULL` and freeing `msi_desc` without calling `msixtbl_pt_unregister()`) *before* `XEN_DOMCTL_unbind_pt_irq` (or skips `unbind_pt_irq`). Any later `XEN_DOMCTL_unbind_pt_irq` -> `pt_irq_destroy_bind()` (`xen/drivers/passthrough/x86/hvm.c:690`) -> `msixtbl_pt_unregister()` (`vmsi.c:700-706`) exits early. When the device is subsequently detached via `qvm-pci detach` (`XEN_DOMCTL_deassign_device` -> `deassign_device()` in `xen/drivers/passthrough/pci.c:894-959`), `entry->pdev` remains in `d->arch.hvm.msixtbl_list`, reachable by `d` via `msixtbl_range()` / `msixtbl_read()` / `msixtbl_write()` (`vmsi.c:187-577`).
  2. Asymmetric `refcnt` decrement path: PV64 stub domain binds pirq A on `pdev` with `gtable != 0` (`entry->refcnt == 1`), binds pirq B on the same `pdev` with `gtable == 0` (`pt_irq_create_bind` at `passthrough/x86/hvm.c:311` skips `msixtbl_pt_register()`), and calls `XEN_DOMCTL_unbind_pt_irq` on pirq B -> `pt_irq_destroy_bind()` (`passthrough/x86/hvm.c:690`) unconditionally calls `msixtbl_pt_unregister()` (`vmsi.c:719-720`).

- **What the attacker controls and what goes wrong:**
  The stub domain controls the sequence of `PHYSDEVOP_unmap_pirq`, `XEN_DOMCTL_bind_pt_irq` (`u.msi.gtable == 0` vs `!= 0`), and `XEN_DOMCTL_unbind_pt_irq` calls:
  ```c
  /* xen/arch/x86/hvm/vmsi.c:700-721 */
  irqd = pirq_spin_lock_irq_desc(pirq, NULL);
  if ( !irqd )
      return;

  msi_desc = irqd->msi_desc;
  if ( !msi_desc )
      goto out;
  ...
  found:
  if ( atomic_dec_and_test(&entry->refcnt) )
      del_msixtbl_entry(entry);
  ```
  - `shown`: Because `msixtbl_pt_unregister()` locates `entry` only through `pirq -> irqd -> msi_desc -> dev`, unmapping `pirq` first via `PHYSDEVOP_unmap_pirq` breaks that link (`irq.c:2479-2492`), making `entry` impossible to unregister prior to domain destruction (`msixtbl_pt_cleanup()` in `hvm.c:756`). Unlike forced detach (`xl pci-detach -f`), unmapping all pirqs first leaves zero active pirqs on `d`, so a normal clean `qvm-pci detach` (`deassign_device()` in `drivers/passthrough/pci.c:894-959`) succeeds while `d->arch.hvm.msixtbl_list` retains `entry->pdev`.
  - `shown`: Once `pdev` is reassigned back to dom0 or to another qube `d2` and MSI-X is enabled by the new owner, `d` can still read the new owner's `guest_masked` bits (`msixtbl_read`, `vmsi.c:382-391`), mask or unmask the new owner's hardware MSI-X interrupts (`msixtbl_write` -> `guest_mask_msi_irq`, `vmsi.c:466-481`), and read/write `pdev`'s adjacent BAR registers (`adjacent_read` / `adjacent_write`, `vmsi.c:289-327`) whenever `adj_access_idx` is populated.
  - `inferred`: If `pdev` is subsequently removed from Xen (`PHYSDEVOP_pci_device_remove` -> `pci_remove_device` -> `free_pdev`, e.g., Thunderbolt/ExpressCard/SR-IOV VF removal, as noted by Xen's own comment at `vmsi.c:156`: `/* TODO: resolve the potential race by destruction of pdev */`), `entry->pdev` in `d` becomes a dangling pointer (use-after-free in `msixtbl_addr_to_desc()` and `get_adjacent_idx()`).
  - `shown`: On the `gtable == 0` path, `pt_irq_destroy_bind()` calls `msixtbl_pt_unregister()` unconditionally even though `pt_irq_create_bind()` only called `msixtbl_pt_register()` when `gtable != 0`, dropping `entry->refcnt` to `0` and calling `del_msixtbl_entry(entry)` while other MSI-X pirqs on `pdev` remain bound.

- **Preconditions under Qubes defaults:**
  - Compromised PV64 stub domain (`XSM_DM_PRIV`) + HVM passthrough domain `d`, followed by a normal `qvm-pci detach` (user/admin detaching a USB controller, NIC, or block/GPU device from `d` and returning it to dom0 or attaching it to another qube).
  - Default Qubes `# CONFIG_XSM is not set` (`XSM_DM_PRIV`).
  - What could not be established from source alone: whether any default Qubes workflow triggers `PHYSDEVOP_pci_device_remove` (`free_pdev`) after `qvm-pci detach` without physical hot-unplug or SR-IOV VF teardown.

- **Decisive observation a lab test should look for:**
  In an HVM qube's stub domain, map and bind an MSI-X pirq (`gtable != 0`), then call `PHYSDEVOP_unmap_pirq` without `XEN_DOMCTL_unbind_pt_irq`; perform a normal (non-forced) `qvm-pci detach` and rebind the device driver in dom0 (or attach the device to a second qube); MMIO writes to the old `gtable` Vector Control offset from the first HVM qube still toggle `G` (guest mask) on dom0's / the second qube's MSI-X IRQ in `xl debug-key M`.

- **Duplicate search:**
  - `git log --no-patch --oneline -L 687,723:xen/arch/x86/hvm/vmsi.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `83d55dca3a`): `ea87662c77` fixed the inverted `!atomic_dec_and_test` typo (already backported in `r43` and `r44`), and `83d55dca3a` removed `goto` with `"No functional changed intended"`. Neither the `PHYSDEVOP_unmap_pirq`-first orphan across `deassign_device()` nor the `gtable == 0` refcount asymmetry is fixed upstream.
  - `xsa-history.tsv`: `XSA-112` only, unrelated.
  - Tracker grep: partially overlaps `advisories/02-outside-threat-model-worth-fixing/86-LOW-xen-msix-stale-entry-after-forced-pci-detach.md` (`EXP-U55-02` / `EXP-U39-09`, which assumed an administrator must run `xl pci-detach -f` and therefore rated it unreachable with Qubes tools) and `EXP-U39-05` (`tracker-notes.md:23`, which noted the `gtable == 0` refcount imbalance). **New aspect found here:** a compromised stub domain does *not* require forced `xl pci-detach -f`; calling `PHYSDEVOP_unmap_pirq` before `unbind_pt_irq` orphans `msixtbl_entry` across a normal `qvm-pci detach`.

- **Comparison with `r43`:**
  Identical logic in `trees/r43/xen/arch/x86/hvm/vmsi.c:728-764`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/hvm/vmsi.c:msixtbl_pt_unregister -k 12`.
  - Checked hits:
    - `xen/arch/x86/hvm/vmsi.c:msixtbl_pt_cleanup` (`742-756`): drains all remaining `msixtbl_entry` items cleanly, but is only called from `hvm_domain_relinquish_resources()` (`arch/x86/hvm/hvm.c:756`), never from `deassign_device()` (`drivers/passthrough/pci.c:894-959`).
    - `xen/drivers/vpci/vpci.c:vpci_deassign_device`: `deassign_device()` explicitly calls `vpci_deassign_device(pdev)` (`pci.c:934`), confirming per-device MSI-X interception teardown was omitted for `msixtbl_list`.

- **Optional features / parameters and Qubes defaults:**
  - `qvm-pci detach` (`qubes-core-admin` -> `libvirt` -> `libxl_device_pci_remove` -> `XEN_DOMCTL_deassign_device`): supported standard Qubes operation for persistent/dynamic PCI attachment; does not destroy the source qube when dynamically detaching a device.

- **Ratings:**
  - `defect: high` — `msixtbl_entry` lifecycle is tied solely to symmetric `bind_pt_irq`/`unbind_pt_irq` while `PHYSDEVOP_unmap_pirq` and `deassign_device()` bypass `msixtbl_pt_unregister()`, leaving stale cross-domain `entry->pdev` pointers.
  - `trigger under Qubes defaults: medium` — a compromised stub domain can deterministically orphan `msixtbl_entry`, after which cross-domain IRQ masking / adjacent BAR access triggers whenever the user or admin detaches the PCI device (`qvm-pci detach`) while the qube remains running.

---

## LEAD X44-0142-06 | xen/arch/x86/hvm/vmsi.c:734 | Lockless msixtbl_init() publishes uninitialized hvm_io_handler (ops == NULL) to running HVM vCPUs during live PCI hot-attach

- **Path from the attacker to the line:**
  1. Registration CPU (dom0 toolstack performing live PCI hot-attach `qvm-pci attach` to an already-running HVM qube): `do_domctl(XEN_DOMCTL_assign_device)` (`xen/drivers/passthrough/pci.c:1802, 1842`) -> `assign_device()` (`pci.c:1620`, does not pause `d`) -> `pdev_msix_assign()` (`xen/drivers/passthrough/msi.c:15`) -> `msixtbl_init(d)` (`xen/arch/x86/hvm/vmsi.c:725, 734`) -> `hvm_next_io_handler(d)` (`xen/arch/x86/hvm/intercept.c:251-264`).
  2. Concurrent guest vCPU (untrusted HVM guest executing port I/O or MMIO instructions): `hvmemul_do_io()` -> `hvm_io_intercept()` / `hvm_mmio_internal()` (`intercept.c:243, 328`) -> `hvm_find_io_handler()` (`intercept.c:223-233`).

- **What the attacker controls and what goes wrong:**
  An untrusted HVM guest executes continuous port I/O (`in`/`out`, `p->type == IOREQ_TYPE_PIO == 0`) or MMIO (`p->type == IOREQ_TYPE_COPY == 1`) on its vCPUs when the first MSI-X capable PCI device is hot-attached to that running HVM domain. In `msixtbl_init()` and `hvm_next_io_handler()`:
  ```c
  /* xen/arch/x86/hvm/vmsi.c:734-739 */
  handler = hvm_next_io_handler(d);
  if ( handler )
  {
      handler->type = IOREQ_TYPE_COPY;
      handler->ops = &msixtbl_mmio_ops;
  }
  ```
  ```c
  /* xen/arch/x86/hvm/intercept.c:253, 263 */
  unsigned int i = d->arch.hvm.io_handler_count++;
  ...
  return &d->arch.hvm.io_handler[i];
  ```
  ```c
  /* xen/arch/x86/hvm/intercept.c:223-233 */
  for ( i = 0; i < curr_d->arch.hvm.io_handler_count; i++ )
  {
      const struct hvm_io_handler *handler =
          &curr_d->arch.hvm.io_handler[i];
      const struct hvm_io_ops *ops = handler->ops;

      if ( handler->type != p->type )
          continue;

      if ( ops->accept(handler, p) )
          return handler;
  }
  ```
  - `shown`: `d->arch.hvm.io_handler` is allocated with `xzalloc_array` (`hvm.c:661`), so unused slots start with `handler->type == 0` (`IOREQ_TYPE_PIO == 0`, `xen/include/public/hvm/ioreq.h:18`) and `handler->ops == NULL`. `hvm_next_io_handler(d)` increments `d->arch.hvm.io_handler_count` *before* `msixtbl_init()` assigns `handler->type = IOREQ_TYPE_COPY` and `handler->ops = &msixtbl_mmio_ops`, with no domain pause, lock, or memory barrier. If a running HVM vCPU enters `hvm_find_io_handler()` during that window (on PIO while `type == 0`, or on MMIO after `type` is written and before `ops` is written), `ops` is `NULL` and `ops->accept(handler, p)` (`intercept.c:232`) faults at `NULL` in Xen, crashing the host.

- **Preconditions under Qubes defaults:**
  - Running HVM qube (`virt_mode = hvm`, `has_vlapic(d)` true) that started with zero MSI-X PCI devices assigned (`!msixtbl_initialised(d)`), to which a user or service hot-attaches an MSI-X PCI device at runtime (`qvm-pci attach`). Note: PVH AppVMs cannot receive hot-attached PCI devices in Qubes OS (`qubes-core-admin` requires `virt_mode = hvm` for PCI passthrough).
  - Neither `libxl_device_pci_add` (`tools/libs/light/libxl_pci.c:1447`) nor `XEN_DOMCTL_assign_device` (`xen/drivers/passthrough/pci.c:1802-1847`) pauses the target HVM domain.
  - Nothing left unestablished.

- **Decisive observation a lab test should look for:**
  Boot an HVM qube with 2+ vCPUs and no PCI devices attached (`msixtbl_initialised(d) == false`), run tight `inb`/`outb` PIO and unmapped MMIO loops on its vCPUs, and hot-attach an MSI-X PCI device from dom0 (`qvm-pci attach` / `xl pci-attach`); if the race window is hit during `msixtbl_init()`, Xen panics with a `FATAL PAGE FAULT` at `0x0` in `hvm_find_io_handler()`.

- **Duplicate search:**
  - `git log --no-patch --oneline -L 725,740:xen/arch/x86/hvm/vmsi.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `83d55dca3a`): unchanged since `74c6dc2d0a` (*"x86/vMSI-X: defer intercept handler registration"*, which deliberately moved `msixtbl_init()` from domain creation to `pdev_msix_assign()` and introduced the live-domain race!). Unfixed upstream.
  - `xsa-history.tsv`: `XSA-112` only, unrelated.
  - Tracker grep: **duplicate of earlier wave chunk** `XF44-0039` (`LEAD X44-0039-02` on `xen/arch/x86/hvm/intercept.c:253`). Recorded here for chunk completeness because `msixtbl_init()` (`vmsi.c:734`) is the sole domU-reachable runtime caller of `hvm_next_io_handler()`.

- **Comparison with `r43`:**
  Identical code in `trees/r43/xen/arch/x86/hvm/vmsi.c:766-781` and `trees/r43/xen/arch/x86/hvm/intercept.c:215-264`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/hvm/vmsi.c:msixtbl_init -k 12` and `xenidx.py query --tree r44 "allocate hvm_next_io_handler and set handler type and ops" -k 12`.
  - Checked all other callers of `hvm_next_io_handler` / `register_mmio_handler` / `register_portio_handler`:
    - `stdvga_init`, `vioapic_init`, `vlapic_init`, `hpet_init`, `pmtimer_init`, `rtc_init`, `vpic_init`, `register_g2m_portio_handler`, `register_vpci_portio_handler`: all run during `hvm_domain_initialise()` / vCPU0 creation before guest vCPUs ever run.
    - `xen/drivers/vpci/msix.c:init_msix` (`795`) and `xen/arch/x86/hvm/io.c:register_vpci_mmcfg_handler` (`530`): call `register_mmio_handler(d, ...)` at runtime, which has the same `hvm_next_io_handler` ordering defect, though on x86 `has_vpci(d)` is restricted to PVH dom0.

- **Optional features / parameters and Qubes defaults:**
  - `virt_mode = hvm`: required in Qubes OS for any qube accepting `qvm-pci attach`; `X86_EMU_LAPIC` (`has_vlapic(d)`) is always set for HVM domains (`libxl_x86.c:11`).

- **Ratings:**
  - `defect: medium` — clear lockless publication order bug (`io_handler_count++` before `handler->type` and `handler->ops` initialization, with `IOREQ_TYPE_PIO == 0` matching the zeroed slot), with a narrow few-instruction race window occurring once per domain lifetime (on the first MSI-X device attach).
  - `trigger under Qubes defaults: low` — requires a user/admin in dom0 to hot-attach (`qvm-pci attach`) the first MSI-X device to an already-running HVM qube while the guest is spinning on PIO/MMIO traps, and only fires once per HVM domain boot.
