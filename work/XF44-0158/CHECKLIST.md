# Bug-Class Checklist — X44-0158 (`xen/drivers/passthrough/amd/pci_amd_iommu.c:1-799`, tree `r44`)

## Reachability Note Check (`scope.tsv`)

`scope.tsv` describes `xen/drivers/passthrough/amd/pci_amd_iommu.c` as:
> PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device

Checked against `r44` code:
- **Understated in `scope.tsv`:** Any unprivileged PV, PVH, or HVM guest (even with no PCI passthrough devices) reaches `find_iommu_for_device()` (`pci_amd_iommu.c:35-64`) via `HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map)` (`xen/common/memory.c:1995-2020`, no XSM check) -> `iommu_get_reserved_device_memory()` -> `amd_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/amd/iommu_map.c:720`), with `pcidevs_lock()` explicitly dropped before the call.
- **Accurately in scope:** Stubdom/guest MSI and MSI-X updates reach `find_iommu_for_device()` (`iommu_intr.c:506`) and `get_dma_requestor_id()` (`iommu_intr.c:422`); device DMA faults in `parse_event_log_entry()` (`iommu_init.c:577`) call `get_dma_requestor_id()`; guest p2m/grant mapping calls `amd_iommu_alloc_root()` (`iommu_map.c:427`) lazily and (under non-default `ats=1`) `amd_iommu_flush_iotlb()` (`iommu_cmd.c:291,303`). Device isolation across assignment, deassignment, and quarantine runs through `reassign_device()`, `amd_iommu_setup_domain_device()`, and `amd_iommu_disable_domain_device()`.
- **Overstated in `scope.tsv`:** EOI handling does not enter `pci_amd_iommu.c`; IOMMU fault handling itself lives in `iommu_init.c` (calling only `get_dma_requestor_id()` here). Boot-only functions (`acpi_ivrs_init`, `iov_detect`, `iov_enable_xt`, `amd_iommu_hwdom_init`), dom0-only PCI/domctl hooks (`amd_iommu_domain_init`, `amd_iommu_assign_device`, `amd_iommu_add_device`, `amd_iommu_remove_device`, `amd_iommu_group_id`), teardown hooks (`amd_iommu_clear_root_pgtable`, `amd_iommu_domain_destroy`), and debug keyhandler `'o'` (`amd_dump_page_table_level`, `amd_dump_page_tables`) are not directly callable by guests.

---

## Bug Classes (a–l)

### a. Sizes, counts, and indices from a guest
- Checked `find_iommu_for_device()` (`pci_amd_iommu.c:39,44`): unsigned `sbdf.bdf >= ivrs_bdf_entries` check prevents OOB; `bd0 = sbdf.bdf & ~PCI_FUNC(~0)` satisfies `bd0 <= sbdf.bdf < ivrs_bdf_entries`.
- Checked `get_dma_requestor_id()` (`pci_amd_iommu.c:74-85`): `BUG_ON(bdf >= ivrs_bdf_entries)` at `:79`; `ivrs_bdf_entries` is rounded up to function 7 (`(ret | PCI_FUNC(~0)) + 1` at `iommu_acpi.c:1296`), keeping phantom-function BDFs in the same slot within bounds; `dte_requestor_id` is bounded `< ivrs_bdf_entries` at `iommu_acpi.c:545,595` and `pci_amd_iommu.c:39`. Noted dom0-only missing `get_ivrs_mappings(seg)` NULL checks in `amd_iommu_assign_device()` (`:525-527`, before `find_iommu_for_device()`) and `amd_iommu_group_id()` (`:703`).
- Checked `amd_iommu_domain_init()` (`:371-372`): `1UL << (domain_max_paddr_bits(d) - PAGE_SHIFT)` shifts by `<= 40` on x86_64 (`domain_max_paddr_bits` capped at 48/52), no shift overflow or zero argument to `amd_iommu_get_paging_mode()`.
- Checked `amd_iommu_add_device()` (`:599-601,624`): `bdf = PCI_BDF(pdev->bus, devfn)` is bounded `< ivrs_bdf_entries` after `find_iommu_for_device(pdev->sbdf)`; `bdf * IOMMU_DEV_TABLE_ENTRY_SIZE` (`<= 65535 * 32`) fits in `dev_table.buffer` (`iommu_init.c:951`).
- Checked `amd_dump_page_table_level()` (`:715,720,730,738`): `index` bounded `< PTE_PER_TABLE_SIZE` (512), `level >= 1`, `pde->next_level == level - 1`.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array subscript in `pci_amd_iommu.c`: `ivrs_mappings[sbdf.bdf]`, `ivrs_mappings[bd0]` (`:42,46,48,53,59,63`), `ivrs_mappings[bdf]`, `ivrs_mappings[req_id]` (`:80,81,151,160,511,529,537,601,605,606,612,614,625,635,682,692-694`), `table[req_id]` (`:159,426`), `table_vaddr[index]` (`:722`).
- None of these subscripts take a guest-supplied index; all derive from kernel `struct pci_dev`, ACPI/IOMMU metadata, or kernel-bounded `0..ivrs_bdf_entries` / `0..511` loops.
- Leads produced: none.

### c. Guest memory read twice (double fetch) and `copy_{from,to}_guest` / `guest_handle_okay`
- Checked all 799 lines of `pci_amd_iommu.c`: no guest memory reads or writes (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_*`) occur anywhere in this file.
- Leads produced: none.

### d. Locking, lock ordering, RCU, teardown races, and use-after-free
- Checked `find_iommu_for_device()` (`pci_amd_iommu.c:42-61`):
  - No lock serializes the fallback copy into `ivrs_mappings[sbdf.bdf]`, and no `smp_wmb()` / `write_atomic()` orders the struct assignment before `ivrs_mappings[sbdf.bdf].iommu = ivrs_mappings[bd0].iommu` (`:59`). Concurrent callers—including unprivileged guests via `XENMEM_reserved_device_memory_map` (`iommu_map.c:720`, called after dropping `pcidevs_lock()`)—race on `ivrs_mappings[sbdf.bdf]`.
  - `struct ivrs_mappings tmp = ivrs_mappings[bd0]; ivrs_mappings[sbdf.bdf] = tmp;` (`:48,53`) bitwise-copies `bd0`'s live `spinlock_t intremap_lock` (copying a locked spinlock if `bd0` is concurrently updating an MSI IRTE -> permanent spinlock deadlock) and shallow-copies `bd0`'s `intremap_table` and `intremap_inuse` pointers while rewriting `dte_requestor_id` to `sbdf.bdf` (`:51-52`). Subsequent MSI updates for `bd0` and `sbdf.bdf` mutate the same `intremap_table`/`intremap_inuse` under two different `intremap_lock`s, `amd_iommu_add_device()` (`:606`) skips table allocation and `dt[sbdf.bdf].it_root` programming because `intremap_table != NULL`, and removing `sbdf.bdf` before `bd0` frees `bd0`'s live table/bitmap (UAF + double-free).
- Checked `amd_iommu_remove_device()` (`pci_amd_iommu.c:675,691-695`) with `iommu_remove_device()` (`pci.c:1548-1567`), `amd_iommu_setup_device_table()` (`iommu_init.c:1307-1310`), and `amd_iommu_free_intremap_table()` (`iommu_intr.c:580-604`):
  - `iommu_remove_device()` removes phantom functions before the base function, whereas `amd_iommu_free_intremap_table()` only zaps matching pointers forward (`bdf + i`), causing immediate double-free of shared `intremap_table` and `intremap_inuse` when removing a boot-initialized phantom-function device.
  - `amd_iommu_remove_device()` frees `intremap_table` without clearing `dt[bdf].it_root` or flushing the interrupt remapping cache (`amd_iommu_flush_intremap()`), leaving `dte->it_root` pointing at freed xenheap memory (which `amd_iommu_setup_domain_device()` `:189` checks to re-enable `INT_CONTROL_TRANSLATED`).
- Checked `hd->arch.mapping_lock` (`allocate_domain_resources:92`, `amd_iommu_clear_root_pgtable:556`), `iommu->lock` (`amd_iommu_setup_domain_device:173-267`, `amd_iommu_disable_domain_device:428-459`, `amd_iommu_add_device:621-627`), and `source->pci_lock`/`target->pci_lock` (`reassign_device:488-496`): all balanced on every return path, consistent lock ordering (`pcidevs_lock` outside `mapping_lock`/`iommu->lock`/`pci_lock`, `source->pci_lock` unlocked before `target->pci_lock`, `iommu->lock` unlocked before `amd_iommu_flush_device()`).
- Checked debug keyhandler `'o'` (`amd_dump_page_tables:754-764`, `amd_dump_page_table_level:708-752`): noted dom0/console-only race where page tables are walked without `hd->arch.mapping_lock` across `process_pending_softirqs()` (`:725`).
- Leads produced: `X44-0158-01`, `X44-0158-02`.

### e. Reference counts and resource lifetime
- Checked entire file: no `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, or grant map reference counting in `pci_amd_iommu.c`.
- Checked `iommu_alloc_domid()` / `iommu_free_domid()` (`amd_iommu_add_device:640-653`, `amd_iommu_remove_device:688-689`): `fresh_domid` prevents double-free on failure, and `iommu_free_domid(DOMID_INVALID, ...)` is a no-op (`x86/iommu.c:583`).
- Checked `amd_iommu_reserve_domain_unity_map()` / `unmap()` (`reassign_device:504-514`, `amd_iommu_assign_device:528-547`, `amd_iommu_add_device:633-638`, `amd_iommu_remove_device:680-684`): noted dom0-only phantom-function quirk where `assign_device()` (`pci.c:1633-1643`) sets `pdev->domain = d` on the base function and then calls `amd_iommu_assign_device()` -> `reassign_device(d, d, phantom_devfn, pdev)`, so `reassign_device:509` immediately unmaps the phantom function's unity map just mapped at `:528`.
- Checked `intremap_table`/`intremap_inuse` ownership across `find_iommu_for_device:48-53`, `amd_iommu_add_device:604-619`, and `amd_iommu_remove_device:691-694` (covered under `X44-0158-01` and `X44-0158-02`).
- Leads produced: `X44-0158-01`, `X44-0158-02`.

### f. Error paths leaving state half-updated
- Checked `amd_iommu_setup_domain_device()` (`:146-148,181-186,216-227`): releases `iommu->lock` before returning error; `cmpxchg16b` failure leaves DTE unchanged.
- Checked `amd_iommu_assign_device()` (`:531-547`): unmaps unity ranges on `reassign_device()` failure and calls `domain_crash(d)` if unmap rollback fails.
- Checked `amd_iommu_add_device()` (`:604-655`): `fresh_domid` freed if `amd_iommu_setup_domain_device()` fails; noted minor dom0-only leftover where `unity_map` mapped at `:633` is not unmapped on `:644` or `:649` failure (typically `hwdom` where unity maps persist).
- Checked `amd_iommu_disable_domain_device()` (`:420-421`) and `reassign_device()` (`:477-484`) + `amd_iommu_setup_domain_device()` (`:277-283`): under non-default `ats=1`, ATS enable/disable and device IOTLB invalidation can be left out of sync across reassignment and disable.
- Leads produced: `X44-0158-03`, `X44-0158-04`.

### g. Hypercall continuations and preemption
- Checked all loops in `pci_amd_iommu.c`:
  - `any_pdev_behind_iommu()` (`:105`): iterates `d->pdev_list` (bounded by physical PCI devices assigned to `d`).
  - `amd_iommu_hwdom_init()` (`:395`) and `amd_iommu_add_device()` (`:578`): iterate `amd_iommu_head` (bounded by hardware IOMMUs).
  - `amd_dump_page_table_level()` (`:720-749`): calls `process_pending_softirqs()` every 2 PTEs (debug keyhandler `'o'`, dom0/console only).
- No hypercall continuations in this file. Noted caller-side (outside chunk): `amd_iommu_get_reserved_device_memory()` (`iommu_map.c:702-723`) iterates `0..ivrs_bdf_entries` without preemption on guest `XENMEM_reserved_device_memory_map`.
- Leads produced: none.

### h. `ASSERT()` (absent in release builds) and reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Verified Qubes `r44/xen/.config` has `# CONFIG_DEBUG is not set`, so all `ASSERT()` macros compile out while `BUG()`/`BUG_ON()`/`domain_crash()` remain active.
- Checked all `ASSERT()` sites in `pci_amd_iommu.c`: `:183` (`rc < 0`), `:253-260` (unchanged DTE fields on in-place update), `:275,418` (`pcidevs_locked()`, satisfied by all callers), `:564` (`!root_table`, guaranteed after `iommu_free_pgtables()`). None guard untrusted guest input.
- Checked all `BUG()`/`BUG_ON()`/`domain_crash()` sites in `pci_amd_iommu.c`:
  - `:79 BUG_ON(bdf >= ivrs_bdf_entries)` in `get_dma_requestor_id()`: safe on guest-reachable callers; noted dom0-only unchecked call from `amd_iommu_assign_device:527`.
  - `:144,423 BUG_ON(!paging_mode || !dev_table.buffer)`: boot-initialized invariants.
  - `:295 BUG_ON(!rc)` (`acpi_ivrs_init`) and `:393,399 BUG()` (`amd_iommu_hwdom_init`): boot-only.
  - `:545 domain_crash(d)` (`amd_iommu_assign_device`): dom0-only rollback failure path.
- Checked indirect `BUG_ON` calls from `pci_amd_iommu.c`:
  - `amd_iommu_disable_domain_device()` (`:420-421`) calls `disable_ats_device(pdev)` (`ats.c:72: BUG_ON(!pdev->ats.cap_pos)`) whenever `pci_ats_device(pdev) && pci_ats_enabled(pdev)` without checking `use_ats(pdev, iommu, ivrs_dev)` / `pdev->ats.cap_pos` or `devfn == pdev->devfn`. Under `ats=1`, if `ATS_ENABLE` is set on a device where `use_ats()` was false (e.g., `block_ats` or no IOMMU IOTLB cap), this hits `BUG_ON(!pdev->ats.cap_pos)`; if called again after `iommu_dev_iotlb_flush_timeout()` or across phantom functions with `ATS_ENABLE` still reading 1, `list_del(&pdev->ats.list)` dereferences poisoned list pointers.
- Leads produced: `X44-0158-03`.

### i. Uninitialised data copied to a guest
- Checked entire file: no structures or buffers are copied to guest memory in `pci_amd_iommu.c`.
- Leads produced: none.

### j. 32-bit compat, PV vs HVM vs PVH differences, and other vCPUs
- `CONFIG_PV32` is disabled in Qubes `r44/xen/.config`; no compat translation exists in `pci_amd_iommu.c`.
- `CONFIG_PV=y` is enabled in Qubes (PV64 dom0 and PV64 Linux stubdomains). Checked `reassign_device()` (`pci_amd_iommu.c:462-520`) against Intel VT-d `reassign_device_ownership()` (`vtd/iommu.c:2768-2777`): VT-d sets `untrusted_msi = true` when `!iommu_intremap && !is_hardware_domain(target) && !is_system_domain(target)` so `entry.S:464` invokes `check_for_unexpected_msi(0x80)` on PV `int $0x80`. `pci_amd_iommu.c` never sets `untrusted_msi = true` (confirmed by upstream commit `9cf1318a32`, which explicitly noted AMD IOMMU was not handled yet).
- Checked multi-vCPU concurrency: `find_iommu_for_device()` (`:42-61`) races across concurrent vCPUs invoking `XENMEM_reserved_device_memory_map` and concurrent `bd0` MSI updates holding `intremap_lock`.
- Leads produced: `X44-0158-01`, `X44-0158-05`.

### k. XSM checks
- `pci_amd_iommu.c` has no direct `xsm_*` calls; verified callers:
  - `XEN_DOMCTL_{assign_device,deassign_device,get_device_group}`: gated by `do_domctl` + `xsm_get_device_group(XSM_PRIV)` (`pci.c:1776`), dom0-only under dummy XSM.
  - `PHYSDEVOP_manage_pci_{add,add_ext,remove}`: gated by `xsm_resource_{plug,unplug}_pci(XSM_PRIV)` (`pci.c:679,840`), dom0-only under dummy XSM.
  - `XEN_SYSCTL_debug_keys`: gated by `do_sysctl`, dom0-only.
  - `HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map)` (`xen/common/memory.c:1995-2020`): has no XSM check and no `is_hardware_domain`/`is_control_domain` check, letting any unprivileged PV/PVH/HVM guest call `amd_iommu_get_reserved_device_memory()` -> `find_iommu_for_device()` (`iommu_map.c:720`).
- Leads produced: `X44-0158-01` (unprivileged reachability path into `find_iommu_for_device()`).

### l. Historical XSAs touching `pci_amd_iommu.c`
Checked every XSA listed in `xsa-history.tsv` for `xen/drivers/passthrough/amd/pci_amd_iommu.c`:
1. **XSA-36 (`668635a35e65`)** — per-device interrupt remapping tables by default (`amd_iommu_perdev_intremap = true`):
   - Checked whether per-device isolation holds everywhere in `pci_amd_iommu.c`. Found it is broken by `find_iommu_for_device()` (`:48-59`), which copies `bd0`'s `intremap_table` and `intremap_inuse` pointers into `ivrs_mappings[sbdf.bdf]` for non-zero functions missing from IVRS, defeating per-device isolation and causing `amd_iommu_add_device()` (`:606`) to skip allocating a dedicated table -> `X44-0158-01`.
2. **XSA-207 (`8709b10c7f66`)** — on-demand root page table allocation (`amd_iommu_alloc_root()`):
   - Checked `amd_iommu_alloc_root()` (`:351-363`), `allocate_domain_resources()` (`:87-97`), `amd_iommu_clear_root_pgtable()` (`:552-559`), and `amd_iommu_domain_destroy()` (`:561-565`). Root table is allocated once under `mapping_lock` (skipping `dom_io`), cleared under `mapping_lock` after `spin_barrier`, and freed via `hd->arch.pgtables.list`. Fix complete.
3. **XSA-302 (`319f9a0ba94c`)** — PCI device quarantine via `dom_io`:
   - Checked `QUARANTINE_SKIP` (`:29,141,415,477`), `amd_iommu_disable_domain_device()` (`:429-451`, sets `v=1, tv=0, int_ctl=ABORTED, iv=1, ex=0, sys_mgt=ABORTED, ioctl=ABORTED` and flushes DTE + `prev_domid` TLB), and `amd_iommu_setup_domain_device()` (`:167-171`, uses `pdev->arch.amd.root_table` and `pdev->arch.pseudo_domid` for `dom_io`). Quarantine DMA blocking is intact when ATS is off; under `ats=1`, direct reassignment to `dom_io` when `!QUARANTINE_SKIP(dom_io, pdev)` (unity map or `scratch-page` quarantine) misses device IOTLB flush (`X44-0158-04`).
4. **XSA-311 (`b4f042236ae0`)** — static IOMMU page table height (`amd_iommu_domain_init()`):
   - Checked `amd_iommu_domain_init()` (`:368-384`): fixed height computed once at domain init from `domain_max_paddr_bits(d)` and `amd_iommu_min_paging_mode`, no dynamic `update_paging_mode()`. Fix complete.
5. **XSA-347 (`73f62c7380ed`)** — `union amd_iommu_pte` atomic PTE accesses:
   - Checked `amd_dump_page_table_level()` (`:712,722`), the only `amd_iommu_pte` use in this file. Fix complete here.
6. **XSA-378 (`34750a3eb022`)** — IVMD unity map handling:
   - Checked `amd_iommu_setup_domain_device()` (`:150-154,216-218`), `reassign_device()` (`:504-514`), `amd_iommu_assign_device()` (`:528-547`), `amd_iommu_add_device()` (`:633-638`), `amd_iommu_remove_device()` (`:680-684`). Return values checked on assign/reassign; `assign_device` rolls back or crashes target domain on unmap failure. Noted dom0-only phantom-function `source == d` unity_unmap mismatch at `:532` -> `:509`.
7. **XSA-400 (`1fa6e9aa3623`)** — direct in-place DTE reassignment with `cmpxchg16b`:
   - Checked `amd_iommu_setup_domain_device()` (`:175-285`), `reassign_device()` (`:477-485`), and `iov_detect()` (`:311`, enforces `cpu_has_cx16`). Atomic 128-bit DTE update via `cmpxchg16b` works for non-ATS DMA, but removing `amd_iommu_disable_domain_device()` from the `!QUARANTINE_SKIP` path left `amd_iommu_setup_domain_device:277` skipping `amd_iommu_flush_iotlb()` when `pci_ats_enabled(pdev)` is already true -> `X44-0158-04`.
8. **XSA-442 (`5fc98b97084a`)** — flush IOMMU TLB (`prev_domid`) when flushing DTE:
   - Checked all `amd_iommu_flush_device()` calls in `pci_amd_iommu.c` (`:204` `DOMID_INVALID` when `!v || !tv`, `:264` `prev_domid`, `:451` `prev_domid`, `:630` `DOMID_INVALID` before DMA enabled). IOMMU TLB flush is complete; XSA-442 explicitly left ATS device IOTLB flushing unaddressed (`X44-0158-04`).
- Leads produced: `X44-0158-01`, `X44-0158-04`.
