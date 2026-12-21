
## Refusal-fallback mechanical pass (2026-12-21T03:25:58Z)
model: ai-gateway/gemini/gemini-4-neon (thinking xhigh; refusal fallback after 4 consecutive declines on ai-gateway-anthropic/claude-opus-5-5)
scope: mechanical-only checks (no verdicts, no lead or clean-row judgments — preserving strict second-family independence since all 10 XF44 reviewer lanes ran 100% on ai-gateway/gemini/gemini-4-neon).
completed:
- Verified all 10 reviewer lanes' SUMMARY.md models: 100% ai-gateway/gemini/gemini-4-neon (0 fallbacks).
- Verified FINDINGS.md LEAD count = 20 across the 10 lanes (XF44-0100 has 0 leads).
- Ran ledger_check.py on all 10 lanes: 10/10 PASS (rc=0, OK). Saved to tmp/mech/ledger_check.txt.
- Fetched LEDGER.times for all 10 lanes and computed raw timestamp spread metrics in tmp/mech/ledger_times_summary.tsv (note for Opus review: XF44-0102 has 41 rows across 7 unique timestamps over 7.33 min in 7 batches of 3-10; XF44-0095 has 1 row; all other 8 lanes have 1 unique timestamp per row spanning 3.02-14.78 min).
- Generated reproducible clean-row sample with `shuf -n 3 --random-source=<(yes 011)` for all 10 lanes (22 rows total: XF44-0094 has 2 clean, XF44-0095 has 0 clean, XF44-0101 has 2 clean, other 7 lanes have 3 sampled each). Saved to tmp/mech/spotcheck_sample.tsv.
- Gathered raw xsa-history.tsv, earlier-reviews.tsv, r43-vs-r44 diffs, dev-qubes (119f9b8f47) diffs, and tracker/earlier-lane grep hits for the 5 target files into tmp/mech/.
next: ending this fallback turn with a short wake monitor so refusal-fallback restores ai-gateway-anthropic/claude-opus-5-5 (max) to continue lead verification from X44-0095-01.
