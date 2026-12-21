# Summary — XF44-0045 (Chunk X44-0045)

Chunk: `X44-0045` | tree `r44` | class `G` | `xen/arch/x86/hvm/svm/nestedsvm.c:1493-1600` (108 lines, 3 functions)

## Counts
- functions: 3
- clean: 2 (`svm_vmexit_do_clgi`, `svm_nested_features_on_efer_update`)
- lead: 0
- unreachable: 1 (`start_nested_svm`)
- not-built: 0

## Leads by confidence
- high: 0
- medium: 0
- low: 0

## Scope note check
- `scope.tsv` marks `xen/arch/x86/hvm/svm/nestedsvm.c` as class `G` with "nested virtualisation and vPMU are off by default".
- Within lines `1493-1600`: `svm_vmexit_do_clgi` is guest-reachable on AMD SVM via `VMEXIT_CLGI` but exits immediately with `#UD` under Qubes defaults (`nsvm_efer_svm_enabled(v)` is false because `nestedhvm_enabled(d)` and `p->extd.svm` are off); `svm_nested_features_on_efer_update` is guarded at its sole call site (`svm.c:212`) by `nestedhvm_enabled(v->domain)` and unreachable under Qubes defaults; `start_nested_svm` is `__init` boot-only (`nestedhvm.c:161`).

## Gate check
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0045 LEDGER.tsv`: `OK X44-0045 rows=3`

## Models used (from session transcript)
- Source audit, caller/input tracing, bug-class checklist, upstream/r43 comparison, and deliverables: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallback triggered).
