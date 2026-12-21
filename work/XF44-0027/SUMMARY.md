# Summary for XF44-0027 (Chunk X44-0027)

Chunk: `X44-0027` (`xen/arch/x86/cpu/vpmu.c:1-872`, `xen/arch/x86/cpu/vpmu_amd.c:1-599`, tree `r44`, class `G`).

## Function Counts
- Total functions: 43
- `clean`: 22
- `lead`: 12 (producing 10 distinct leads in `FINDINGS.md`)
- `unreachable`: 7 (5 `__init` boot functions + 2 dom0/console debug keyhandler `'q'` functions)
- `not-built`: 2 (`vpmu_allocate_context`, `amd_allocate_context` under disabled `CONFIG_MEM_SHARING`)

Ledger gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-0027 LEDGER.tsv` -> `OK X44-0027 rows=43` (exit 0).

## Reachability Note Check (`scope.tsv`)
- `scope.tsv` notes vPMU is off by default: confirmed (`opt_vpmu_enabled = 0`, `vpmu_mode = XENPMU_MODE_OFF` at `vpmu.c:35-36`; Qubes `qubes-vmm-xen/xen.spec.in` does not add `vpmu=` to `GRUB_CMDLINE_XEN_DEFAULT`). Under Qubes defaults, guests hit only the early-return gates at `vpmu.c:92`, `vpmu.c:115`, and `vpmu.c:649`, and none of `vpmu_amd.c` executes.
- Omission in `scope.tsv`: `scope.tsv` mentions only HVM and PVH qubes, but **PV64 stub domains** (used for HVM qubes in Qubes OS, defaulting to `max_vcpus = 1` per `libxl_dm.c:2085`) also reach `vpmu_do_msr` and are the only unprivileged guests passing `do_xenpmu_op`'s `!has_vlapic` gate (`vpmu.c:649`) when `vpmu=` is enabled.

## Leads by Confidence (`defect` / `trigger under Qubes defaults`)

All 10 leads are unfixed in `r43`, `r44`, and newest upstream Xen (`dev-qubes`, HEAD `119f9b8f47`), with no existing entries in `/srv/qubes-lab/tracker`. Every lead requires non-default Xen `vpmu=1`, so all carry `trigger under Qubes defaults: low`.

### Defect: `high` (6 leads)
1. **`X44-0027-10`** (`xen/arch/x86/cpu/vpmu.c:624`) — `pvpmu_finish` calls `vcpu_pause(v)` without `d->hypercall_deadlock_mutex`, enabling permanent A-B/B-A ring-0 pCPU/host deadlock from two concurrent `XENPMU_finish` hypercalls (works on Intel and AMD, even after dom0 sets `vpmu_mode` to `OFF` or `ALL`; needs 2-vCPU PV64 guest).
2. **`X44-0027-01`** (`xen/arch/x86/cpu/vpmu.c:526`) — `pvpmu_finish(self)` skips pausing/saving `current` and `vpmu_arch_destroy` sends `vpmu_save_force` to stale or offline `vpmu->last_pcpu` without checking `cpu_online`, stopping another pCPU's counters, leaving current pCPU counters/LVTPC active (causing Intel HVM NULL-deref panic in `core2_vpmu_do_interrupt`), or hanging in `on_selected_cpus` if `last_pcpu` is offline (1-vCPU PV64 guest suffices).
3. **`X44-0027-02`** (`xen/arch/x86/cpu/vpmu.c:507`) — `vpmu_arch_destroy` returns early without clearing `VPMU_INITIALIZED` when `!VPMU_CONTEXT_ALLOCATED`, allowing Intel HVM/PVH guests with `pmu_version == 0` to bypass VPMU disablement, break `vpmu_count`, and retain cleared VMX MSR intercepts after dom0 switches `vpmu_mode` to `OFF` or `ALL`.
4. **`X44-0027-04`** (`xen/arch/x86/cpu/vpmu.c:389`) — `vpmu_load`/`XENPMU_flush` unmask `APIC_LVTPC` with interrupts enabled before `amd_vpmu_load` -> `context_load` finishes (and `context_load` enables `ctrls[0]` before overwriting `counters[1..num_counters-1]`), letting a PV64 guest on AMD trigger a deterministic mid-load PMU IRQ that copies unzeroed previous-domain hardware counters into `xenpmu_data` and leaves counters enabled while `VPMU_CONTEXT_LOADED` is clear (1-vCPU PV64 guest suffices).
5. **`X44-0027-07`** (`xen/arch/x86/cpu/vpmu.c:187`) — `vpmu_do_interrupt` checks only `VPMU_INITIALIZED` (not `VPMU_CONTEXT_ALLOCATED`, enabling NULL `vpmu->context` deref in `core2_vpmu_do_interrupt`), accesses `sampling->arch.vpmu` without synchronization in `XENPMU_MODE_ALL` (racing across pCPUs and with `vpmu_cleanup` UAF/unmap), and hits `ASSERT(sampling == sampled)` with PVH dom0 on idle PMIs.
6. **`X44-0027-08`** (`xen/arch/x86/cpu/vpmu_amd.c:392`) — `amd_vpmu_do_wrmsr` and `amd_vpmu_do_rdmsr` execute raw `wrmsrl`/`rdmsrl` on non-existent `MSR_AMD_FAM15H_*` (`0xc0010200..0xc001020b`) on AMD Family `0x10`/`0x12`/`0x14`/`0x16` (`num_counters == 4`), causing a single-instruction unhandled ring-0 `#GP` host panic from any HVM, PVH, or PV guest.

### Defect: `medium` (3 leads)
7. **`X44-0027-09`** (`xen/arch/x86/cpu/vpmu_amd.c:355`) — `amd_vpmu_do_wrmsr` sets `EVNTSEL` GuestOnly (bit 40) without clearing HostOnly (bit 41, unmasked in `CTRL_RSVD_MASK`), so `[41:40] == 11b` lets any AMD/Hygon HVM or PVH guest (including Zen 5) count Xen hypervisor events; AMD PV guests also have no `OS` (bit 17) / `HostOnly` (bit 41) restriction.
8. **`X44-0027-03`** (`xen/arch/x86/cpu/vpmu.c:92`) — `vpmu_lvtpc_update` omits `XENPMU_MODE_ALL` non-hwdom and `VPMU_INITIALIZED` checks, letting unprivileged HVM/PVH guests directly mask/unmask physical `APIC_LVTPC` via vLAPIC writes during dom0 `XENPMU_MODE_ALL` profiling, and `vpmu_save` skips masking `APIC_LVTPC` when `!VPMU_CONTEXT_LOADED`.
9. **`X44-0027-05`** (`xen/arch/x86/cpu/vpmu.c:600`) — `pvpmu_init` does not pause `v != current` before publishing `xenpmu_data` and running `vpmu_arch_initialise`, racing `XENPMU_flush` on non-atomic `vpmu->flags` (heap leak / `ASSERT` at `vpmu.c:411`); on `vpmu_arch_initialise` error it leaves `xenpmu_data` mapped, calls `put_vpmu(v)`, and returns `0`.

### Defect: `low` (1 lead)
10. **`X44-0027-06`** (`xen/arch/x86/cpu/vpmu.c:572`) — `pvpmu_init` and `pvpmu_finish` index `d->vcpu[params->vcpu]` without `array_index_nospec()` / `domain_vcpu()` under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`.

### Notable non-security / dom0-only bugs observed (not filed as leads)
- `amd_vpmu_dump` (`vpmu_amd.c:432-438`, dom0 `'q'` keyhandler only): dereferences `ctxt->counters`/`ctxt->ctrls` before checking `VPMU_CONTEXT_ALLOCATED` without holding `vpmu->vpmu_lock`.
- `amd_vpmu_do_wrmsr` (`vpmu_amd.c:367,372-375`): inverted `is_msr_bitmap_on(vpmu)` check makes `amd_vpmu_set_msr_bitmap` dead code, and disabling any single counter clears `VPMU_RUNNING` even while other counters remain active.
- `amd_vpmu_initialise` (`vpmu_amd.c:481`): swaps `v->vcpu_id` and `v->domain->domain_id` in the `-ENOMEM` warning `printk`.
- `cpu_callback` (`vpmu.c:793-807`, dom0 `CPU_DYING` only): calls `vpmu_save_force(vcpu)` without checking `vpmu->last_pcpu == cpu`.

## Model Record (from session transcript)
- Full source review, ledger, bug-class pass, duplicate/variant checks, and internal deliverable notes (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallbacks occurred; no public prose or submitted patches were generated.
