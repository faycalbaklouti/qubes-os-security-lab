# Summary: XF44-0187 (`xen/arch/x86/time.c:1491-2930`, tree `r44`)

## Function Ledger Counts
- Total functions reviewed: 49 (all `built=yes` in `chunks/X44-0187.tsv`)
- `clean`: 22
- `lead`: 2 (`update_secondary_system_time` lines 1803-1838, `force_update_vcpu_system_time` lines 1845-1848 — both corresponding to the single defect `X44-0187-01`)
- `unreachable`: 25
- `not-built`: 0
- `ledger_check.py`: `OK X44-0187 rows=49`

## Leads by Confidence
- **High defect / High trigger under Qubes defaults (1 lead, duplicate of upstream XSA-552, still unpatched in `r44`):**
  - `X44-0187-01` (`xen/arch/x86/time.c:1807`, `update_secondary_system_time` / `force_update_vcpu_system_time`): Unsynchronized load and dereference of `v->arch.time_guest_area.map` when `force_update_vcpu_system_time(v)` is invoked with `v != current` (via `VCPUOP_register_vcpu_time_memory_area` in `do_vcpu_op`/`compat_vcpu_op` or `VCPUOP_register_vcpu_info` in `map_guest_area` after dropping `domain_lock(d)`), racing with `VCPUOP_register_vcpu_time_phys_area` -> `map_guest_area()` calling `unmap_domain_page_global()` and `put_page_and_type(pg)`. Fixed in `r43` (`4.19.6-9`) by `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch`, and already tracked in `/srv/qubes-lab/tracker` (`work/EXP-U67/covered-clean.md`, `work/EXP-U67-ver/logs/xsa552/xsa552-4.22-2.patch`, `work/XK-e2e2/kits/02-vcpu-time-remote-update/`), but **missing from `r44`** (`qubes-vmm-xen` `main` `9b0525df4bcc`, 4.22.0-1) and from `/srv/qubes-lab/repos/xen` `dev-qubes` HEAD (`119f9b8f47a2`).
- **Medium confidence:** 0
- **Low confidence:** 0

## `scope.tsv` Reachability Check
- `scope.tsv` marks `xen/arch/x86/time.c` as class `G` with a generic G10 note ("core services every hypercall and exit path uses...; guest debug output reaches the console code").
- Class `G` is accurate, but the note omits the direct guest hypercall, trap, MSR, and CPUID surfaces in lines 1491-2930 (`__HYPERVISOR_vcpu_op` time/vcpu_info/timer ops, PV port `0x70-0x71` writes into `rtc_guest_write`, HVM `MSR_IA32_TSC`/`MSR_IA32_TSC_ADJUST`/`MSR_IA32_TSC_DEADLINE`, PV `RDTSC` emulation, and `CPUID` leaf `0x40000003`), while 25 of the 49 functions are strictly boot-only, dom0-only (`XSM_PRIV` / `is_hardware_domain`), or host S3 suspend/resume and AP hotplug code.

## Model Record (from session transcript)
- All steps in this lane (source review of all 49 functions, caller and input tracing, `LEDGER.tsv`/`LEDGER.times` recording, bug-class pass in `CHECKLIST.md`, lead analysis, `r43`/upstream/tracker duplicate checks, `xenidx.py` variant checks, `FINDINGS.md`, `SUMMARY.md`, and verification) were performed by **`ai-gateway/gemini/gemini-4-neon`** (`PI_REASONING_LEVEL=xhigh`). No refusal fallback occurred.
- No patches, upstream submissions, or lab tests were created in this source-review-only lane.
