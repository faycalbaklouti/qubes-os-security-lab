# Bug-Class Checklist for Chunk X44-0153

Scope reviewed:
- `xen/drivers/passthrough/amd/iommu_cmd.c:1-391` (15 functions)
- `xen/drivers/passthrough/amd/iommu_detect.c:1-246` (4 functions)

Note on `scope.tsv` reachability classification:
- `xen/drivers/passthrough/amd/iommu_detect.c` is listed as class `G` in `scope.tsv`, but all four functions (`get_iommu_msi_capabilities`, `get_iommu_capabilities`, `get_iommu_features`, `amd_iommu_detect_one_acpi`) are marked `__init`, called only during ACPI IVRS boot setup (`detect_iommu_acpi`, `amd_iommu_prepare_one`), and discarded before any domain starts.
- In `xen/drivers/passthrough/amd/iommu_cmd.c`, `invalidate_iommu_all` and `amd_iommu_flush_all_caches` are called only from `enable_iommu` (`iommu_init.c:917`, boot and dom0 S3 resume). The remaining functions are reached from passthrough-domain P2M/memory/grant flushes, device lifecycle paths, and hardware interrupt context via `do_IRQ -> desc->handler->ack -> move_native_irq -> set_msi_affinity / set_ioapic_affinity_irq -> iommu_update_ire_from_{msi,apic} -> amd_iommu_flush_intremap` (a path not explicitly listed in `scope.tsv`).

## a. Sizes, counts, and indices from a guest
- Checked `send_iommu_command` (`iommu_cmd.c:34-48`): ring tail advances by constant `sizeof(cmd_entry_t)` (16 bytes), wraps at `iommu->cmd_buffer.size` (power-of-2 multiple of `PAGE_SIZE`, bounded by `IOMMU_CMD_BUFFER_MAX_ENTRIES` in `iommu_init.c:1021`), and compares against `readl(HEAD) & IOMMU_RING_BUFFER_PTR_MASK` (`0x0007FFF0U`).
- Checked `flush_command_buffer` (`iommu_cmd.c:73,80,85,100`): `timeout = start + (timeout_base ?: 100) * MILLISECS(threshold)`. With default `timeout_base` (`0` -> `100`, or `iommu_dev_iotlb_timeout` = `1000`), even at maximum `unsigned int threshold = 0xffffffff`, `1000 * 10^6 * 0xffffffff` stays below `INT64_MAX`. Line 100 divides `(NOW() - start)` (nanoseconds) by `10000000` (10 ms units) while printing `%lums` (non-security log-unit bug).
- Checked `invalidate_iommu_pages` (`iommu_cmd.c:111-155`) and `invalidate_iotlb_pages` (`iommu_cmd.c:168-226`): `order` is checked against `{0, 9, 18}` and all callers (`iommu_map.c:638,640,642`, `iommu_cmd.c:358,376`, `pci_amd_iommu.c:282`) pass only literals `0`, `9`, or `18`, so `1ULL << (order - 1 + PAGE_SHIFT)` shifts by 20 or 29 with no UB. `amd_iommu_flush_pages` (`iommu_cmd.c:364`) converts `dfn` via `__dfn_to_daddr(dfn)` (`(uint64_t)(dfn) << 12`).
- Checked bitfield insertion in `invalidate_iotlb_pages` (`iommu_cmd.c:213-215`): `set_field_in_reg_u32(sflag, 0, IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK, IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK, &entry)` passes `IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK` (`1`) as the shift instead of `IOMMU_INV_IOTLB_PAGES_S_FLAG_SHIFT` (`0`), making `(sflag << 1) & 1 == 0` unconditionally so the `S` bit is never set.
- Checked `amd_iommu_flush_all_iotlbs` (`iommu_cmd.c:319-325`): `u8 devfn += pdev->phantom_stride` terminates in at most 8 iterations within the slot (or 1 iteration when `phantom_stride == 0`).
- Checked `iommu_detect.c`: `get_iommu_features` (`71-72`) and `amd_iommu_detect_one_acpi` (`142,206-208`) check `ivhd_block->header.length < sizeof(*ivhd_block)` and cap `amd_iommu_max_paging_mode` with `4 + hats` (`hats` is a 2-bit unsigned bitfield).
- Leads produced: `X44-0153-02`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all indexing operations in `iommu_cmd.c` (`cmd[0..3]` constant indices; `iommu->cmd_buffer.buffer + iommu->cmd_buffer.tail` indexed by hypervisor ring pointer) and `iommu_detect.c` (no array indexing).
- No guest-controlled array indices exist in this chunk.
- Leads produced: none.

## c. Guest memory reads (double fetch) and `copy_from_guest` / `copy_to_guest`
- Checked both files for any `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_*`, or direct guest memory accesses.
- Neither file accesses guest memory directly. `flush_command_buffer` (`iommu_cmd.c:75,81`) accesses hypervisor per-CPU RAM (`poll_slot`) via `ACCESS_ONCE`.
- Leads produced: none.

## d. Locking, lock ordering, RCU, teardown races, and use-after-free
- Checked `iommu->lock` usage across `iommu_cmd.c` and all callers in `pci_amd_iommu.c`, `iommu_intr.c`, and `iommu_init.c`: `send_iommu_command` (`iommu_cmd.c:32,54`) acquires and releases `iommu->lock` with `spin_lock_irqsave`/`spin_unlock_irqrestore`; no caller holds `iommu->lock` across `amd_iommu_flush_*`.
- Checked `flush_command_buffer` (`iommu_cmd.c:57-93`): uses a single `static DEFINE_PER_CPU(uint64_t, poll_slot)` with binary states `CMD_COMPLETION_INIT` (`0`) and `CMD_COMPLETION_DONE` (`1`) while interrupts are enabled (at lines 75-76 before `send_iommu_command`, and throughout the wait loop at lines 78-93). Hardware interrupts on the same pCPU reach `flush_command_buffer` via `do_IRQ -> ack -> move_native_irq -> set_msi_affinity / set_ioapic_affinity_irq -> iommu_update_ire_from_{msi,apic} -> amd_iommu_flush_intremap -> flush_command_buffer`, re-entering on the same `this_cpu(poll_slot)` and allowing premature return of outer or inner flushes plus delayed writes from in-flight `COMPLETION_WAIT` commands that poison subsequent flushes on that CPU.
- Checked `amd_iommu_flush_all_iotlbs` (`iommu_cmd.c:317-326`): iterates `for_each_pdev(d, pdev)` over `d->pdev_list` (and `dom_xen->pdev_list` via `_amd_iommu_flush_pages:352`) without holding `d->pci_lock` or `pcidevs_lock()`, racing with `write_lock(&d->pci_lock)` mutations (`list_del`, `list_add`, `free_pdev`) in `pci_amd_iommu.c:488-496` and `pci.c:975-1015`.
- Checked `flush_command_buffer` (`iommu_cmd.c:73,85`): `threshold |= threshold << 1` is an unlocked read-modify-write on a shared static `__read_mostly` variable, affecting only warning log frequency.
- Checked `iommu_cmd.c:34-52` vs `iommu_init.c:201-205` (outside this chunk, dom0 S3 resume): `set_iommu_command_buffer_control` resets hardware HEAD/TAIL to 0 on S3 resume without resetting `iommu->cmd_buffer.tail`.
- Checked `iommu_detect.c`: `__init` single-threaded boot code; initializes `iommu->lock` and `ats_devices` (`162-163`) before publishing `iommu` on `amd_iommu_head` (`235`).
- Leads produced: `X44-0153-01`, `X44-0153-03`.

## e. Reference counts
- Checked every function in `iommu_cmd.c` and `iommu_detect.c` for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, and grant reference operations.
- Neither file manipulates reference counts directly. Callers such as `xen/common/memory.c:1063-1075` rely on `iommu_iotlb_flush()` completing before dropping page references with `put_page()`, which is violated when `X44-0153-01` or `X44-0153-02` leaves translations live.
- Leads produced: none (consequence captured under `X44-0153-01`, `X44-0153-02`).

## f. Error paths leaving state half-updated
- Checked `iommu_cmd.c`: all functions return `void`. Early returns in `amd_iommu_flush_iotlb` (`285-301`) occur before emitting any command or modifying state.
- Checked `iommu_detect.c`: `get_iommu_msi_capabilities` (`32-33`) and `get_iommu_capabilities` (`52-53`) return `-ENODEV` cleanly; `amd_iommu_detect_one_acpi` (`217-243`) frees `iommu->domid_map` and `iommu` on all failure paths prior to `list_add_tail` (`235`). A `pci_ro_device()` failure (`230-233`) logs an error and clears `rt = 0` (`236`) so the IOMMU still registers (boot-only).
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked both files for hypercall continuations and unbounded loops.
- `send_iommu_command` (`iommu_cmd.c:38-45`) spins with IRQs disabled while the command ring is full; ring sizing (`iommu_init.c:1021-1024`) guarantees at least `num_present_cpus() * 2 + 1` slots (minimum 256 entries), so normal synchronous commands drain without stalling.
- `flush_command_buffer` (`iommu_cmd.c:81-93`) intentionally spins until hardware writes `CMD_COMPLETION_DONE` without aborting on timeout (per XSA-373 commit `e4fee66043`), relying on hardware command execution and hardware ATS invalidation timeouts.
- `amd_iommu_flush_all_iotlbs` (`iommu_cmd.c:317-326`) loops over PCI devices assigned to the domain (and at most 8 phantom functions per device).
- Leads produced: none.

## h. `ASSERT()`-only checks and guest-reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- Checked `ASSERT(order == 0 || order == 9 || order == 18)` in `invalidate_iommu_pages` (`iommu_cmd.c:111`) and `invalidate_iotlb_pages` (`iommu_cmd.c:168`): all call sites pass only literal orders `0`, `9`, or `18`, so release builds cannot receive an out-of-range order.
- Checked `ASSERT(iommu->mmio_base)` in `get_iommu_features` (`iommu_detect.c:61`): `__init`-only, caller maps and checks `iommu->mmio_base` first.
- Checked `amd_iommu_flush_iotlb` (`iommu_cmd.c:288`) calling `pci_ats_enabled(pdev)` (`xen/drivers/passthrough/ats.h:30-41`): `pci_ats_enabled()` executes a live `pci_find_ext_capability(pdev, PCI_EXT_CAP_ID_ATS)` followed by `BUG_ON(!pos)` (active in release builds). `amd_iommu_flush_all_iotlbs` (`iommu_cmd.c:317-322`) invokes `amd_iommu_flush_iotlb()` on every `pdev` of `d` (and `dom_xen` for hwdom) without checking `pci_ats_device(pdev)` or `pdev->ats.cap_pos`, and even on an ATS-capable passthrough device, a device reset/D3cold causing config reads of `0` or `0xFFFFFFFF` makes `pci_find_ext_capability()` return `0` and trigger `BUG_ON(!pos)`.
- Leads produced: `X44-0153-04`.

## i. Uninitialised data copied to a guest
- Checked all command buffers (`cmd[4]`) in `iommu_cmd.c`: `flush_command_buffer` (`64-71`), `invalidate_iommu_pages` (`132-156`), `invalidate_iotlb_pages` (`185-225`), `invalidate_dev_table_entry` (`235-244`), `invalidate_interrupt_table` (`253-261`), and `invalidate_iommu_all` (`269-274`) initialize all four `uint32_t` words and zero reserved bits before passing `cmd` to `send_iommu_command`.
- Neither file copies data to guests.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- No 32-bit compat structures or translations exist in either file.
- Checked PV / HVM / PVH and multi-vCPU interactions: HVM driver domains (`sys-net`, `sys-usb`, default `vcpus=2`) trigger `hvm_migrate_pirqs(v)` from `svm.c:954` on AMD when vCPUs migrate across pCPUs (with `pirq_dpci->gmsi.posted == false` on AMD), and PV/PVH domains with pirqs trigger `pirq_set_affinity()` via `EVTCHNOP_bind_vcpu` (`event_channel.c:1233`) or `evtchn_move_pirqs()` (`event_channel.c:1727`). Both paths set `IRQ_MOVE_PENDING`, causing subsequent interrupts on a pCPU running `flush_command_buffer` from another vCPU's memory/P2M op to re-enter `flush_command_buffer`.
- Leads produced: `X44-0153-01`.

## k. XSM privilege checks
- Checked all external entry points reaching `iommu_cmd.c`: memory hypercalls (`XENMEM_*`), grant unmap (`GNTTABOP_unmap_grant_ref`), `EVTCHNOP_bind_vcpu`, and hardware IRQ delivery (`do_IRQ`) are all reachable by an unprivileged HVM/PVH driver domain with PCI passthrough under Qubes OS's default dummy XSM policy (XSM off). Device assign/deassign/remove paths (`amd_iommu_flush_device`) require dom0/toolstack privileges.
- `iommu_detect.c` is `__init` boot-only and has no runtime entry point.
- Leads produced: none (supports reachability of `X44-0153-01` through `X44-0153-04`).

## l. Chunk XSA history
- Checked `xsa-history.tsv` and upstream git commits for `xen/drivers/passthrough/amd/iommu_cmd.c`:
  - **XSA-373 / CVE-2021-28692** (`df242851ddc9`, `c4e4434357`, `e4fee66043`) fixed dropped commands and premature completion timeouts in `send_iommu_command()` / `flush_command_buffer()` so callers could not free unmapped pages before IOMMU TLB invalidation completed or allow a late completion to satisfy a later wait. However, the follow-up commits `b175fc0c12` ("AMD/IOMMU: redo awaiting of command completion") and `f95b7b37cf` ("AMD/IOMMU: re-work locking around sending of commands") moved `flush_command_buffer()` out from under `spin_lock_irqsave(&iommu->lock)` while using a single binary `DEFINE_PER_CPU(uint64_t, poll_slot)`, re-introducing premature completion and late-write completion poisoning through IRQ reentrancy (`do_IRQ -> move_native_irq -> amd_iommu_flush_intremap -> flush_command_buffer`).
  - **XSA-442 / CVE-2023-34326** (`5fc98b97084a`) added `invalidate_iommu_pages(iommu, INV_IOMMU_ALL_PAGES_ADDRESS, domid, 0)` + `flush_command_buffer(iommu, 0)` in `amd_iommu_flush_device()` (`iommu_cmd.c:374-378`) after DTE invalidation when `domid != DOMID_INVALID`. The DTE-then-TLB ordering is complete for non-ATS hardware (the commit explicitly excluded ATS as unsupported for security), though both `flush_command_buffer()` calls remain subject to the `poll_slot` reentrancy in `X44-0153-01`.
- `xen/drivers/passthrough/amd/iommu_detect.c` has no XSA history.
- Leads produced: `X44-0153-01`.
