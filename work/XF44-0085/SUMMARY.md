# Summary — XF44-0085 (Chunk X44-0085)

- **Chunk:** `X44-0085` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` `9b0525df4bcc`) | class `G` | priority `G03 PV emulation`
- **Files:**
  - `xen/arch/x86/pv/callback.c:1-489` (14 functions: 8 clean, 6 not-built)
  - `xen/arch/x86/pv/descriptor-tables.c:1-346` (9 functions: 7 clean, 2 not-built)
  - `xen/arch/x86/pv/domain.c:1-586` (19 functions: 11 clean, 7 unreachable, 1 not-built)

## Function Counts

| Metric | Count |
|---|---:|
| Functions | 42 |
| clean | 26 |
| lead | 0 |
| unreachable | 7 |
| not-built | 9 |

## Leads by Confidence

| Confidence | Count |
|---|---:|
| high | 0 |
| medium | 0 |
| low | 0 |

No leads found. See `CHECKLIST.md` for the per-class (a–l) audit and `scope.tsv` reachability verification, and `FINDINGS.md` for the summary of why no leads were raised.

## Model Record (from session transcript)

- **Session model (all steps — source review, caller tracing, bug-class audit, ledger and report writing):** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns in session transcript, no refusal fallback triggered).
