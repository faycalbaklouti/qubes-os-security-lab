# Summary: XF44-0162 (Chunk X44-0162)

Chunk: `X44-0162` | tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | class: `G`
Files reviewed:
- `xen/drivers/passthrough/vtd/dmar.c:1-1263` (38 functions)
- `xen/drivers/passthrough/vtd/extern.h:1-115` (2 inline functions)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 40 |
| `clean` | 7 |
| `lead` (functions) | 1 |
| `unreachable` | 32 |
| `not-built` | 0 |
| Leads reported in `FINDINGS.md` | 2 |

`ledger_check.py X44-0162 LEDGER.tsv` result: `OK X44-0162 rows=40` (exit 0).
`LEDGER.times` records incremental per-function UTC timestamps across all 40 functions.

## Leads by Confidence

1. **`X44-0162-01`** (`xen/drivers/passthrough/vtd/dmar.c:1162`, `intel_iommu_get_reserved_device_memory` via `for_each_rmrr_device` in `dmar.h:107-111`) — **defect: high, trigger under Qubes defaults: high**
   - Unconditional 2-byte heap out-of-bounds read past `rmrr->scope.devices` (`rmrr->scope.devices[rmrr->scope.devices_cnt]`) because `for_each_rmrr_device()` evaluates `(bdf = rmrr->scope.devices[idx])` before `idx < rmrr->scope.devices_cnt` on an array allocated for exact size `devices_cnt` `u16` entries (`dmar.c:325, 1007`), plus early loop termination if `bdf == 0`.
   - Duplicate/history status: Still unfixed in `r43`, `r44`, and upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`). Previously spotted by earlier tracker work (`H2-public-fixes/kits/xen-vtd-fault-regs-rmrr`, `XK-e2e2`, `XEN-VTD-REPLY-20261214`; patch 2/2 held and never reached `xen-devel`), which classified it as "Boot/resume only". This review establishes that `dmar.c:1162` makes it directly triggerable at runtime by any unprivileged HVM, PVH, or PV64 guest via `XENMEM_reserved_device_memory_map`. On stock non-sanitized Qubes release Xen (`xmalloc_tlsf`), the OOB value is discarded without crashing or leaking heap bytes; sanitized/hardened builds crash immediately.
2. **`X44-0162-02`** (`xen/drivers/passthrough/vtd/dmar.c:1155`, `intel_iommu_get_reserved_device_memory` via `XENMEM_reserved_device_memory_map` in `xen/common/memory.c:1995` and `xen/common/compat/memory.c:382`) — **defect: medium, trigger under Qubes defaults: high**
   - `XENMEM_reserved_device_memory_map` is declared under `#if defined(__XEN__) || defined(__XEN_TOOLS__)` as a toolstack interface (`public/memory.h:580-614`, used only by `libxl`), yet lacks any XSM or privilege check, unlike `XENMEM_machine_memory_map` (`xsm_machine_memory_map(XSM_PRIV)`).
   - Any unprivileged HVM, PVH, or PV64 qube with zero PCI passthrough can retrieve all host RMRR physical frame numbers (`flags = XENMEM_RDM_ALL`) and enumerate which host PCI SBDFs have RMRR entries (`flags = 0`).
   - Duplicate/history status: Still unfixed in `r43`, `r44`, and upstream `119f9b8f47`. Previously noted in `work/EXP-U19/covered-clean.md:73` and `work/XF44-0007/CHECKLIST.md:79` without a public submission or advisory.

## `scope.tsv` Reachability Check

`scope.tsv` lists only passthrough-related reachability (`sys-net`/`sys-usb` DMA/faults, stubdom pirq/MSI binding, EOI/MSI-X, device interrupts). That note is incomplete: `intel_iommu_get_reserved_device_memory()` (`dmar.c:1155-1181`) is directly reachable by ANY unprivileged PVH, HVM (64-bit or 32-bit compat), or PV64 guest with no PCI passthrough via `XENMEM_reserved_device_memory_map`. Conversely, 24 functions in `dmar.c` are `__init` boot-only and 8 more non-`__init` functions are unreachable from guests under Qubes defaults (boot/S3/kexec/HPET-internal/opt-in `ats=1`).

## Non-Deliverable Scope Notes

- Source review only: no lab tests, no PoC/exploit code, no patches written, no judge queue items created, no proof-for-publish folders created.

## Model Record (from session transcript)

All assistant turns in `/root/.omo/agent/sessions/--srv-lanes-XF44-0162--/2026-12-21T03-10-00-015Z_01a29693-d34f-7426-a315-ac8c6dd5396a.jsonl` ran on:
- **Source audit, caller tracing, ledger authoring, bug-class checklist, duplicate/variant search, findings, and summary:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; zero refusal fallbacks occurred).
