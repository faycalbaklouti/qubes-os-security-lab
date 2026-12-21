# Summary for XF43-0098 (Chunk X43-0098)

## Chunk Scope

- Chunk: `X43-0098` | tree `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9) | class `D0`
- Files: `xen/lib/x86/cpuid.c:1-559` (12 functions), `xen/lib/x86/msr.c:1-130` (3 functions), `xen/lib/x86/policy.c:1-54` (1 function); 743 lines, 16 functions total.
- Qubes patches touching these files: none.
- Prior XSA history (`xsa-history.tsv`): none.

## Counts

- Functions reviewed: 16 / 16
- `unreachable`: 15
- `lead`: 1 (`X43-0098-01`, marked `code-note`, not security)
- `clean`: 0
- `not-built`: 0
- Class changes: 0 (all 16 functions confirmed `D0`: dom0, toolstack, boot, or hardware only)

## Leads Summary

- `X43-0098-01` (`xen/lib/x86/cpuid.c:305`, `x86_cpu_policy_lookup_deep_deps`), `[code-note]` (boot/dom0 only, not attacker-reachable): `test_bit(feature, deep_features)` lacks an upper-bound check against `FEATURESET_NR_ENTRIES * 32` (`608` bits / `76` bytes), causing a 32-bit out-of-bounds read at `deep_features[19]` in `.rodata` when `setup_clear_cpu_cap()` clears `X86_SYNTH(...)` synthetic capabilities (`X86_FEATURE_CPUID_FAULTING` = 614, `CONSTANT_TSC` = 608, `NONSTOP_TSC` = 609, `TSC_RELIABLE` = 612). Still present in `r44` and upstream `dev-qubes` (`xen/arch/x86/lib/cpu-policy/cpuid.c:305`). Ratings: `defect: low`, `trigger under Qubes defaults: medium`.

## Non-Lead Observations (Not Reported as Leads)

- `xen/lib/x86/cpuid.c:245,262` (`x86_cpu_policy_clear_out_of_range_leaves`): if dom0 passes `p->basic.max_leaf == UINT32_MAX` or `p->feat.max_subleaf == UINT32_MAX` via `XEN_DOMCTL_set_cpu_policy`, `max_leaf + 1` / `max_subleaf + 1` wraps modulo 2^32 to `0`, causing `zero_leaves()` to clear the entire `basic.raw` or `feat.raw` array in-bounds (which then passes the subsequent `max_leaf`/`max_subleaf` compatibility check in `x86_cpu_policies_are_compatible()` instead of failing with `-EINVAL`). This is a dom0-only logic wrap with strictly in-bounds `memset`, not a memory-safety bug and not attacker-reachable, so it is not filed as a lead.
- `xen/lib/x86/cpuid.c:117-239` (`x86_cpu_policy_fill_native`): `calculate_raw_cpu_policy()` does not zero `raw_cpu_policy` before re-calling `x86_cpu_policy_fill_native()` after a dom0 `XENPF_microcode_update`, so shrunk leaves or cleared `arch_caps` would retain stale fields; not a memory-safety bug and dom0-only.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0098 LEDGER.tsv`: `OK X43-0098 rows=16` (verified both locally and on `aws`).
- `FINDINGS.md` lead header verified against `wave_status.py` `LEAD_RE`.

## Model Record (from Session Transcript)

Session file: `/root/.omo/agent/sessions/--srv-lanes-XF43-0098--/2026-12-21T07-16-38-694Z_01a29775-a2a6-7417-a756-8e73189da468.jsonl`

- All steps (input discovery, caller/XSM class verification, line-by-line review of all 16 functions, `r44`/upstream/tracker duplicate checks, `xenidx.py` variant checks, ledger generation and gate verification, and report writing): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallback occurred and no other model was used.
