# Summary: X44-0167 (`xen/drivers/passthrough/vtd/iommu.h`, `xen/drivers/passthrough/vtd/qinval.c`)

## Counts

- Functions reviewed: 22
- `clean`: 13
- `lead`: 3 (`queue_invalidate_wait`, `dev_invalidate_sync`, `dev_invalidate_iotlb`)
- `unreachable`: 6 (`has_register_based_invalidation`, `iommu_flush_iec_global`, `enable_qinval`, `vtd_flush_context_noop`, `vtd_flush_iotlb_noop`, `disable_qinval`)
- `not-built`: 0
- `ledger_check.py`: `OK X44-0167 rows=22`

## Leads by confidence

### High defect, high trigger under Qubes defaults
- `X44-0167-01` (`xen/drivers/passthrough/vtd/qinval.c:157`, `queue_invalidate_wait`): Shared per-CPU `poll_slot` with binary `0`/`1` sentinel is clobbered when a hard IRQ (`do_IRQ` -> `move_native_irq`/`mask_IO_APIC_irq` -> `iommu_flush_iec_index` -> `queue_invalidate_wait`) re-enters on the same CPU while an IRQs-enabled outer flush polls. Enables premature completion of IOTLB/context/dev-IOTLB flushes (cross-IOMMU directly, or single-IOMMU via a delayed inner Wait write satisfying a subsequent flush) and premature IEC flush returns, violating the XSA-373 assumption (`7c893abc4e`). Also present in `r43`, upstream Xen `dev-qubes`, and as an identical variant in AMD IOMMU `xen/drivers/passthrough/amd/iommu_cmd.c:57-101` (`flush_command_buffer`).

### High defect, low trigger under Qubes defaults (`ats=1` required)
- `X44-0167-02` (`xen/drivers/passthrough/vtd/qinval.c:190`, `queue_invalidate_wait` / `dev_invalidate_sync`): `queue_invalidate_wait(sw=1)` spins indefinitely on timeout and never returns `-ETIMEDOUT`, rendering `dev_invalidate_sync()`'s `-ETIMEDOUT` recovery (`iommu_dev_iotlb_flush_timeout()` and `pdev->broken`, updated in `7b4b36fcba`) unreachable dead code and turning an ATS Device-TLB timeout (`FSTS.ITE`, never cleared by `__do_iommu_page_fault`) into an indefinite physical CPU/host hang. Present in `r43` and upstream Xen. Requires non-default `ats=1`.
- `X44-0167-03` (`xen/drivers/passthrough/vtd/qinval.c:333`, `dev_invalidate_iotlb`): Traverses `iommu->ats_devices` via `list_for_each_entry_safe()` without holding `pcidevs_lock` or RCU while concurrent `enable_ats_device()`/`disable_ats_device()` mutate the list via `list_add()`/`list_del()` (`LIST_POISON1`), risking a Xen page fault or UAF. Present in `r43` (`vtd/x86/ats.c:124`), upstream Xen, and analogously in AMD `amd_iommu_flush_all_iotlbs()` (`amd/iommu_cmd.c:317`). Requires non-default `ats=1`.

## Model record

- Source audit, caller tracing, bug-class pass, duplicate/variant checks, and report drafting (internal lane notes only; no submitted code or prose): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant messages in session transcript; no refusal fallbacks).
