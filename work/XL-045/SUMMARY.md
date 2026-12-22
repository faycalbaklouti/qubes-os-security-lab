# XL-045 summary

## Outcome

- `X44-0249R-06` (`tools/xenstored/core.c:2427`): **reproduced** 3/3 independent boots on unmodified `xen44` (`r44`, Xen `4.22.0`) and 3/3 independent boots on unmodified `xen43` (`r43`, Xen `4.19.6`), driven end to end by two unprivileged XTF guests over their xenbus rings.
- Every primary run (500 nodes x 1850 B) left all 500 `<gen>//local/domain/<domA>/data/shared/...` copies permanently in `nodes` after the transaction ended and both guests were destroyed: both consecutive `xenstore-control check` runs logged 500 identical `clean_store: '<gen>' is orphaned!` lines for the same generation, `xenstore-control memreport` confirmed all 500 leaked keys (~1.00 MB in `nodes`), `xenstored` `VmRSS`/`RssAnon` stayed elevated by ~2.0-2.5 MiB, and `+tdb` tracing on Run 3 of both trees logged `tdb: delete <gen>` (the truncated generation string).
- Three variations on `r44` also reproduced identically: `XS_TRANSACTION_END "T"` returning `EAGAIN` (gen `573`), write-only permissions where refused `XS_READ` returning `EACCES` still created the transaction copies (gen `1454`), and HVM64 guests (gen `2451`), demonstrating cumulative retention across cooperating pairs (`10 -> 20 -> 30` leaked copies in one daemon lifetime).
- Normal-use checks passed on both trees: stock XTF `test-pv64-example` and `test-hvm64-example` returned `SUCCESS`, and the two-guest transaction read+rm+commit control with Guest B alive completed with `rm_ok=100, rm_eio=0, end=OK`, 0 `clean_store: ... is orphaned!` lines across two checks, and `tx_key_count = 0`.
- Cleanup: both throwaway `xenlab` VMs (`XL-045-r44` and `XL-045-r43`) were stopped and their overlays deleted (`xenlab list` verified in `logs/host/aws_and_cleanup.log`). Bare-metal `perf2bm` was queried read-only only (`logs/host/perf2bm_ref.log`). No fixes, public prose, pushes, posts, or Matrix messages were produced.

## Models used (from `/srv/lanes/XL-045/out.jsonl` and session transcript)

Every assistant step in this lane ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh`; no refusal fallback occurred):

| Step | Model |
|---|---|
| Reading verifier/finder inputs (`XV-R03/VERIFY.md`, `XV-R03/VARIANTS.md`, `XF44-0249-R/FINDINGS.md`) and `r44`/`r43` `tools/xenstored/` source (`core.c`, `core.h`, `transaction.c`, `domain.c`, `control.c`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Writing minimal XTF two-domain test (`scripts/xl045-clean-store/`) and dom0 test runner (`scripts/run_x44_0249r_06.py`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Running live `xenlab` verification on `XL-045-r44` (normal-use, 3 independent boots, 3 variations) and `XL-045-r43` (normal-use, 3 independent boots), read-only `perf2bm` version check, and VM cleanup | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Writing internal lane deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
