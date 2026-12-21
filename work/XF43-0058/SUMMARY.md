# Summary: XF43-0058

Chunk: `X43-0058` | Tree: `r43` (Xen 4.19.6 + qubes-vmm-xen `release4.3` rel 9) | File: `xen/arch/x86/time.c:1452-2942` (1,491 lines).

## Function Verdict Counts

- Total functions: `51` (all `built=yes`)
- `clean`: `16`
- `lead`: `1` (`__update_vcpu_system_time`)
- `unreachable`: `34`
- `not-built`: `0`

## Leads by Confidence

### Medium defect / Low trigger under Qubes defaults
- `LEAD X43-0058-01` (`xen/arch/x86/time.c:1634`, `__update_vcpu_system_time`): checks `if ( !v->vcpu_info_area.map ) return;` without checking `v->vcpu_info_area.map == &dummy_vcpu_info`. For HVM/PVH domains with `vcpus >= 33` that leave `VCPUOP_register_vcpu_info` unregistered on vCPUs `>= 32`, `__update_vcpu_system_time()` performs unsynchronized cross-domain read/write operations on host-global `dummy_vcpu_info.native.time` and propagates `dummy_vcpu_info.native.time.version` into guest-readable secondary time areas via `update_secondary_system_time(v, &_u)`. No host memory corruption or crash occurs; Qubes OS defaults to 2 vCPUs per qube (`qubes-core-admin/qubes/vm/qubesvm.py:903`). Identical code is present in `r44` (`xen/arch/x86/time.c:1757-1786`) and newest upstream `dev-qubes` (`xen/arch/x86/time.c:1831-1860`, HEAD `119f9b8f47a2`). Previously catalogued for the global write race as `LEAD V-011-02` in `work/XV-011/VARIANTS.md`, with this review additionally documenting propagation of `dummy_vcpu_info.native.time.version` into guest secondary time areas.

## Scope Note and Patch Verification

- `scope.tsv` correctly classifies `xen/arch/x86/time.c` as class `G` (17 of 51 functions in `1452-2942` are reachable by HVM/PVH qubes, PV64 stub domains, or driver domains under Qubes defaults). Its generic G10 boilerplate mentioning console code does not apply to this chunk, and 34 of the 51 functions are boot-only (`__init`/`__initcall`), host S3/CPU hotplug, host calibration timer IPIs, host cpuidle, or dom0-only (`XSM_PRIV` / `is_hardware_domain`).
- XSA-552 (`0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch`, applied in `r43`) eliminates all remote-vCPU callers of `force_update_vcpu_system_time` / `update_secondary_system_time`; every remaining caller in `r43` enforces `v == current`.
- Qubes `release4.3` patches `304` (`time_suspend:2607`) and `305` (`collect_time_info:1593-1611`) introduced no guest-triggerable defects.

## Model Record

- Session model (from `PI_PROVIDER`/`PI_MODEL`/`PI_REASONING_LEVEL` and session transcript): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- Steps performed by `ai-gateway/gemini/gemini-4-neon` (no refusal fallbacks occurred):
  - Source reading and per-function ledger (`LEDGER.tsv`, `LEDGER.times`)
  - 12-class bug audit (`CHECKLIST.md`)
  - Lead analysis, `r44`/upstream/tracker duplicate checks, and `xenidx.py` variant analysis (`FINDINGS.md`)
  - Validation (`ledger_check.py`) and summary (`SUMMARY.md`)
