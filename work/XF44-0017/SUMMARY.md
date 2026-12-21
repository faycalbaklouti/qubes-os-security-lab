# Summary — XF44-0017 (`X44-0017`: `xen/common/domain.c:1478-2559`)

## Chunk & Verdicts
- Chunk: `X44-0017` | tree `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`) | class `G` | `xen/common/domain.c:1478-2559` (1,082 lines)
- Functions reviewed: **35** (`ledger_check.py`: `OK X44-0017 rows=35`)
  - `clean`: **18**
  - `lead`: **2** (`map_guest_area`, `common_vcpu_op`)
  - `unreachable`: **15** (dom0-only `XSM_PRIV`, `CONFIG_SHADOW_PAGING=n`, altp2m disabled, `pv_shim=false`, or boot/ACPI suspend)
  - `not-built`: **0** (all 35 functions are compiled into `r44` `xen-syms`)

## Leads by Confidence

### High confidence (`defect: high`, `trigger under Qubes defaults: high`)
1. **`X44-0017-01` | `xen/common/domain.c:1944` (and `:2346-2367`)** — Remote vCPU guest-area replacement and unlocked `force_update_vcpu_system_time(v)` race in `map_guest_area()` and `VCPUOP_register_runstate_phys_area`.
   - Status: **Known duplicate of XSA-552 / CVE-2026-142569** (already patched in `r43` / `xen-4.19.6-9` via `0513`/`0514` and upstream `stable-4.22`, missing from unreleased `r44` `qubes-vmm-xen` `main` `9b0525df4bcc`; already recorded in tracker note `work/EXP-U67-ver/tracker-notes/EXP-U67-N01-r44-xsa552.md`).
2. **`X44-0017-02` | `xen/common/domain.c:2275`** — Unbounded guest-controlled `timeout_abs_ns` in `common_vcpu_op()` (`VCPUOP_set_singleshot_timer`) passed directly to `set_timer()`, overflowing `stime2tsc()` (`scale_delta` left shift) and causing a persistent host pCPU APIC timer interrupt storm on TSC-deadline hosts (also present in `r43` and upstream `dev-qubes` `119f9b8f47`).
   - Status: **Known duplicate of `EXP-U19-02` / `XEN-KITS-stime2tsc`** (already reported to `security@xenproject.org` on 2026-12-16; proof in tracker `proofs/xenproject__xen__kits-2026-12-15/README.md`).

### Non-security / minor notes (no lead opened)
- `VCPUOP_register_runstate_memory_area` (`domain.c:2324-2342`) writes to guest VA 0 on a `NULL` handle in `r44` (fixed upstream in commit `8b0a70ddd2`, `xen/vcpu: ensure no write when runstate handler is NULL`); affects only the calling guest's own address space.
- `VCPUOP_down` (`domain.c:2191-2216`) checks `_VPF_down` across sibling vCPUs without a lock, allowing two concurrent `VCPUOP_down` calls to down all vCPUs without invoking `domain_shutdown(SHUTDOWN_poweroff)`; self-DoS of the guest only.
- `scope.tsv` reachability note accurately classifies `xen/common/domain.c` as `G`; within lines 1478-2559, 20 functions are guest/stubdom-reachable (directly or indirectly) and 15 are unreachable under Qubes defaults.

## Models Used (from session transcript)
- Source review, bug-class analysis, duplicate/variant checks, and report generation (internal lane notes only; no submitted prose or fix code written): `ai-gateway/gemini/gemini-4-neon` (100% of assistant turns; no refusal fallback triggered).
