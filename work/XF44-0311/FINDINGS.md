# Chunk X44-0311 Findings

Security leads: `0` (all 37 functions in `xen/drivers/vpci/{msi.c,msix.c,private.h}` are confirmed `D0` — unreachable by any HVM/PVH qube, stub domain, or driver domain under Qubes OS defaults).

Code-note leads (dom0-only clear memory-safety bugs): `4`.

---

## LEAD X44-0311-01 | xen/drivers/vpci/msi.c:404 | [code-note] vpci_dump_msi drops d->pci_lock inside for_each_pdev, allowing UAF, LIST_POISON1 dereference, or list-head type confusion

- **Kind:** `code-note` (not security under Qubes threat model; dom0/console-only and requires non-default `dom0=pvh`).
- **Path:**
  - Serial console keypress `'M'` (`xen/drivers/char/console.c:624`) or dom0 `do_sysctl(XEN_SYSCTL_debug_keys)` (`xen/common/sysctl.c:45,123-134`, gated by `xsm_sysctl(XSM_PRIV)`)
  - -> `handle_keypress()` -> `dump_msi()` (`xen/arch/x86/msi.c:1445,1519`)
  - -> `vpci_dump_msi()` (`xen/drivers/vpci/msi.c:336-420`)
- **Defect in plain code terms:**
  Inside `for_each_pdev ( d, pdev )` (which expands to `list_for_each_entry(pdev, &(d)->pdev_list, domain_list)` at `xen/include/xen/pci.h:183-184`), `vpci_dump_msi()` releases both `pdev->vpci->lock` and `d->pci_lock` to call `process_pending_softirqs()`, then reacquires `d->pci_lock` and lets the `for_each_pdev` loop advance through `pdev->domain_list.next`:

  ```c
  // xen/drivers/vpci/msi.c:353-413
  for_each_pdev ( d, pdev )
  {
      ...
      /*
       * Unlock locks to process pending softirqs. This is
       * potentially unsafe, as d->pdev_list can be changed in
       * meantime.
       */
      spin_unlock(&pdev->vpci->lock);
      read_unlock(&d->pci_lock);

  pdev_done:
      process_pending_softirqs();
      if ( !read_trylock(&d->pci_lock) )
      {
          printk("unable to access other devices for the domain\n");
          goto domain_done;
      }
  }
  ```

  The same lock drop also occurs when `vpci_msix_arch_print(msix)` returns an error without locks held and `vpci_dump_msi()` jumps to `pdev_done` (`msi.c:386-395`). While `d->pci_lock` is dropped:
  1. Concurrent `pci_remove_device()` (`xen/drivers/passthrough/pci.c:875-885`) acquires `write_lock(&pdev->domain->pci_lock)`, calls `vpci_deassign_device(pdev)`, runs `list_del(&pdev->domain_list)` (writing `LIST_POISON1` into `pdev->domain_list.next`, `xen/include/xen/list.h:186`), releases `pci_lock`, and synchronously calls `free_pdev(pseg, pdev)` -> `xfree(pdev)` (`xen/drivers/passthrough/pci.c:466`). Resuming `for_each_pdev()` then dereferences `pdev->domain_list.next` on freed memory or `LIST_POISON1` (heap use-after-free / hypervisor #GP crash).
  2. Concurrent `assign_device()` moving `pdev->domain_list` onto another domain's `pdev_list` causes `for_each_pdev(d, pdev)` to walk the foreign domain's list without terminating at `&d->pdev_list`, treating `&other_d->pdev_list` as a `struct pci_dev` (type-confused out-of-bounds read of `struct domain` fields as `pdev->vpci` and `pdev->domain_list`).
- **Preconditions (and Qubes defaults):**
  - Requires a domain with `has_vpci(d) == true`. On x86, `emulation_flags_ok()` (`xen/arch/x86/domain.c:753-811`) allows `X86_EMU_VPCI` only for PVH dom0 (`dom0=pvh`). Qubes default: `CONFIG_PV=y` (`xen/.config:22`), `opt_dom0_pvh = false` (`xen/arch/x86/dom0_build.c:268`), dom0 boots PV, so `has_vpci(d)` is `false` for all domains.
  - Requires XSM off (Qubes default, `# CONFIG_XSM is not set`) or a policy granting `XSM_PRIV` for `XEN_SYSCTL_debug_keys`, plus dom0 or serial console invoking debug key `'M'` concurrently with dom0 invoking `PHYSDEVOP_pci_device_remove` or `XEN_DOMCTL_assign_device` on a device attached to PVH dom0.
- **Duplicate search:**
  - Newest upstream (`QubesOS/xen` `dev-qubes` commit `119f9b8f47`): `xen/drivers/vpci/msi.c` is byte-identical to `r44`; `git log -L 336,420:xen/drivers/vpci/msi.c` shows last touch `4f78438b45` (`vpci: use per-domain PCI lock to protect vpci structure`). Still unfixed.
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/vpci/msi.c`.
  - Tracker (`/srv/qubes-lab/tracker`): `XF44-0148` noted `dump_msi` calls `vpci_dump_msi`, without reporting this UAF/list-traversal defect.
  - Other tree (`r43`): identical code at `xen/drivers/vpci/msi.c:275-359`.
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/vpci/msi.c:vpci_dump_msi` rank 3: `xen/arch/x86/hvm/vmsi.c:1043-1097` (`vpci_msix_arch_print`), which drops `vpci->lock` and `d->pci_lock` every 64 MSI-X entries (`vmsi.c:1069-1085`) assuming `pdev` cannot be freed while `d` is alive (`/* NB: we assume that pdev cannot go away for an alive domain. */`), sharing the same `pci_remove_device()` UAF hazard outside this chunk.
  - `xenidx.py similar` rank 10: `xen/drivers/passthrough/pci.c:1450` (`_dump_pci_devices`) holds `pcidevs_lock()` throughout without dropping it (not affected).
- **Ratings:**
  - `defect: high` — clear hypervisor heap use-after-free, list-poison dereference, and list-head type confusion when `d->pci_lock` is dropped across `process_pending_softirqs()` inside `for_each_pdev()`.
  - `trigger under Qubes defaults: low` — unreachable under Qubes defaults (dom0 is PV so `has_vpci(d)` is false for every domain) and even under non-default `dom0=pvh` requires trusted dom0/serial console racing debug key `'M'` against PCI removal/assignment.

---

## LEAD X44-0311-02 | xen/drivers/vpci/msix.c:221 | [code-note] get_table omits - 1 for tail slots, ioremapping and accessing one page past the MSI-X table/BAR

- **Kind:** `code-note` (not security under Qubes threat model; PVH dom0-only and requires a non-PCIe-compliant PCI device).
- **Path:**
  - PVH dom0 HVM MMIO read/write trapping to `vpci_msix_table_ops` (registered by `init_msix` at `xen/drivers/vpci/msix.c:795`)
  - -> `msix_read()` (`msix.c:350,371`) / `msix_write()` (`msix.c:478,497`)
  - -> `adjacent_read()` (`msix.c:280,334`) / `adjacent_write()` (`msix.c:418,462`)
  - -> `get_slot()` (`msix.c:244-261`) -> `get_table()` (`msix.c:208-242`)
- **Defect in plain code terms:**
  Every other MSI-X tail-page calculation in vPCI computes the last byte offset using `vmsix_table_size(...) - 1` (`VMSIX_ADDR_SAME_PAGE` at `msix.c:35-36`, `get_slot()` at `msix.c:250-256`, `vpci_make_msix_hole()` at `msix.c:606-607`, and `modify_bars()` at `header.c:412-413`). In contrast, `get_table()` adds `vmsix_table_size(...)` without subtracting 1:

  ```c
  // xen/drivers/vpci/msix.c:218-240
  switch ( slot )
  {
  case VPCI_MSIX_TBL_TAIL:
      addr = vmsix_table_size(vpci, VPCI_MSIX_TABLE);
      fallthrough;
  case VPCI_MSIX_TBL_HEAD:
      addr += vmsix_table_host_addr(vpci, VPCI_MSIX_TABLE);
      break;

  case VPCI_MSIX_PBA_TAIL:
      addr = vmsix_table_size(vpci, VPCI_MSIX_PBA);
      fallthrough;
  case VPCI_MSIX_PBA_HEAD:
      addr += vmsix_table_host_addr(vpci, VPCI_MSIX_PBA);
      break;
  ...
  }

  msix->table[slot] = ioremap(round_pgdown(addr), PAGE_SIZE);
  ```

  When a multi-page MSI-X vector table ends on a 4 KiB page boundary (`(table_addr + table_size) % PAGE_SIZE == 0`, e.g., offset `0x0`, `max_entries = 512`, `size = 0x2000`) and the device's PBA overlaps that tail page (which `init_msix()` at `msix.c:735-775` does not forbid because it checks TABLE and PBA independently against `bars[bir].size` without checking disjointness):
  1. An access to the PBA in the tail page causes `adjacent_handle()` (`msix.c:267-268`) to return `true` (because `VMSIX_ADDR_IN_RANGE(..., VPCI_MSIX_PBA)` is tested before `VPCI_MSIX_TABLE`).
  2. `get_slot()` (`msix.c:250-252`) checks `VPCI_MSIX_TBL_TAIL` (`PFN_DOWN(table_addr + table_size - 1)`) before `VPCI_MSIX_PBA_HEAD`, returning `VPCI_MSIX_TBL_TAIL`.
  3. `get_table(vpci, VPCI_MSIX_TBL_TAIL)` computes `round_pgdown(table_host_addr + table_size)`, which is one 4 KiB physical page *past* the end of the MSI-X table — and when the table ends at the end of the BAR, one page past the PCI BAR into adjacent host physical MMIO or conventional RAM. `adjacent_read()`/`adjacent_write()` then executes `read_mmio()`/`write_mmio()` against that out-of-bounds host physical page.
  (For `VPCI_MSIX_PBA_TAIL`, `max_entries <= 2048` implies PBA size `<= 256 < PAGE_SIZE`, so a page-aligned PBA end always shares its page with `VPCI_MSIX_PBA_HEAD`; the bug is still latent on the same missing `- 1` at `msix.c:228`.)
- **Preconditions (and Qubes defaults):**
  - Requires PVH dom0 (`dom0=pvh`; Qubes default is PV dom0, `opt_dom0_pvh = false`, `CONFIG_HAS_VPCI_GUEST_SUPPORT` unset on x86).
  - Requires a non-PCIe-compliant PCI device whose MSI-X vector table spans multiple pages ending on a page boundary and whose PBA overlaps that tail page.
- **Duplicate search:**
  - Newest upstream (`QubesOS/xen` `dev-qubes` commit `119f9b8f47`): lines `220-240` of `xen/drivers/vpci/msix.c` are unchanged; `git log -L 207,242:xen/drivers/vpci/msix.c` shows last touch `d98df4c531` (`vpci/msix: use host msix table address`). Still unfixed.
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/vpci/msix.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no existing report of this off-by-one.
  - Other tree (`r43`): identical off-by-one at `xen/drivers/vpci/msix.c:218-237`.
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/vpci/msix.c:get_table` and `query "ioremap tail page using table size without subtracting one"`: checked `get_slot` (`msix.c:251,256`), `vpci_make_msix_hole` (`msix.c:607`), and `header.c:413` — all three correctly subtract 1.
- **Ratings:**
  - `defect: medium` — clear off-by-one causing out-of-bounds physical `ioremap()` and MMIO read/write one page past the MSI-X table/BAR, mitigated by requiring a non-compliant device with overlapping PBA and multi-page page-aligned table.
  - `trigger under Qubes defaults: low` — unreachable under Qubes defaults (dom0 is PV, `has_vpci(d)` is false for all domains) and requires non-default `dom0=pvh` plus non-compliant PCI hardware.

---

## LEAD X44-0311-03 | xen/drivers/vpci/msix.c:794 | [code-note] init_msix re-registers vpci_msix_table_ops whenever msix_tables empties, exhausting io_handler[32] and triggering heap OOB write/read

- **Kind:** `code-note` (not security under Qubes threat model; PVH dom0-only).
- **Path:**
  - PVH dom0 boot (`vpci_assign_device`), or runtime dom0 `PHYSDEVOP_pci_device_reset` (`xen/drivers/pci/physdev.c:113` -> `vpci_reset_device` -> `vpci_deassign_device` + `vpci_assign_device`), `PHYSDEVOP_pci_device_remove`/`add` (`xen/drivers/passthrough/pci.c:791,878`), `assign_device`/`deassign_device` (`pci.c:934,950,1617`), or failed `vpci_make_msix_hole()` (`cap.c:329`)
  - -> `vpci_assign_device()` (`vpci.c:162`) -> `vpci_init_capabilities()` (`cap.c:318`) -> `init_msix()` (`xen/drivers/vpci/msix.c:794-795`)
  - -> `register_mmio_handler()` (`xen/arch/x86/hvm/intercept.c:266-277`) -> `hvm_next_io_handler()` (`intercept.c:251-264`)
- **Defect in plain code terms:**
  `d->arch.hvm.msix_tables` is initialized at domain creation (`xen/arch/x86/hvm/hvm.c:621`). `init_msix()` checks `list_empty(&d->arch.hvm.msix_tables)` to decide whether to register `vpci_msix_table_ops`:

  ```c
  // xen/drivers/vpci/msix.c:794-798
  if ( list_empty(&d->arch.hvm.msix_tables) )
      register_mmio_handler(d, &vpci_msix_table_ops);

  pdev->vpci->msix = msix;
  list_add(&msix->next, &d->arch.hvm.msix_tables);
  ```

  Meanwhile `cleanup_msix()` (`msix.c:671`) deletes `vpci->msix->next` from `d->arch.hvm.msix_tables`, but Xen never unregisters entries from `d->arch.hvm.io_handler[]` (a fixed-size 32-element heap array allocated via `xzalloc_array(..., NR_IO_HANDLERS)` at `xen/arch/x86/hvm/hvm.c:637`). Unlike `msixtbl_init()` (`xen/arch/x86/hvm/vmsi.c:178-181,729`), `init_msix()` has no one-time registration flag. Every time `d->arch.hvm.msix_tables` becomes empty (for example, resetting the sole MSI-X device via `PHYSDEVOP_pci_device_reset`, removing/re-adding it, assigning/deassigning it, or failing `vpci_make_msix_hole()`), the next `init_msix()` consumes another slot in `d->arch.hvm.io_handler[32]`:
  1. When `io_handler_count` reaches `NR_IO_HANDLERS` (`32`), `hvm_next_io_handler()` (`intercept.c:253-261`) increments `io_handler_count` to `33` and calls `domain_crash(d)` (host crash when `d` is PVH dom0).
  2. Because `hvm_next_io_handler()` checks `if ( i == NR_IO_HANDLERS )` (`intercept.c:257`) instead of `>=`, any subsequent call (`i >= 33`) returns `&d->arch.hvm.io_handler[i]` beyond the 32-element allocation, causing an out-of-bounds heap write in `register_mmio_handler()` (`intercept.c:274-276`). In addition, `hvm_find_io_handler()` (`intercept.c:223`) iterates `i < curr_d->arch.hvm.io_handler_count`, reading out of bounds past `io_handler[31]` once `io_handler_count > 32`.
- **Preconditions (and Qubes defaults):**
  - Requires PVH dom0 (`dom0=pvh`; Qubes default is PV dom0, `opt_dom0_pvh = false`, `CONFIG_HAS_VPCI_GUEST_SUPPORT` unset on x86).
  - Requires dom0 to cycle MSI-X device init/cleanup (e.g. `PHYSDEVOP_pci_device_reset`, hot-unplug/re-add, or assign/deassign) roughly 25-30 times while no other MSI-X device remains in `d->arch.hvm.msix_tables`.
- **Duplicate search:**
  - Newest upstream (`QubesOS/xen` `dev-qubes` commit `119f9b8f47`): `xen/drivers/vpci/msix.c:794-798` is unchanged (`git log -L` shows no fix since introduction).
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/vpci/msix.c`.
  - Tracker (`/srv/qubes-lab/tracker`): `FINDINGS-ENTRY-POINTS-20261217/docs.patch:324` noted in passing that `hvm_next_io_handler()` counts past its limit when a registration fails, but did not report the `init_msix()` repeated-registration leak that deterministically drives it past `NR_IO_HANDLERS`.
  - Other tree (`r43`): identical code at `xen/drivers/vpci/msix.c:787-791`.
- **Variants (`xenidx.py`):**
  - `xenidx.py query "register_mmio_handler called when list is empty"` returned `register_vpci_mmcfg_handler` (`xen/arch/x86/hvm/io.c:529-530`, uses `list_empty(&d->arch.hvm.mmcfg_regions)`, but MMCFG entries are only removed in `destroy_vpci_mmcfg()` at domain teardown so it does not leak slots) and `msixtbl_init` (`xen/arch/x86/hvm/vmsi.c:725-740`, avoids this bug by using `msixtbl_initialised()` instead of `list_empty()`).
- **Ratings:**
  - `defect: high` — deterministic `io_handler[]` slot leak leading to PVH dom0 crash and out-of-bounds heap write/read past `d->arch.hvm.io_handler[31]`.
  - `trigger under Qubes defaults: low` — unreachable under Qubes defaults (dom0 is PV, `has_vpci(d)` is false for every domain) and requires non-default `dom0=pvh` plus privileged dom0 device reset/re-add cycles.

---

## LEAD X44-0311-04 | xen/drivers/vpci/msix.c:795 | [code-note] init_msix calls register_mmio_handler on a live domain without synchronization, racing hvm_find_io_handler into a NULL dereference

- **Kind:** `code-note` (not security under Qubes threat model; PVH dom0-only).
- **Path:**
  - Runtime dom0 `PHYSDEVOP_pci_device_add` (`xen/drivers/passthrough/pci.c:791`), `PHYSDEVOP_pci_device_reset` (`xen/drivers/pci/physdev.c:113`), or `deassign_device()` (`pci.c:950`) on a live SMP PVH dom0 while `d->arch.hvm.msix_tables` is empty
  - -> `vpci_assign_device()` (`vpci.c:162`) -> `vpci_init_capabilities()` (`cap.c:318`) -> `init_msix()` (`xen/drivers/vpci/msix.c:794-795`)
  - -> `register_mmio_handler()` (`xen/arch/x86/hvm/intercept.c:266-277`) racing with another vCPU of `d` in `hvm_io_intercept()` -> `hvm_find_io_handler()` (`xen/arch/x86/hvm/intercept.c:215-237`)
- **Defect in plain code terms:**
  `init_msix()` calls `register_mmio_handler(d, &vpci_msix_table_ops)` (`msix.c:795`) while `d` is running (neither pausing `d` nor holding any lock shared with `hvm_find_io_handler()`). Inside `register_mmio_handler()` / `hvm_next_io_handler()` (`xen/arch/x86/hvm/intercept.c:251-277`):

  ```c
  struct hvm_io_handler *hvm_next_io_handler(struct domain *d)
  {
      unsigned int i = d->arch.hvm.io_handler_count++;
      ...
      return &d->arch.hvm.io_handler[i];
  }

  void register_mmio_handler(struct domain *d,
                             const struct hvm_mmio_ops *ops)
  {
      struct hvm_io_handler *handler = hvm_next_io_handler(d);

      if ( handler == NULL )
          return;

      handler->type = IOREQ_TYPE_COPY;
      handler->ops = &mmio_ops;
      handler->mmio.ops = ops;
  }
  ```

  `d->arch.hvm.io_handler_count` is incremented *before* `handler->type`, `handler->ops`, and `handler->mmio.ops` are initialized, with no lock and no memory barrier. Because `d->arch.hvm.io_handler` is zero-initialized (`xzalloc_array` at `hvm.c:637`) and `IOREQ_TYPE_PIO == 0` (`xen/include/public/hvm/ioreq.h:18`), a concurrent vCPU executing a PIO exit in `hvm_find_io_handler()` (`intercept.c:223-233`) can observe the incremented `io_handler_count`, read zero-initialized `handler->type == IOREQ_TYPE_PIO`, pass `handler->type == p->type`, and immediately call `ops->accept(handler, p)` with `ops == NULL` (hypervisor NULL pointer dereference). Likewise, a concurrent MMIO exit that observes `handler->type == IOREQ_TYPE_COPY` before `handler->ops` or `handler->mmio.ops` is written dereferences `NULL` in `ops->accept()` or `hvm_mmio_accept()` (`handler->mmio.ops->check`, `intercept.c:30`).
- **Preconditions (and Qubes defaults):**
  - Requires an SMP PVH dom0 (`dom0=pvh`; Qubes default is PV dom0, `opt_dom0_pvh = false`, `CONFIG_HAS_VPCI_GUEST_SUPPORT` unset on x86).
  - Requires runtime `init_msix()` when `d->arch.hvm.msix_tables` is empty (first hot-added MSI-X device, or after `cleanup_msix()` emptied `msix_tables`) racing with a PIO or MMIO exit on another vCPU of PVH dom0.
- **Duplicate search:**
  - Newest upstream (`QubesOS/xen` `dev-qubes` commit `119f9b8f47`): both `xen/drivers/vpci/msix.c:794-795` and `xen/arch/x86/hvm/intercept.c:251-277` are unchanged.
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/vpci/msix.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no existing report of this runtime `register_mmio_handler()` NULL-dereference race.
  - Other tree (`r43`): identical code at `xen/drivers/vpci/msix.c:787-788` and `xen/arch/x86/hvm/intercept.c`.
- **Variants (`xenidx.py`):**
  - `xenidx.py query "register_mmio_handler called when list is empty"` rank 2: `register_vpci_mmcfg_handler()` (`xen/arch/x86/hvm/io.c:529-530`, reachable at runtime via `PHYSDEVOP_pci_mmcfg_reserved`) has the same unsynchronized runtime `register_mmio_handler()` race if `mmcfg_regions` was empty.
  - `msixtbl_init()` (`xen/arch/x86/hvm/vmsi.c:734-739`, invoked from `pdev_msix_assign()` during PCI assignment to a running HVM domain) also calls `hvm_next_io_handler()` without pausing `d` or synchronizing with `hvm_find_io_handler()` (outside chunk X44-0311).
- **Ratings:**
  - `defect: high` — direct hypervisor NULL pointer dereference data race on concurrent PIO/MMIO exits during runtime `init_msix()`.
  - `trigger under Qubes defaults: low` — unreachable under Qubes defaults (dom0 is PV, `has_vpci(d)` is false for every domain) and requires non-default SMP `dom0=pvh` plus dom0 runtime PCI add/reset/deassign racing with a PIO/MMIO exit.

---

## Non-memory-safety observations (not filed as leads)

For completeness, the following D0-only non-memory-safety quirks were observed and excluded from leads under Method step 3:
- `xen/drivers/vpci/msi.c:42-44,87,287`: `init_msi()` relies on debug-only `ASSERT(pdev->msi_maxvec <= 32)`; if non-compliant hardware advertises reserved `QMASK` 6 or 7 (`msi_maxvec` 64 or 128), storing into `msi->vectors : 6` truncates to 0 when MSI is disabled, though `allocate_pirq()` (`xen/arch/x86/irq.c:2943`) enforces `MAX_MSI_IRQS=32` so `msi->enabled` cannot become true with `vectors > 32` or `0`.
- `xen/drivers/vpci/msix.c:434`: `adjacent_write()` tests `VMSIX_ADDR_IN_RANGE(addr, vpci, VPCI_MSIX_PBA)` on the start address only rather than `addr` and `addr + len - 1`, contrary to the comment at lines 429-432 (only relevant to PBA write filtering if domU vPCI were enabled).
- `xen/drivers/vpci/msix.c:385,511`: `msix_read()` and `msix_write()` compute `offset = addr & (PCI_MSIX_ENTRY_SIZE - 1)` instead of `(addr - start) & (PCI_MSIX_ENTRY_SIZE - 1)`, which swaps `[0..7]` and `[8..15]` for a QWORD-aligned (`offset % 16 == 8`) MSI-X table without causing OOB indexing in `get_entry()`.
- `xen/drivers/vpci/msi.c:197-209` and `xen/drivers/vpci/msix.c:663-680`: `cleanup_msi(pdev, false)` and `cleanup_msix(pdev, false)` free `vpci->msi`/`vpci->msix` without disabling bound PIRQs, leaking PIRQ bindings across `PHYSDEVOP_pci_device_reset` (`vpci_reset_device()`).
