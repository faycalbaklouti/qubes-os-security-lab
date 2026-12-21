# Summary — XF44-0041 (Chunk X44-0041)

- **Chunk:** `X44-0041` (`r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue, class `G`)
- **Files audited:** `xen/arch/x86/hvm/mtrr.c:1-820` (22 functions), `xen/arch/x86/hvm/nestedhvm.c:1-187` (8 functions), `xen/arch/x86/hvm/pmtimer.c:1-390` (14 functions)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0041 LEDGER.tsv` -> `OK X44-0041 rows=44`

## Function Verdict Counts

| Category | Count |
|---|---:|
| Total functions | 44 |
| `clean` | 18 |
| `lead` | 7 (covering 6 distinct defects) |
| `unreachable` | 16 |
| `not-built` | 3 (`CONFIG_SHADOW_PAGING` unset: `page_pat_type`, `effective_mm_type`, `get_pat_flags`) |

## Leads by Confidence

### High defect confidence, high trigger under Qubes defaults
1. **LEAD X44-0041-01** (`xen/arch/x86/hvm/mtrr.c:233`, `mtrr_get_type`): When `order > 0` (2 MB / 1 GB EPT superpages, enabled by `ept=exec-sp`), `phys_mask &= mask` drops sub-superpage variable-MTRR mask bits so a single partially covering variable MTRR returns its type for the entire superpage instead of `-1` to trigger splitting. Reached by Intel driver domains (`sys-net`, `sys-usb`) and on host `mtrr_state` lookups; `p2m_mmio_direct` and `mmio_ro_ranges` return early before `mtrr_get_type()`. Present in `r43`, `r44`, and upstream `HEAD` (`119f9b8f47`).
2. **LEAD X44-0041-05** (`xen/arch/x86/hvm/pmtimer.c:315` and `pmtimer.c:154,197`, `pmtimer_change_ioport` / `handle_evt_io`): `HVM_PARAM_ACPI_IOPORTS_LOCATION` is guest-settable (`hvm.c:4147`) with no lock across `old_version` read, two unchecked `relocate_portio_handler()` calls, and `params[]` update (`hvm.c:4377`). Concurrent 2-vCPU HVM guests (`sys-net`, `sys-usb`, HVM AppVMs) can permanently split `TMR_VAL`/`PM1a_STS` across V0/V1 and trigger shift-count UB (`data >>= 8 * addr` with `addr = 0x90c0` or `0xffff6f40`) at `pmtimer.c:197` (affects only the calling guest's ACPI PM1a state on release x86_64 builds, trips UBSan). Related callee typo noted in `xen/arch/x86/hvm/intercept.c:308` (`handler->portio.size = size` assignment instead of `==`). Present in `r43`, `r44`, and upstream `HEAD` (`119f9b8f47`).

### Medium defect confidence, high/medium trigger under Qubes defaults (Spectre v1 hardening gaps)
3. **LEAD X44-0041-02** (`xen/arch/x86/hvm/mtrr.c:449` and `mtrr.c:417`, `mtrr_var_range_msr_set` / `mtrr_fix_range_msr_set`): Guest-controlled MTRR MSR indices (`index` 0..79 vs 16-qword `m->var_ranges`, and fixed-MTRR `row`) omit `array_index_nospec()`, unlike the RDMSR mirror in `hvm.c:3595,3602,3612` added by commit `f178a00c30`. Enables speculative OOB read up to 512 bytes past `m->var_ranges` paired with a branch on `var_range_base[index] == msr_content`. Reached by every HVM and PVH qube (`basic.mtrr` enabled by default). Variant noted outside chunk: `hvm.c:3596,3603` uses byte count `ARRAY_SIZE(fixed_ranges)` (`88`) instead of `NUM_FIXED_MSR` (`11`) on `uint64_t *fixed_range_base`. Present in `r43`, `r44`, and upstream `HEAD`.
4. **LEAD X44-0041-03** (`xen/arch/x86/hvm/mtrr.c:221`, `mtrr_get_type`): Guest-controlled GPA `pa` indexes `m->fixed_ranges[index*8 + seg]` after `if ( (pa < 0x100000) && m->fixed_enabled )` with no `array_index_nospec()`, allowing speculative OOB indexing up to ~1 MB past the 88-byte array inside `struct vcpu` for Intel driver domains (`sys-net`, `sys-usb`). Present in `r43`, `r44`, and upstream `HEAD`.

### High defect confidence, low trigger under Qubes defaults (functional / dom0-only bugs)
5. **LEAD X44-0041-04** (`xen/arch/x86/hvm/mtrr.c:791`, `memory_type_changed`): Regression introduced in Xen 4.22 by commit `2d779cabdd`, which replaced `(is_iommu_enabled(d) || cache_flush_permitted(d))` with `cache_flush_permitted(d)`, skipping `p2m_memory_type_changed(d)` whenever `is_iommu_enabled(d) && !cache_flush_permitted(d)` (mismatched with `p2m-ept.c:512` and `mtrr.c:630`) and leaving `iomem_deny_access()` / `ioports_deny_access()` (`iocap.h`) as dead no-ops. Not in `r43` for the `is_iommu_enabled(d)` branch (`r43` still breaks `*_deny_access`); present in `r44` and upstream `HEAD`.
6. **LEAD X44-0041-06** (`xen/arch/x86/hvm/mtrr.c:723`, `hvm_save_mtrr_msr`): Loop saves `m->var_ranges->base`/`.mask` (`var_ranges[0]`) into all 8 slots instead of `m->var_ranges[i]`. Dom0-only (`XEN_DOMCTL_gethvmcontext`), non-security, unused in Qubes. **Duplicate of** `JUDGE-QUEUE/held/XKe2e2-xen-xen-hvm-mtrr-save.md` (and `work/XK-e2e2/kits/xen-hvm-mtrr-save/`). Present in `r43`, `r44`, and upstream `HEAD`.

## `scope.tsv` Reachability Corrections
- `xen/arch/x86/hvm/pmtimer.c`: `scope.tsv` says "reached by every HVM or PVH qube". In fact `has_vpm(d)` checks `X86_EMU_PM`, which `libxl_x86.c:11-16` sets only for HVM domains (`sys-net`, `sys-usb`, HVM AppVMs) and not PVH AppVMs (`XEN_X86_EMU_LAPIC` only).
- `xen/arch/x86/hvm/nestedhvm.c`: `scope.tsv` notes nested virtualization is off by default; verified that 6 of 8 functions are unreachable under Qubes defaults (`nestedhvm_enabled(d)` off / `__initcall`), while 2 (`nestedhvm_vcpu_in_guestmode`, `nestedhvm_vcpu_destroy`) are still executed unconditionally for every HVM and PVH qube.
- `xen/arch/x86/hvm/mtrr.c`: 3 shadow functions are not built (`CONFIG_SHADOW_PAGING=n`), 2 compiled helpers (`pat_type_2_pte_flags`, `mtrr_pat_not_equal`) are unreachable for the same reason, WRMSR setters are reachable by every HVM and PVH qube, EPT MTRR lookups (`mtrr_get_type`, `hvm_get_mem_pinned_cacheattr`) are reached only by Intel domains with `is_iommu_enabled(d) || cache_flush_permitted(d)`, and `hvm_set_mem_pinned_cacheattr` is reached by HVM stub domains via `XEN_DMOP_pin_memory_cacheattr`.

## Model Record
- **Source audit, checklist, duplicate/history checks, variant checks, and internal lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of session turns, no refusal fallbacks). Defensive source analysis only; no submitted fix code or public prose was written or queued.
