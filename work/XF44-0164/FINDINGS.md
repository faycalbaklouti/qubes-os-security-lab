# Findings — X44-0164 (`xen/drivers/passthrough/vtd/iommu.c:1-1485`)

## LEAD X44-0164-01 | xen/drivers/passthrough/vtd/iommu.c:782 | `queue_free_pt()` runs after releasing `mapping_lock`, racing `iommu_free_pgtables()` for list corruption, UAF, and double-free

- **Attacker-to-line path:**
  - Compromised PV64 stubdom (`curr_d->target == d`) -> `HYPERVISOR_memory_op(XENMEM_populate_physmap)` (`xen/common/memory.c:1550,1563`) -> `rcu_lock_domain_by_any_id(reservation.domid)` (`1574`) -> `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` (`1592`, allowed by `xen/include/xsm/dummy.h` for `curr_d->target == d`) -> `populate_physmap()` (`xen/common/memory.c:229,242`, `extent_order = 9 <= CONFIG_DOMU_MAX_ORDER = PAGETABLE_ORDER`) -> `guest_physmap_add_page(d, _gfn(gpfn), mfn, 9)` (`409`; `xen/arch/x86/mm/physmap.c:18,53`) -> `p2m_add_page()` (`xen/arch/x86/mm/p2m.c:623,758`, replaces 4KB M2P entries without unmapping VT-d L1 table) -> `p2m_set_entry()` (`422,442`) -> `ept_set_entry()` (`xen/arch/x86/mm/p2m-ept.c:795,984`) -> `iommu_legacy_map()` (`xen/drivers/passthrough/iommu.c:384,391`) -> `iommu_map()` (`326,352`) -> `intel_iommu_map_page()` (`xen/drivers/passthrough/vtd/iommu.c:2072,2175,2184`) -> `queue_free_pt()` (`782-798`).
  - Concurrent teardown on another pCPU (dom0 destroying `d`): `XEN_DOMCTL_destroydomain` -> `domain_kill(d)` (`xen/common/domain.c:1307,1319-1333`, pauses `d` but not stubdom `curr_d`, never takes `p2m_lock`) -> `domain_relinquish_resources(d)` (`xen/arch/x86/domain.c:2483,2489`) -> `iommu_free_pgtables(d)` (`xen/drivers/passthrough/x86/iommu.c:592-619`).
  - Secondary caller: `intel_iommu_unmap_page()` (`vtd/iommu.c:2191,2259,2266`, which also omits a `d->is_dying` check) drops `mapping_lock` before calling `queue_free_pt()`.

- **Attacker control and defect:**
  The stubdom populates 4KB mappings inside a 2MB-aligned region of target passthrough domain `d` (creating a VT-d L1 page table), then issues `XENMEM_populate_physmap` with `extent_order = 9` on that 2MB-aligned GFN concurrently with `d`'s destruction.
  ```c
  /* xen/drivers/passthrough/vtd/iommu.c:2175-2186 */
  spin_unlock(&hd->arch.mapping_lock);
  ...
  if ( IOMMUF_order(flags) && !dma_pte_superpage(old) )
      queue_free_pt(hd, maddr_to_mfn(dma_pte_addr(old)),
                    IOMMUF_order(flags) / LEVEL_STRIDE);

  /* xen/drivers/passthrough/vtd/iommu.c:782-798 */
  static void queue_free_pt(struct domain_iommu *hd, mfn_t mfn, unsigned int level)
  {
      if ( level > 1 )
      {
          struct dma_pte *pt = map_domain_page(mfn);
          for ( i = 0; i < PTE_NUM; ++i )
              if ( dma_pte_present(pt[i]) && !dma_pte_superpage(pt[i]) )
                  queue_free_pt(hd, maddr_to_mfn(dma_pte_addr(pt[i])), level - 1);
          unmap_domain_page(pt);
      }
      iommu_queue_free_pgtable(hd, mfn_to_page(mfn));
  }

  /* xen/drivers/passthrough/x86/iommu.c:602-616 */
  spin_barrier(&hd->arch.mapping_lock);
  iommu_vcall(hd->platform_ops, clear_root_pgtable, d);
  while ( (pg = page_list_remove_head(&hd->arch.pgtables.list)) )
      free_domheap_page(pg);
  ```
  - **Race past `spin_barrier(&hd->arch.mapping_lock)` (`shown`):** Because `intel_iommu_map_page` (`2175`) and `intel_iommu_unmap_page` (`2259`) release `hd->arch.mapping_lock` before calling `queue_free_pt()`, `iommu_free_pgtables()`'s `spin_barrier` (`x86/iommu.c:602`) returns while `old`'s detached page table(s) remain on `hd->arch.pgtables.list` and `queue_free_pt()` has not yet unlinked them.
  - **Lockless list corruption (`shown`):** `iommu_free_pgtables()` calls `page_list_remove_head(&hd->arch.pgtables.list)` (`x86/iommu.c:610`) without `hd->arch.pgtables.lock`, racing `page_list_del(pg, &hd->arch.pgtables.list)` inside `iommu_queue_free_pgtable()` (`x86/iommu.c:711-713`).
  - **Double-free / UAF on Xen domheap (`inferred`):** Both `iommu_free_pgtables()` (`x86/iommu.c:612`) and `free_queued_pgtables()` tasklet (`x86/iommu.c:694`, queued by `queue_free_pt()`) call `free_domheap_page(pg)` on the same page-table `struct page_info`; for `level > 1` (1GB replacement), `queue_free_pt()` also maps and walks a freed/reallocated page (`786-792`).

- **Preconditions under Qubes defaults:**
  Target domain `d` is an HVM driver domain (`sys-net`/`sys-usb`) with PCI passthrough (`is_iommu_enabled(d)`) and its PV64 stubdom (`sys-net-dm`/`sys-usb-dm`, compromised), running with non-shared VT-d page tables (`!iommu_use_hap_pt(d)`), and dom0 initiates `domain_kill(d)` during shutdown/kill. Could not establish from source alone which exact fraction of Qubes Intel machines disable `iommu_hap_pt_share` via `!vtd_ept_page_compatible()` (e.g., 1GB EPT present while an IGD DRHD lacks 1GB VT-d superpages); on AMD Qubes hosts (`amd/iommu_init.c:1474`), the identical AMD variant always has non-shared page tables.

- **Decisive lab observation:**
  On a host with `!iommu_use_hap_pt(d)` (e.g., `iommu=no-sharept` or incompatible EPT/VT-d superpages) and a passthrough HVM domain with a stubdom, racing order-9 `XENMEM_populate_physmap` overwrites of 4KB-populated 2MB regions from the stubdom against `xl destroy` of the target should trigger a `page_list_del` corruption/fault or double-free crash (`BUG()`/`ASSERT` in debug builds or heap corruption/crash in release builds) inside `iommu_queue_free_pgtable()` / `free_domheap_page()`.

- **Duplicate search:**
  - Newest upstream `xen` (`dev-qubes` / 4.23-unstable): `git log -L 782,798:xen/drivers/passthrough/vtd/iommu.c` shows only introducing commit `2e70db30b3` ("VT-d: allow use of superpage mappings"); `queue_free_pt`, `intel_iommu_{map,unmap}_page`, and `iommu_free_pgtables` are unchanged and unfixed.
  - `xsa-history.tsv`: no XSA covers this race.
  - `/srv/qubes-lab/tracker`: grep for `queue_free_pt` and `iommu_free_pgtables` shows only `EXP-U67-02`/`X44-0098-01` (different bug: `gnttab_release_mappings` vs `pci_release_devices`/`iommu_free_pgtables` ordering); no duplicate.

- **r43 comparison:**
  Identical code in `r43` (`xen/drivers/passthrough/vtd/iommu.c:790-806`, `2207`, `2289`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/vtd/iommu.c:queue_free_pt`:
    - `xen/drivers/passthrough/amd/iommu_map.c:queue_free_pt` (`379-397`), called from `amd_iommu_map_page` (`479`) and `amd_iommu_unmap_page` (`546`) after `spin_unlock(&hd->arch.mapping_lock)` (`471,539`): **same bug** (and `iommu_hap_pt_share` is unconditionally cleared on AMD at `amd/iommu_init.c:1474`).
    - `xen/drivers/passthrough/x86/iommu.c:iommu_queue_free_pgtable` (`707-718`) & `iommu_free_pgtables` (`592-619`): shared root cause (`iommu_free_pgtables` drains `hd->arch.pgtables.list` without `pgtables.lock` and relies solely on `spin_barrier(&hd->arch.mapping_lock)`).
    - `xen/arch/x86/mm/p2m.c:p2m_free_ptp` (`475-491`): clean (uses `d->arch.paging.free_page` under `p2m_lock`).
  - `xenidx.py query --tree r44 "freeing IOMMU page tables after dropping mapping lock racing with domain teardown"`:
    - `vtd/iommu.c:quarantine_teardown` (`2052-2070`) and `amd/iommu_map.c:amd_iommu_quarantine_teardown` (`882-896`): operate on `dom_io` under `pcidevs_lock`, clean.

- **Optional features / modes / parameters:**
  - `iommu_hap_pt_share`: default `true` (`xen/drivers/passthrough/iommu.c:61`), cleared automatically on Intel when `!vtd_ept_page_compatible(iommu)` (`vtd/iommu.c:2694-2695`, e.g., EPT 1GB vs DRHD without 1GB superpage) or via `iommu=no-sharept` (`iommu.c:140-141`) or `LIBXL_PASSTHROUGH_SYNC_PT` (`tools/libs/light/libxl_create.c:694-695`); Qubes cmdline override status: `unknown` (depends on host hardware / DRHD capabilities). Guest cannot change it.
  - `CONFIG_DOMU_MAX_ORDER`: `PAGETABLE_ORDER` (9, 2MB) in `xen/arch/x86/include/asm/config.h:18`; default in Qubes Xen build (`xen/.config` does not override). Guest cannot change it.
  - `iommu_superpages`: default `true` in `xen/drivers/passthrough/iommu.c`; guest cannot change it.

- **Ratings:**
  - `defect: high` — Clear synchronization bug: `queue_free_pt` runs outside `mapping_lock` while `iommu_free_pgtables` relies only on `spin_barrier(&mapping_lock)` and drains `pgtables.list` locklessly, causing list corruption and Xen domheap double-free/UAF.
  - `trigger under Qubes defaults: medium` — Requires a compromised stubdom on a passthrough HVM qube racing domain destruction on a host where `!iommu_use_hap_pt(d)` holds (hardware-dependent on Intel via `vtd_ept_page_compatible`, always true on AMD for the identical variant).

---

## LEAD X44-0164-02 | xen/drivers/passthrough/vtd/iommu.c:1079 | Off-by-one FRCD wrap (`>` vs `>=`) in `__do_iommu_page_fault()` causes OOB MMIO read/write and stuck `FSTS.PPF`

- **Attacker-to-line path:**
  - Driver domain (`sys-net`/`sys-usb`) programs an assigned PCI device to issue DMA/MSI faults -> VT-d hardware records faults into FRCD registers and fires fault MSI -> `iommu_page_fault()` (`xen/drivers/passthrough/vtd/iommu.c:1112,1119`) schedules `vtd_fault_tasklet` -> `do_iommu_page_fault()` (`1092,1109`) -> `__do_iommu_page_fault()` (`1023,1049-1080`).

- **Attacker control and defect:**
  A driver domain causes enough DMA faults (at most `cap_num_fault_regs(iommu->cap)`, typically 1–16) to wrap the hardware FRCD ring past its last register (`cap_num_fault_regs - 1`). `cap_num_fault_regs(c)` is defined as `((((c) >> 40) & 0xff) + 1)` (`vtd/iommu.h:68`), which is the register **count** (valid indices `0 .. count - 1`), as enforced by `iommu_alloc()` (`vtd/iommu.c:1305-1306`).
  ```c
  /* xen/drivers/passthrough/vtd/iommu.c:1049-1081 */
  data = dmar_readl(iommu->reg, reg +
                    fault_index * PRIMARY_FAULT_REG_LEN + 12);
  if ( !(data & DMA_FRCD_F) ) { ... break; }
  ...
  dmar_writel(iommu->reg, reg +
              fault_index * PRIMARY_FAULT_REG_LEN + 12, DMA_FRCD_F);
  ...
  fault_index++;
  if ( fault_index > cap_num_fault_regs(iommu->cap) )
      fault_index = 0;
  ```
  - **Out-of-bounds MMIO access (`shown`):** Using `>` instead of `>=` lets `fault_index` reach `cap_num_fault_regs(iommu->cap)`, reading `iommu->reg + reg + cap_num_fault_regs * 16 + 12` (16 bytes past the last FRCD register) and writing `DMA_FRCD_F` there if bit 31 is set.
  - **Out-of-page vmap fault / adjacent-page access (`shown` when `FRO + NFR_count*16 == PAGE_SIZE`, `inferred` crash):** `iommu_alloc()` maps exactly `PAGE_SIZE` (`1273`) and rejects only `> PAGE_SIZE` (`1305-1306`), permitting `== PAGE_SIZE`. On such an IOMMU, `fault_index == cap_num_fault_regs` accesses `iommu->reg + PAGE_SIZE + 12`, causing a Xen page fault in softirq context if the next vmap page is unmapped or corrupting an adjacent mapping.
  - **Premature loop exit leaving `FSTS.PPF` stuck (`shown` / `inferred`):** On typical Intel VT-d units where `FRO + NFR_count*16 < PAGE_SIZE` and reserved MMIO reads `0`, `!(data & DMA_FRCD_F)` breaks out without wrapping to index `0`, leaving wrapped pending faults in `FRCD[0..]` uncleared and `FSTS.PPF` set, preventing subsequent `0 -> 1` `PPF` fault-event interrupts and `pci_check_disable_device` fault reporting on that IOMMU.

- **Preconditions under Qubes defaults:**
  Intel VT-d host with any PCI-passthrough driver domain (`sys-net`/`sys-usb`, default in Qubes OS). Reached with standard Qubes defaults whenever the assigned PCI device triggers faults wrapping past the highest FRCD index.

- **Decisive lab observation:**
  Triggering `cap_num_fault_regs(iommu->cap) + 1` consecutive DMA faults from a passthrough device in a driver domain when `FSTS.FRI` is near the top of the ring (or triggering a burst filling and wrapping the FRCD ring) should leave `FRCD[0]`'s `F` bit and `DMAR_FSTS_REG.PPF` still set after `do_iommu_page_fault()` returns (and crash Xen on an IOMMU whose FRCD block ends exactly at `PAGE_SIZE`).

- **Duplicate search:**
  - Newest upstream `xen` (`dev-qubes` / 4.23-unstable): `vtd/iommu.c:1079` still has `if ( fault_index > cap_num_fault_regs(iommu->cap) )`; `git log -L 1075,1081` confirms no fix since initial VT-d fault handling.
  - `xsa-history.tsv`: no XSA fixes this line.
  - `/srv/qubes-lab/tracker`: `XK-e2e2` patched a separate `cap_num_fault_regs` bug in `clear_fault_bits` (`vtd/iommu.c:2427`, missing `* PRIMARY_FAULT_REG_LEN`) and did not identify the off-by-one at line `1079`; no duplicate.

- **r43 comparison:**
  Identical code in `r43` (`xen/drivers/passthrough/vtd/iommu.c:1087`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/vtd/iommu.c:__do_iommu_page_fault`:
    - `vtd/iommu.c:clear_fault_bits` (`2418-2438`): missing `* PRIMARY_FAULT_REG_LEN` on `end = reg + cap_num_fault_regs(iommu->cap)` (already tracked in `XK-e2e2`, outside this chunk).
    - `vtd/iommu.c:do_iommu_page_fault`, `iommu_page_fault_do_one`, `iommu_page_fault`, `iommu_fault_status`: checked, no wrap index bug.
  - `xenidx.py query --tree r44 "off-by-one ring index wrap checking greater than count instead of greater than or equal"`:
    - `tools/xenstored/domain.c:check_indexes`, `tools/libs/vchan/io.c:{wr,rd}_ring_size`, `xen/drivers/char/xhci-dbc.c:xhci_trb_ring_*`, `xen/common/vm_event.c:vm_event_check_ring`: checked, none share this wrap bug.

- **Optional features / modes / parameters:**
  - Intel VT-d (`iommu=1`): enabled by default in Qubes OS (`xen/drivers/passthrough/iommu.c`); guest cannot change it.
  - PCI passthrough (`sys-net`/`sys-usb`): enabled by default in Qubes OS (`qubes-core-admin`); guest cannot change assignment.

- **Ratings:**
  - `defect: high` — Unambiguous off-by-one (`>` vs `>=`) against `cap_num_fault_regs` (`NFR + 1`), causing OOB MMIO access and skipped wraparound in primary fault handling.
  - `trigger under Qubes defaults: high` — Any driver domain with an assigned PCI device on Intel VT-d can trigger faults wrapping the FRCD ring under default Qubes OS configuration (exact host-crash vs stuck-`PPF` outcome depends on hardware `FRO`/`NFR` layout).

---

## LEAD X44-0164-03 | xen/drivers/passthrough/vtd/iommu.c:1039 | Unbounded `while (1)` loop in softirq tasklet `__do_iommu_page_fault()` without iteration cap or yield

- **Attacker-to-line path:**
  - Driver domain (`sys-net`/`sys-usb`) programs an assigned PCI device for continuous DMA/MSI faults while concurrently re-enabling `PCI_COMMAND_MASTER` via `xen-pciback` config writes (or faulting via a non-real-pdev requester ID) -> VT-d fault MSI -> `iommu_page_fault()` (`vtd/iommu.c:1112,1119`) -> softirq `vtd_fault_tasklet` (`vtd/iommu.c:2705`) -> `do_iommu_page_fault()` (`1092,1109`) -> `__do_iommu_page_fault()` (`1023,1039-1081`).

- **Attacker control and defect:**
  `__do_iommu_page_fault()` runs inside a softirq tasklet (`softirq_tasklet_init` at `2705`) and drains FRCD slots in an unbounded `while (1)` loop with no iteration cap and no `process_pending_softirqs()` or tasklet reschedule.
  ```c
  /* xen/drivers/passthrough/vtd/iommu.c:1039-1081 */
  while (1)
  {
      ...
      if ( !(data & DMA_FRCD_F) ) { ... break; }
      ...
      dmar_writel(iommu->reg, reg + fault_index * PRIMARY_FAULT_REG_LEN + 12, DMA_FRCD_F);
      spin_unlock_irqrestore(&iommu->register_lock, flags);
      iommu_page_fault_do_one(iommu, type, fault_reason, source_id, guest_addr);
      pci_check_disable_device(iommu->drhd->segment, PCI_BUS(source_id), PCI_DEVFN(source_id));
      fault_index++;
      if ( fault_index > cap_num_fault_regs(iommu->cap) )
          fault_index = 0;
  }
  ```
  - **No loop bound or softirq yield (`shown`):** Nothing bounds total iterations in `__do_iommu_page_fault()`; it relies solely on `pci_check_disable_device()` (`xen/drivers/passthrough/pci.c:1181-1207`) clearing `PCI_COMMAND_MASTER` after `PT_FAULT_THRESHOLD` (10) faults, which `xen-pciback` lets a driver domain re-enable even with `permissive=0`, and which is a no-op if `pci_get_real_pdev()` returns NULL.
  - **Softirq pCPU lockup / host watchdog panic (`inferred`):** On unpatched code, `X44-0164-02` accidentally breaks out at `fault_index == cap_num_fault_regs` when reserved MMIO returns 0 (limiting one invocation to `<= cap_num_fault_regs` entries, up to 256); however, once `X44-0164-02` is fixed (`>=`) — or if the OOB word has bit 31 set — continuous faulting keeps `DMA_FRCD_F` set across wraparounds and can pin the pCPU indefinitely in softirq context.

- **Preconditions under Qubes defaults:**
  Intel VT-d host with a driver domain (`sys-net`/`sys-usb`) capable of generating rapid PCI DMA/IR faults and toggling `PCI_COMMAND_MASTER` on another vCPU. Sustained single-invocation lockup requires `X44-0164-02` to be fixed (or a non-zero bit 31 at the OOB offset).

- **Decisive lab observation:**
  With a passthrough device continuously issuing DMA faults while the driver domain re-enables `PCI_COMMAND_MASTER` in a tight loop (after fixing `>` to `>=` at line `1079`), observe whether the pCPU handling `vtd_fault_tasklet` remains stuck in `__do_iommu_page_fault()` without returning from softirq until RCU stall or NMI watchdog panic.

- **Duplicate search:**
  - Newest upstream `xen` (`dev-qubes` / 4.23-unstable): `vtd/iommu.c:1039` still has unbounded `while (1)`.
  - `xsa-history.tsv`: `XSA-36` / commit `86e5fe2fd6` introduced `pci_check_disable_device()` throttling without adding a loop bound.
  - `/srv/qubes-lab/tracker`: `XF44-0154/FINDINGS.md` (`98`) filed the AMD-Vi fault-storm lead and briefly noted VT-d's `while (1)` + `xen-pciback` `PCI_COMMAND_MASTER` interaction as a related variant; not separately filed for VT-d.

- **r43 comparison:**
  Identical code in `r43` (`xen/drivers/passthrough/vtd/iommu.c:1047-1089`).

- **Variants:**
  - `xenidx.py query --tree r44 "unbounded while loop draining hardware fault registers in softirq tasklet"`:
    - `xen/drivers/passthrough/x86/hvm.c:dpci_softirq` (`1072-1113`): splices per-CPU list once to a local `our_list` before looping, so new entries cannot extend the current pass (clean).
    - `xen/drivers/passthrough/amd/iommu_init.c:iommu_check_event_log` (`586-628`): already covered by `XF44-0154`.

- **Optional features / modes / parameters:**
  - Intel VT-d (`iommu=1`) and PCI passthrough (`sys-net`/`sys-usb`): enabled by default in Qubes OS; guest cannot change them.
  - `xen-pciback` `permissive`: default `false` in Qubes OS, but `PCI_COMMAND_MASTER` writes remain permitted; guest cannot change `permissive`.

- **Ratings:**
  - `defect: medium` — Missing iteration cap and softirq yield in a hardware-event `while (1)` loop relying on a guest-reversible `PCI_COMMAND_MASTER` clear.
  - `trigger under Qubes defaults: low` — Currently masked on most Intel hardware by `X44-0164-02` breaking out of the loop at `cap_num_fault_regs` when reserved MMIO reads 0, becoming directly triggerable if `X44-0164-02` is fixed without also bounding the loop.
