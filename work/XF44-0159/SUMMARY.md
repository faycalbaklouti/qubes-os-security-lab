# Summary for Chunk X44-0159 (Lane XF44-0159)

- **Chunk:** `X44-0159` | tree `r44` | class `G` | 1001 lines | 36 functions
- **Files:** `xen/drivers/passthrough/ats.c:1-82`, `xen/drivers/passthrough/ats.h:1-52`, `xen/drivers/passthrough/iommu.c:1-766`, `xen/drivers/passthrough/msi.c:1-101`
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; verified from session transcript — 100% of assistant turns, no refusal fallbacks)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0159 LEDGER.tsv` -> `OK X44-0159 rows=36`

## Function Verdict Counts

| Category | Count |
|---|---:|
| Total functions | 36 |
| `clean` | 11 |
| `lead` | 7 |
| `unreachable` | 18 |
| `not-built` | 0 |

## Leads by Confidence and Triggerability under Qubes Defaults

### High triggerability under Qubes OS defaults (unprivileged PVH/HVM qube)
1. **X44-0159-01** (`xen/drivers/passthrough/iommu.c:634`, `iommu_do_domctl`): `defect: high`, `trigger under Qubes defaults: high`. Pre-XSM `is_iommu_enabled(d)` check returns `-EOPNOTSUPP` before `xsm_get_device_group()` returns `-EPERM`, leaking live non-IOMMU domids and per-domain IOMMU status to any unprivileged qube. Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. **Tracker duplicate:** already recorded in `work/XF44-0018/FINDINGS.md`, `work/XF44-0005/FINDINGS.md`, and `work/XV-001B/VARIANTS.md` (`V-001B-01`).
2. **X44-0159-02** (`xen/drivers/passthrough/iommu.c:678`, `iommu_get_reserved_device_memory`): `defect: medium`, `trigger under Qubes defaults: high`. Toolstack-only `XENMEM_reserved_device_memory_map` lacks any XSM/privilege check, allowing any unprivileged qube to enumerate host RMRR/IVRS physical memory ranges and PCI SBDFs, and on AMD hosts to trigger an unpreempted 65,536-BDF loop taking `pcidevs_lock()` per unmapped BDF (`amd/iommu_map.c:702-723`). Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. **Partial tracker duplicate:** RMRR info disclosure noted in `work/EXP-U19/covered-clean.md:73` and `work/XF44-0007/CHECKLIST.md:79`; AMD non-preemptible `pcidevs_lock()` loop not previously noted.

### High/medium code defects with low triggerability under Qubes defaults
3. **X44-0159-03** (`xen/drivers/passthrough/ats.c:78`, `disable_ats_device`): `defect: high`, `trigger under Qubes defaults: low` (requires non-default Xen cmdline `ats=1`). Unconditional `list_del(&pdev->ats.list)` without clearing `ats.cap_pos` or checking list membership causes guaranteed `LIST_POISON` dereference (host crash) on VT-d teardown (`domain_context_unmap()`) after `iommu_dev_iotlb_flush_timeout()`, on concurrent timeout races, and races with unlocked `dev_invalidate_iotlb()` traversal; also `BUG_ON(!pdev->ats.cap_pos)`. Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. No tracker duplicate.
4. **X44-0159-04** (`xen/drivers/passthrough/ats.h:36`, `pci_ats_enabled`): `defect: high`, `trigger under Qubes defaults: low` (requires non-default `ats=1` on AMD). `BUG_ON(!pos)` panics the host on AMD IOMMU flushes (`amd_iommu_flush_iotlb()` calls `pci_ats_enabled()` for every `pdev` in `d` without checking `pci_ats_device()`) for any non-ATS device or D3cold/unresponsive device; also misreads `0xffff` as ATS enabled. Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. No tracker duplicate.
5. **X44-0159-05** (`xen/drivers/passthrough/ats.c:35`, `enable_ats_device`): `defect: high`, `trigger under Qubes defaults: low` (requires non-default `ats=1`). Duplicate `ats_list` check runs only when hardware `ATS_ENABLE` is set, so device FLR/reset or guest clearing `ATS_ENABLE` causes duplicate `list_add(&pdev->ats.list, ats_list)` corrupting `ats_list` into a cycle (host hang); also `BUG_ON(!pos)` panics on config-read TOCTOU. Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. No tracker duplicate.
6. **X44-0159-06** (`xen/drivers/passthrough/iommu.c:425`, `iommu_unmap`): `defect: high`, `trigger under Qubes defaults: low` (latent API bug; all 3 current callers pass `flags = 0`). Passes `flags | IOMMUF_order(order)` into `platform_ops->unmap_page`, whose third parameter is `unsigned int order`, yielding `order >= 256` (shift UB and page-table level 29) if `IOMMUF_preempt` is passed. Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. No tracker duplicate.
7. **X44-0159-07** (`xen/drivers/passthrough/msi.c:33`, `pdev_msi_init`): `defect: medium`, `trigger under Qubes defaults: low` (dom0/boot `alloc_pdev` only; requires non-compliant/malicious hot-plugged PCIe device, `0xffff` config read, or reflashed device re-added by dom0). Stores `multi_msi_capable(ctrl)` without bounding `<= 32`, allowing reserved PCI `QMASK` 6/7 (`64`/`128`), violating `vpci/msi.c:287` `ASSERT(pdev->msi_maxvec <= 32)` and causing shift UB `~(uint32_t)0 >> (32 - msi_maxvec)` in `arch/x86/msi.c:643,1310`. Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. Related downstream note in calibration chunk `XFC-0001/FINDINGS.md:49`; no tracker entry for `pdev_msi_init`.

## `scope.tsv` Reachability Check

`scope.tsv` classifies all four files as class `G` with the same reachability note: *"PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"*. Against the `r44` code:
- **`xen/drivers/passthrough/iommu.c` (class `G`, note too narrow):** Reachable not only by `sys-net`/`sys-usb` via IOMMU mappings/flushes, but also directly by **any unprivileged PVH or HVM AppVM with no PCI passthrough** via `XEN_DOMCTL_get_device_group` -> `iommu_do_domctl()` and `XENMEM_reserved_device_memory_map` -> `iommu_get_reserved_device_memory()`. The remaining 14 boot/dom0/keyhandler/unused functions in `iommu.c` are unreachable by guests.
- **`xen/drivers/passthrough/ats.c` and `ats.h` (class `G`, note inaccurate under defaults):** Entirely gated off under Qubes OS defaults because `ats_enabled` defaults to `false` (`ats.c:21`) and Qubes does not pass `ats=1`. Reachable by driver domains only when `ats=1` is manually added to Xen's boot command line.
- **`xen/drivers/passthrough/msi.c` (class `G`, note inaccurate):** None of its 4 functions is directly callable by a stub domain or qube (`pdev_msix_assign` is dom0 `assign_device`, `pdev_msi_init`/`pdev_msi_deinit` are boot/dom0 `alloc_pdev`/`free_pdev`, `pdev_dump_msi` is debug keyhandler `'Q'`). Only `pdev_msix_assign()` and `pdev_msi_init()` read PCI config registers of hardware devices that may previously have been driven by a driver domain or hot-plugged.

## Model Disclosure
- Source review, ledger construction, bug-class checklist, duplicate checks, variant analysis, and report authoring: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
