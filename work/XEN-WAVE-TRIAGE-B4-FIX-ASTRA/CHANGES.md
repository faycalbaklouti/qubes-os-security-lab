# B4 review responses, 22 December 2026

All four requested corrections are in the records. The review did not change any priority, route or evidence requirement. These are internal notes, not texts for submission.

The original records came from `XEN-WAVE-TRIAGE-B4-20261221`. The review and its summary came from `XEN-WAVE-TRIAGE-B4-REV-20261221`. The upstream columns use the review's pinned snapshots, not a new upstream search.

## 1. V-016-02: MSI-X

`FACTS-V-016-02.md` addresses all five points.

1. Removed the alternative that moved the IRQ descriptor lock earlier. Each vector has its own descriptor. The flag and control register belong to the device, so the fix must cover all vectors and keep temporary state private.
2. Corrected the unmap locks to `pcidevs_lock()` and the write lock on `d->event_lock`. See `xen/arch/x86/physdev.c:159-163` on r44 and `155-159` on r43. The disable still precedes the descriptor lock in `irq.c` on both trees.
3. Corrected the direction of the write. XL-016's diagnostic line names `__pci_disable_msix()` as the final writer. The sequence consistent with that result is a save of the mask path's temporary 1 and a write back after the mask path restored 0. The log identifies the writer, not every intermediate operation.
4. Corrected the history. `79a7206451` deleted 11 lines in the initialization and enable helpers. The 35 lines at r44 and stable-4.22 `msi.c:1120-1154` match staging `1109-1143` exactly.
5. Named the two XL-016 retry models, Gemini 4 Carbon and Claude Opus 5.5, alongside Gemini 4 Neon. Separate rows credit the original finding in XF44-0147 and the variant search in XV-016.

The original `TRIAGE.md` already identified the final writer and said the function body was unchanged.

## 2. X44-0343-01: memory versus register evidence

`FACTS-X44-0343-01.md` and both triage tables now distinguish the two parts of XL-042.

| Record | Xen builds | What XL-042 measured |
|---|---|---|
| Part 1 | Unmodified 4.22.0 (three release boots and one debug boot) and 4.19.6 (one release boot) | QMP read `cpu_info->xen_spec_ctrl` from memory. |
| Part 2 | Instrumented 4.22.0 release only (three boots) | A read-only probe in `xen/common/kernel.c` read `MSR_SPEC_CTRL` after HVM, PVH and PV entries. |

The sheet's security grounds, evidence table and claim limits now agree. No direct register measurement ran on stock builds or on 4.19.6. The evidence section explains that the `KVM_SET_CPUID2` preload shim preserved a real host KVM feature that QEMU 8.2.2 stripped. It did not emulate `BHI_CTRL`.

## 3. V-016-01: hardware limits and duplicates

Both tables retain the hold. XL-016 measured re-entry, not premature return.

1. Checked each host independently. Xen exposes the DMAR table to dom0 as `RMAD` in both trees (`drivers/passthrough/vtd/dmar.c`). On each host the table had a valid checksum, 80 bytes and one 32-byte hardware-unit record. The record type is 0 in `xen/include/acpi/actbl2.h:344`.
2. Both tables distinguish the single-queue FIFO case from cross-unit retirement. The relevant comparison is with the exiting wait's own descriptor, not always the outer one. On perf3bm and perf2bm the possible early return concerns the inner IEC wait or a later wait. The cross-unit outer IOTLB case requires at least two DRHD units. Neither case was demonstrated.
3. `XV-018/VERIFY.md` marks X44-0167-01 as a duplicate of V-016-01. X44-0153-01 is the AMD counterpart, not another Intel result. Both tables record the distinction. The held item has no fact sheet.

## 4. X44-0155-01: AMD source and model references

`FACTS-X44-0155-01.md` names Gemini 4 Neon and both XL-016 retry models, Gemini 4 Carbon and Claude Opus 5.5. The XL-016 summary and its completed transcript agree.

| `amd/iommu_init.c` snapshot | `amd_iommu_suspend()` including closing brace | Translation write |
|---|---|---:|
| r44 | 1580-1585 | 941 |
| r43 | 1602-1607 | 958 |
| staging `28bd01fa26`, stable-4.22 `59e7e39179` | 1603-1608 | 942 |
| stable-4.19 `f671f965a5` | 1602-1607 | 958 |

Only the upstream columns needed correction. The emulated control-register observation is still distinct from an unobserved DMA write.

## Other sheets

- `FACTS-X44-0134-01.md`: both `meta/*/patches.tsv` manifests include XSA-515 and XSA-523 at 0500-0502. The r44 grant-table patch subjects match `f463f6d13f` and `d7ddb10382`, which identify XSA-523. The r43 list also includes XSA-535, -537, -538, -543 and -552. Neither queue includes XSA-511. Only XF44-0134 attempt 1 recorded Claude Opus 5.5 retries. XF44-0137 used Gemini 4 Neon and Gemini 4 Carbon.
- `FACTS-X44-0343-02.md`: corrected the r43 idle block to `2446-2449`. The TAA check starts at `2413` on staging and stable-4.22 and `2511` on stable-4.19. The RTM and RTM_ALWAYS_ABORT block spans `579-583` on r44 and `580-584` on r43. Both tables use the corrected local references.
- `FACTS-X44-0122-04.md`: copied byte for byte as requested. The review's optional note about a mechanical debug-macro change does not change the result.
