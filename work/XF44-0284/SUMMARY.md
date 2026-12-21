# Summary for XF44-0284 (chunk X44-0284, r44, class D0)

## Counts
- **Files reviewed:** 4 (`xen/arch/x86/lib/cpu-policy/copy-from-buffer.c`, `copy-to-buffer.c`, `cpuid.c`, `policy.c`, 832 lines)
- **Functions:** 16
- **Verdicts:**
  - `unreachable`: 15
  - `lead`: 1 (`code-note`, not security)
  - `clean`: 0
  - `not-built`: 0
- **Class changes:** 0 (all 16 functions confirmed `D0`; none is `G`-class)

## Leads
- `X44-0284-01` (`xen/arch/x86/lib/cpu-policy/cpuid.c:306`, `x86_cpu_policy_lookup_deep_deps`): `code-note` (not security) — missing upper-bound check against `FEATURESET_NR_ENTRIES * 32` (608) before `test_bit(feature, deep_features)`, causing a 4-byte out-of-bounds `.rodata` read during Xen boot whenever `setup_clear_cpu_cap()` clears `X86_SYNTH(...)` bits (`608..614`, such as `X86_FEATURE_CPUID_FAULTING` or `X86_FEATURE_TSC_RELIABLE`). Ratings: `defect: medium`, `trigger under Qubes defaults: low` (boot-only, zero attacker reachability).

## Bug-Class Review Summary (Checklist a–l)
- **a (sizes, counts, indices):** Checked all leaf/subleaf/MSR bounds in `copy-from-buffer.c`, `copy-to-buffer.c`, `cpuid.c`, and `policy.c`. Found missing upper-bound check on `feature` in `x86_cpu_policy_lookup_deep_deps()` (`LEAD X44-0284-01`). Also noted non-memory-safety `uint32_t` wraparound on `max_leaf + 1`/`max_subleaf + 1` in `x86_cpu_policy_clear_out_of_range_leaves()` and `uint32_t`-to-`uint8_t` truncation of `hv_limit`/`hv2_limit` in `x86_cpuid_copy_from_buffer()`.
- **b (nospec):** All array accesses indexed by copied leaf/subleaf values in `x86_cpuid_copy_from_buffer()` use `array_access_nospec()`; all callers are dom0-only anyway.
- **c (guest memory copy / double fetch):** `copy_from_guest_offset` and `copy_to_guest_offset` (not `__copy_*`) copy one entry at a time into/from stack locals (`data`, `val`, `ent`), with `access_ok` enforced and no double fetch.
- **d, e, f, g (locking, refcounts, error paths, continuations):** Pure leaf/policy library helpers with no locks, refcounts, or continuations; callers (`update_domain_cpu_policy`, `do_domctl`, `do_sysctl`) hold appropriate domain pause/locks and discard temporary `xmemdup` policies on error. Loops are bounded by `CPUID_MAX_SERIALISED_LEAVES` (120) and `MSR_MAX_SERIALISED_ENTRIES` (2).
- **h (ASSERT/BUG/panic):** Only compile-time `BUILD_BUG_ON` checks; no `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()` paths.
- **i (uninitialized copy-out):** `xen_cpuid_leaf_t` (6 x `uint32_t`, no padding) and `xen_msr_entry_t` (`.idx`, zeroed `.flags`, `.val`, no padding) are fully initialized; `x86_cpu_policy_to_featureset()` writes all 19 (`FEATURESET_NR_ENTRIES`) words.
- **j (32-bit compat / PV vs HVM/PVH):** `CONFIG_PV32` is disabled in Qubes `xen/.config`; `cpuid_leaf_buffer_t` / `msr_entry_buffer_t` use `XEN_GUEST_HANDLE_64`.
- **k (XSM):** Verified `xsm_domctl(XSM_PRIV)`, `xsm_sysctl(XSM_PRIV)`, and `xsm_platform_op(XSM_PRIV)` gate all runtime hypervisor entry points to `is_control_domain()` (dom0 only).
- **l (XSA history):** `xsa-history.tsv` lists no XSAs for `xen/arch/x86/lib/cpu-policy/*.c` or `xen/lib/x86/*.c`.

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0284 LEDGER.tsv` -> `OK X44-0284 rows=16` (exit 0).
- Checked `FINDINGS.md` `## LEAD` line against `wave_status.py`'s `LEAD_RE`.

## Model Record (from session transcript)
- All steps (class check, source review, duplicate check, variant check, ledger and deliverable drafting): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant turns in `PI_SESSION_FILE`, no refusal fallbacks).
