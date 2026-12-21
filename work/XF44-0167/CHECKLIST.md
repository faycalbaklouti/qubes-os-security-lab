# Bug-Class Checklist: X44-0167 (`xen/drivers/passthrough/vtd/iommu.h`, `xen/drivers/passthrough/vtd/qinval.c`)

Scope note check (`scope.tsv`):
- `xen/drivers/passthrough/vtd/iommu.h`: `scope.tsv` marks it class `G`. Its struct/macro definitions are included by `G` compile units, but its sole inline function `has_register_based_invalidation()` (`iommu.h:523-526`) is only called from boot, x2APIC init, dom0 S3 suspend/resume, and crash-shutdown paths (`iommu_alloc`, `vtd_setup`, `init_vtd_hw`, `disable_qinval`), so the function itself is not guest-reachable.
- `xen/drivers/passthrough/vtd/qinval.c`: `scope.tsv` accurately marks it class `G`. Sixteen runtime QI/flush helpers are reachable from driver domains (`sys-net`/`sys-usb`), passthrough HVM/PVH guests, and stub domains; five lifecycle/fallback functions (`iommu_flush_iec_global`, `enable_qinval`, `disable_qinval`, `vtd_flush_context_noop`, `vtd_flush_iotlb_noop`) are boot/S3/x2APIC/crash-only.

## a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, upper bounds)
- Checked `iommu.h` macros: `cap_ndoms` (`iommu.h:85`), `DMA_TLB_DID`/`DMA_CCMD_SID`/`DMA_CCMD_DID` (`iommu.h:109,156-157`), `context_set_address_width` (`iommu.h:229-230`: 32-bit mask `0xfffffff8` clears reserved bits 63:32 of `c.hi`; single caller `iommu.c:1589`), `level_size`/`align_to_level` (`iommu.h:247-248`: signed 32-bit `1 << ...` shift, unused in `r44`), `GET_IREMAP_ENTRY` (`iommu.h:367-372`: callers in `intremap.c` and `utils.c` pass bounded IRTE indices `< IREMAP_ENTRY_NR = 65536`).
- Checked `qinval.c` ring indexing and sizing: `QINVAL_MAX_ENTRY_NR` (`qinval.c:33`, 32768), `qinval_next_index` (`qinval.c:53-59`), `qinval_update_qtail` (`qinval.c:75-76`), `qi_map_entry` (`qinval.c:82-86`), `enable_qinval` (`qinval.c:514-527`: `BUILD_BUG_ON(CONFIG_NR_CPUS * 2 >= QINVAL_MAX_ENTRY_NR)`, `qi_pg_order` sized for `num_present_cpus() * 2 + 1`, assuming at most 1 operation+wait pair per CPU; hard-IRQ nesting allows 2 pairs per CPU).
- Checked `queue_invalidate_iotlb_sync` (`qinval.c:140,143`): `am` bounded `<= cap_max_amask_val` by `iommu_flush_iotlb_psi` (`iommu.c:673`); `addr` page-aligned and bounded by domain DFN range.
- Checked `dev_invalidate_iotlb` (`qinval.c:347,359-366`): `size_order` bounded by `cap_max_amask_val`; `sbit` address-mask encoding idempotent across loop iterations.
- Checked `queue_invalidate_wait` (`qinval.c:184-188,194,208`): `threshold |= threshold << 1` saturates at `0xffffffff`; line 208 divides `(NOW() - start)` by `10000000` (10 ms) while printing `ms` (minor log formatting error).
- Leads produced: `X44-0167-01` (2-slots-per-CPU sizing assumption violated by IRQ nesting), `X44-0167-02` (noted log unit divisor at `qinval.c:208`).

## b. Guest-controlled array indices without speculation barriers
- Checked all array indexing in chunk: `entries[index % 256]` in `GET_IREMAP_ENTRY` (`iommu.h:371`, Xen-allocated IRTE index), `entries[index % 256]` in `qi_map_entry` (`qinval.c:86`, hardware `DMAR_IQT_REG` tail), and `root_entry[pdev->bus]` / `ctxt_entry[pdev->devfn]` in `device_in_domain` (`qinval.c:301,304-305,308`, Xen-internal `uint8_t` PCI BDF fields). No guest-controlled array indices exist in this chunk.
- Leads produced: none.

## c. Guest memory accesses, double fetches, and `copy_{from,to}_guest`
- Checked all files in chunk (`iommu.h:1-528`, `qinval.c:1-617`): no `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or direct guest-memory dereferences occur.
- Leads produced: none.

## d. Locking, lock ordering, RCU, teardown races, and use-after-free
- Checked `iommu->register_lock` across `qinval_next_index`, `qinval_update_qtail`, `queue_invalidate_context_sync` (`qinval.c:98-112`), `queue_invalidate_iotlb_sync` (`qinval.c:128-146`), `queue_invalidate_wait` (`qinval.c:163-177`), `qinval_device_iotlb_sync` (`qinval.c:263-279`), `queue_invalidate_iec_sync` (`qinval.c:391-404`), `enable_qinval` (`qinval.c:539-561`), and `disable_qinval` (`qinval.c:590-601`).
- Checked `queue_invalidate_wait` (`qinval.c:157-210`): releases `iommu->register_lock` via `spin_unlock_irqrestore()` at line 177 (re-enabling IRQs for IRQs-enabled callers such as IOTLB/context/dev-IOTLB flushes) before polling `static DEFINE_PER_CPU(uint32_t, poll_slot)` at line 190. Hard IRQs (`do_IRQ` -> `move_native_irq` / `mask_IO_APIC_irq` -> `iommu_flush_iec_index` -> `queue_invalidate_iec_sync` -> `invalidate_sync` -> `queue_invalidate_wait`) re-enter on the same CPU and clobber the same `poll_slot` with the same `0`/`1` sentinel.
- Checked `dev_invalidate_iotlb` (`qinval.c:333`): traverses `&iommu->ats_devices` via `list_for_each_entry_safe()` without holding `pcidevs_lock` or RCU (caller `iommu_flush_iotlb` at `iommu.c:748` explicitly does not hold `pcidevs_lock`), racing with `list_add()`/`list_del()` (`LIST_POISON1`) in `enable_ats_device()`/`disable_ats_device()` (`ats.c:58,78`, called from `vtd/iommu.c:1759,1971` and `pci.c:1738`).
- Checked `device_in_domain` (`qinval.c:300-312`): reads `root_entry` and `ctxt_entry` without `iommu->lock`; pages persist for IOMMU lifetime and `context_clear_entry` zeroes both words, so concurrent context updates only risk a harmless extra flush.
- Checked `threshold` RMW (`qinval.c:184,194`): unlocked monotonic bit-fill in writable `.data.read_mostly`.
- Leads produced: `X44-0167-01`, `X44-0167-03`.

## e. Reference counts and resource pairing
- Checked `dev_invalidate_sync` (`qinval.c:232-243`): `rcu_lock_domain_by_id()` paired with `rcu_unlock_domain(d)` on non-NULL `d` and early return on `d == NULL`.
- Checked every `map_vtd_domain_page()` / `qi_map_entry()` against `unmap_vtd_domain_page()` across `queue_invalidate_context_sync` (`100/114`), `queue_invalidate_iotlb_sync` (`130/148`), `queue_invalidate_wait` (`166/179`), `qinval_device_iotlb_sync` (`265/281`), `device_in_domain` (`300,304/315,318`), and `queue_invalidate_iec_sync` (`393/406`). All paired on every exit path.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `queue_invalidate_wait` (`qinval.c:182-213`) and `dev_invalidate_sync` (`qinval.c:229-251`): `queue_invalidate_wait(sw=1)` never returns `-ETIMEDOUT` (spins forever after logging at `NOW() > timeout`), leaving `dev_invalidate_sync`'s `-ETIMEDOUT` branches (`iommu_dev_iotlb_flush_timeout()` and `pdev->broken` handling) dead code. Also, `queue_invalidate_wait(sw=0)` submits a descriptor before returning `-EOPNOTSUPP` (no caller passes `sw=0`).
- Checked `enable_qinval` (`qinval.c:495-534`): returns `-ENOENT`/`-ENOMEM` before updating `flush.*` callbacks or hardware registers.
- Checked `flush_iotlb_qi` (`qinval.c:475-487`) and `dev_invalidate_iotlb` (`qinval.c:371-378`): preserve first non-zero error in `ret`.
- Leads produced: `X44-0167-02`.

## g. Hypercall continuations, preemption, and unbounded loops
- Checked all loops in chunk:
  - `qinval_next_index` (`qinval.c:58-64`): unbounded `while` spin with `iommu->register_lock` held (`irqsave`) and no timeout; depends on hardware advancing `IQH` (which halts on `IQE`/`ITE` and is never cleared by `__do_iommu_page_fault` at `iommu.c:1084`).
  - `queue_invalidate_wait` (`qinval.c:190-202`): unbounded `while (ACCESS_ONCE(*this_poll_slot) != QINVAL_STAT_DONE)` spin with no timeout exit; if an ATS Device-TLB invalidation stalls and triggers `FSTS.ITE`, hardware suppresses the wait status write and the CPU spins indefinitely.
  - `dev_invalidate_iotlb` (`qinval.c:333`): bounded by number of ATS devices on the IOMMU.
  - `enable_qinval` / `disable_qinval` (`qinval.c:559,598`): `IOMMU_WAIT_OP` (`dmar.h:123-140`) has a 1000 ms timeout before `panic()` (boot/S3/crash only).
- Leads produced: `X44-0167-02`.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- `CONFIG_DEBUG` is off in Qubes `xen/.config:140`; `ASSERT()` (`qinval.c:74,218,228,262,433,460`) and `ASSERT_UNREACHABLE()` (`qinval.c:296`, `bug.h:146`) compile out. Verified preconditions of all six `ASSERT()` sites in callers (`register_lock` held, QI enabled before QI flush hooks run, non-NULL `pdev`).
- `WARN()` in `vtd_flush_context_noop` (`qinval.c:570`) and `vtd_flush_iotlb_noop` (`qinval.c:578`): only installed while QI is disabled on VT-d >= 6 during boot/S3/crash.
- `IOMMU_WAIT_OP` `panic()` (`dmar.h:134`) in `enable_qinval`/`disable_qinval`: boot/S3/crash only.
- `domain_crash(d)` via `iommu_dev_iotlb_flush_timeout()` (`dev_invalidate_sync:241`, `pci.c:1753`): currently unreachable due to `X44-0167-02`.
- Leads produced: `X44-0167-02`.

## i. Uninitialized data copied to a guest or hardware descriptor
- Checked all five QI descriptor writers (`queue_invalidate_context_sync:102-109`, `queue_invalidate_iotlb_sync:132-143`, `queue_invalidate_wait:168-174`, `qinval_device_iotlb_sync:267-276`, `queue_invalidate_iec_sync:395-401`) against `struct qinval_entry` bitfield widths in `iommu.h:375-454`. Every bit of all 128 bits (including all `res_*` fields) is explicitly assigned; no data is copied to guests.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH and multi-vCPU differences
- No 32-bit compat layer (`CONFIG_PV32` is off in `xen/.config:23`).
- Checked PVH/HVM/PV64-stubdom reachability: PVH/HVM driver domains (`sys-net`/`sys-usb`) reach IOTLB flushes via `p2m`/grant/physmap hypercalls with IRQs enabled, and reach `irq_set_affinity` via `EVTCHNOP_bind_vcpu` (PV/HVM) or `hvm_migrate_pirq` (HVM/PVH vCPU migration), triggering hard-IRQ IEC flushes in `do_IRQ`. Multi-vCPU/multi-CPU races checked under class `d`.
- Leads produced: `X44-0167-01`, `X44-0167-03`.

## k. XSM checks
- `CONFIG_XSM` is disabled in Qubes `xen/.config:83`, and `iommu.h`/`qinval.c` are low-level VT-d hardware routines beneath hypercall/IRQ entry points where privilege checks occur.
- Leads produced: none.

## l. Chunk XSA history (`XSA-373`, `XSA-400`)
- `XSA-373` (`cbfa62bb140c`, `7c893abc4ee7`): dynamically sized the QI ring for 2 slots per CPU and eliminated QI wait timeouts specifically because a late hardware write to the per-CPU `poll_slot` could prematurely satisfy a subsequent wait. Checking the fix site (`qinval.c:153-214,223-252,507-518`) showed two gaps:
  1. `queue_invalidate_wait()` still releases `iommu->register_lock` with `spin_unlock_irqrestore()` before polling the shared per-CPU `poll_slot`, so a hard IRQ calling `iommu_flush_iec_index()` -> `queue_invalidate_wait()` on the same CPU recreates the exact XSA-373 `poll_slot` cross-completion hazard (and violates the 2-slots-per-CPU sizing invariant).
  2. Removing `-ETIMEDOUT` from `queue_invalidate_wait()` left `dev_invalidate_sync()`'s `-ETIMEDOUT` / `iommu_dev_iotlb_flush_timeout()` path (updated later in commit `7b4b36fcba`) permanently unreachable, turning ATS Device-TLB timeouts into an indefinite CPU spin.
- `XSA-400` (`8f41e481b485` and related commits in `iommu.h`): touched `struct vtd_iommu` (`pseudo_domid_map`, per-device quarantine page tables) and context/IOTLB flush hooks; checked `iommu.h:476-513` and `flush_context_qi`/`flush_iotlb_qi` — no remaining defect in `iommu.h` or `qinval.c` for XSA-400.
- Leads produced: `X44-0167-01`, `X44-0167-02`.
