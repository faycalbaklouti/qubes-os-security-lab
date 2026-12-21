# Summary - XF44-0037

Chunk: `X44-0037` | tree `r44` | class `G` | `xen/arch/x86/hvm/hvm.c:2978-4456`

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 33 |
| clean | 27 |
| lead | 5 |
| unreachable | 1 |
| not-built | 0 |

`ledger_check.py X44-0037 LEDGER.tsv`: `OK X44-0037 rows=33`.

## Leads by Confidence

### High defect / High trigger under Qubes defaults (2 new leads)
1. **`LEAD X44-0037-01`** (`xen/arch/x86/hvm/hvm.c:3595`, `hvm_msr_read_intercept`) — **new (not in tracker; unfixed in upstream 4.23-unstable and `r43`)**: `array_index_nospec` on `uint64_t *fixed_range_base` passes `ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges)` (`88` bytes) instead of `NUM_FIXED_MSR` (`11` qwords), allowing speculative reads up to 616 bytes past `fixed_ranges` inside `struct vcpu` from any default HVM/PVH qube (`CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, `basic.mtrr=1`).
2. **`LEAD X44-0037-02`** (`xen/arch/x86/hvm/hvm.c:3728`, `hvm_msr_write_intercept`) — **new (not in tracker; unfixed in upstream 4.23-unstable and `r43`)**: missing `array_index_nospec` on guest-controlled MTRR fixed- and variable-range MSR write indices passed to `mtrr_fix_range_msr_set()` and `mtrr_var_range_msr_set()`, enabling speculative OOB reads of `fixed_range_base[row]` and `var_range_base[index]` directly compared against guest `msr_content` from any default HVM/PVH qube.

### High defect / Low trigger under Qubes defaults (2 previously tracked leads, still unfixed upstream)
3. **`LEAD X44-0037-04`** (`xen/arch/x86/hvm/hvm.c:4078`, `hvm_s3_resume`) — **already tracked (`proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening/README.md`); unfixed in upstream 4.23-unstable and `r43`**: omits `domain_lock(d)` while clearing `is_s3_suspended` and calling `domain_unpause(d)`, racing with `hvm_s3_suspend()` and causing both live-vCPU device reset races (`vioapic_reset`, `hpet_reset`) and an ABBA host deadlock (`domain_lock(d)` vs `vcpu_reset()`/`vcpu_pause()`). Low trigger under Qubes defaults because stub domains default to 1 vCPU (`libxl_dm.c:2085`).
4. **`LEAD X44-0037-05`** (`xen/arch/x86/hvm/hvm.c:4311`, `hvm_set_param`) — **already noted in tracker (`verification/adversarial-review/fourth-pass/w2-1-xen-mm-gnttab-result.json:126` and `work/EXP-U19/covered-clean.md:56`); unfixed in upstream 4.23-unstable and `r43`**: stubdom-accessible `HVM_PARAM_NR_IOREQ_SERVER_PAGES`/`IOREQ_PFN`/`BUFIOREQ_PFN` unconditionally re-set `ioreq_gfn.mask`/`legacy_mask` bits on idempotent re-writes (`new_value == value`), and `HVM_PARAM_IOREQ_SERVER_PFN` allows changing `base` from 0 after allocation without `ioreq_server.lock` (leading to unchecked 32-bit OOB `set_bit` in `hvm_free_ioreq_gfn()`). Low trigger under Qubes defaults because `xg_dom_x86.c:707-710` pre-sets `IOREQ_SERVER_PFN` non-zero before stubdom startup.

### Medium defect / Low trigger under Qubes defaults (1 new lead)
5. **`LEAD X44-0037-03`** (`xen/arch/x86/hvm/hvm.c:3937`, `hvm_latch_shinfo_size`) — **new (not in tracker; unfixed in upstream 4.23-unstable and `r43`)**: allows an HVM/PVH guest to toggle `d->arch.has_32bit_shinfo` from `false` to `true` locklessly at runtime after allocating 2-level event channel ports `>= 1024`, tripping `ASSERT(port < max_ports)` in `evtchn_2l_is_pending()`/`evtchn_2l_is_masked()` on debug Xen builds and writing past `compat.evtchn_pending`/`compat.evtchn_pending_sel` within the guest's own `shared_info`/`vcpu_info` pages on release builds. Low trigger under Qubes defaults because Qubes ships `# CONFIG_DEBUG is not set`.

## `scope.tsv` Reachability Check

`scope.tsv` notes that `xen/arch/x86/hvm/hvm.c` is reached by every HVM or PVH qube (with nested virtualisation and vPMU off by default). In addition, PV64 stub domains reach `hvmop_set_param()`, `hvm_set_param()`, `hvm_allow_set_param()`, `hvm_allow_get_param()`, `hvm_s3_suspend()`, and `hvm_s3_resume()` via `HVMOP_set_param`/`HVMOP_get_param` because `xsm_hvm_param(XSM_TARGET, d, ...)` permits `current->domain->target == d` with `d != current->domain`.

## Model Record

- Source review, bug-class checklist, duplicate/variant checks, and internal audit notes (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), 100% of assistant turns in session transcript (no refusal fallbacks). No submitted patches or user-facing documentation were written.
