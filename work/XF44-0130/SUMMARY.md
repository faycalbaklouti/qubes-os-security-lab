# Summary: XF44-0130 (`xen/common/compat/memory.c:1-746`, tree `r44`)

## Counts
- Total functions in chunk `X44-0130`: `2`
- `clean`: `0`
- `lead`: `2` (`get_reserved_device_memory`, `compat_memory_op`)
- `unreachable`: `0`
- `not-built`: `0`
- Total leads in `FINDINGS.md`: `8`

## `scope.tsv` Reachability Check
- Class `G` is accurate: every HVM and PVH qube or driver domain can invoke `compat_memory_op()` by issuing `vmcall` / `vmmcall` from 32-bit, 16-bit, or real mode (`hvm_hypercall()` -> `hvm_memory_op()` -> `compat_memory_op()`).
- Two inaccuracies in `scope.tsv`'s note for `xen/common/compat/memory.c`:
  1. PV64 stub domains do not reach `compat/memory.c` under Qubes defaults (`CONFIG_PV32` is off), so `XENMEM_access_op` in `compat/memory.c` is not reachable from Qubes's PV64 stub domain (and `mem_access_memop()` also requires `d->vm_event_monitor`, which is off by default).
  2. `compat/memory.c` translates `XENMEM_*` memory operations only; compat MMU hypercalls live in `xen/arch/x86/x86_64/compat/mm.c`.

## Leads by Confidence and Security Impact

### High-confidence security leads (host DoS / host info exposure)
1. **`LEAD X44-0130-01`** (`xen/common/compat/memory.c:516`) — `defect: high`, `trigger under Qubes defaults: high`: `XENMEM_increase_reservation` reads stale `COMPAT_ARG_XLAT_VIRT_BASE` slot on translated (HVM/PVH) domains and triggers host `BUG_ON` panic. **Duplicate / known upstream XSA-550 (CVE-2026-142567, `5bbc5247c3fb`), tracked in `/srv/qubes-lab/tracker` as `11327-03`, but still unpatched in both `r44` (`4.22.0-1`) and `r43` (`4.19.6-9`).**
2. **`LEAD X44-0130-02`** (`xen/common/compat/memory.c:193`) — `defect: high`, `trigger under Qubes defaults: high`: **New, unfixed upstream.** Un-ratelimited host-level `printk()` in `XENMEM_exchange` (before XSM/order checks, `XENLOG_DEFAULT = 2 < XENLOG_LOWER_THRESHOLD = 3` in release builds) lets any unprivileged HVM/PVH qube flood Xen `conring` (`xl dmesg`) and contend IRQ-disabled `console_lock` (and stall serial/VGA consoles if enabled).
3. **`LEAD X44-0130-03`** (`xen/common/compat/memory.c:36`) — `defect: high`, `trigger under Qubes defaults: medium` (AMD-Vi hosts): **New, unfixed upstream.** `get_reserved_device_memory()` omits `if ( !nr ) return 1;` (added to native `memory.c:1237` in `2209c36007`, missed in `compat/memory.c`). On AMD IOMMU hosts, `amd_iommu_get_reserved_device_memory()` probe calls write bogus `{0,0}` entries, inflate `used_entries`, leak IOMMU-covered host PCI SBDF presence even with zero IVMD/exclusion ranges, and treat `-EFAULT` as truthy across an unpreemptible loop over all `ivrs_bdf_entries`.
4. **`LEAD X44-0130-04`** (`xen/common/compat/memory.c:382`) — `defect: medium`, `trigger under Qubes defaults: high`: Tools-only `XENMEM_reserved_device_memory_map` (`__XEN_TOOLS__`) has no XSM/privilege check in `compat_memory_op()` or native `do_memory_op()`, exposing host firmware RMRR/IVRS/xHCI-DbC physical ranges to any unprivileged qube (previously noted for static RMRR info on native `memory.c` in `EXP-U19/covered-clean.md:73`) and exposing an unpreemptible AMD IOMMU loop taking global `pcidevs_lock()` over up to `ivrs_bdf_entries` BDFs.

### Functional / guest-self defects (not host-breakout security issues)
5. **`LEAD X44-0130-05`** (`xen/common/compat/memory.c:733`) — `defect: high`, `trigger under Qubes defaults: high`: **New, unfixed upstream.** Split compat `XENMEM_exchange` (>507 extents) encodes `start_extent` into `cmd` at `:733` without clearing it in `case XENMEM_exchange:`, causing batch 2 to fail unconditionally with `-EINVAL` at `xen/common/memory.c:1635`.
6. **`LEAD X44-0130-06`** (`xen/common/compat/memory.c:199`) — `defect: medium`, `trigger under Qubes defaults: high`: **New, unfixed upstream.** `end_extent += start_extent` wraps 32-bit `unsigned int` when `nr_exchanged` is near `UINT_MAX`, causing valid requests (including `nr_exchanged == in.nr_extents == UINT_MAX`) to fail with `-EINVAL` at `xen/common/memory.c:687`.
7. **`LEAD X44-0130-07`** (`xen/common/compat/memory.c:531`) — `defect: high`, `trigger under Qubes defaults: medium`: **New, unfixed upstream.** On continuation copy-out fault (`split < 0`), `:531` overwrites `rc` (returned as `regs->eax` hypercall opcode on re-execution) instead of updating the continuation's `cmd` argument (`regs->ebx` / `mcs->compat_call.args[0]`).
8. **`LEAD X44-0130-08`** (`xen/common/compat/memory.c:606`) — `defect: high`, `trigger under Qubes defaults: low`: **New, unfixed upstream.** `XENMEM_access_op` never copies `nat.mao->access` back to guest `arg` on `XENMEM_access_op_get_access` (unreachable by untrusted qubes/stubdoms/driver domains under Qubes defaults).

## Refuted Candidates Checked
- `compat_memory_op()` `:496-498` (`hypercall_xlat_continuation` -> `BUG_ON(rc != __HYPERVISOR_memory_op)` via 64-bit upper half of `regs->rcx` matching `COMPAT_ARG_XLAT_VIRT_BASE`): **refuted** after verifying that both `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4191`) and `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2516`) call `hvm_sanitize_regs_fields()` (XSA-454) on every non-64-bit exit, zeroing the upper 32 bits of `regs->rcx` before `hvm_hypercall()`.

## Model Record (from session transcript / environment)
- Session model: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`) — performed all steps of this read-only source review (metadata inspection, ordered source reading, ledger/checklist/findings/summary drafting, duplicate and variant checks); no fallback models invoked, no subagents spawned, no submitted code or public prose generated.
