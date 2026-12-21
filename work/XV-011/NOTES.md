# XV-011 lane notes

skills loaded: qubes-code-quality (SKILL.md), xenwave README 2026-12-21T02:11:06Z
model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, lane.conf "anthropic/claude-opus-5-5 max")
host: aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636

## Run 2 (resumed 2026-12-21T02:47:14Z)
skills loaded: qubes-code-quality (SKILL.md, references/repos/xen.md), xenwave README 2026-12-21T02:47:14Z
model: anthropic/claude-opus-5-5 (lane.conf "anthropic/claude-opus-5-5 max"; writer gate: Fable unavailable at start)
host: aws2 qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host <cloud-host> boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88
attempt 1 ended after 20 provider errors in a row, before any verdict was written; this run starts the verification again.

## Run 3 (resumed 2026-12-21T02:57:26Z, long-lived session)
skills loaded: qubes-code-quality (SKILL.md, references/repos/xen.md), xenwave README 2026-12-21T02:57:26Z
model: session started on anthropic/claude-opus-5-5, moved by the retry engine to ai-gateway-anthropic/claude-opus-5-5 (same model, other route); one turn declined and rerun on ai-gateway-anthropic/claude-opus-5-5. PI_MODEL=claude-opus-5-5
state found: no verdict files on aws; local scratch has copies of the ten reviewer lanes (tmp/lanes/), so this run starts the verification from the reviewer files.

skills loaded: qubes-code-quality (SKILL.md, references/repos/xen.md), xenwave README 2026-12-21T03:00:29Z (reloaded after the declined turn; this turn runs on ai-gateway-anthropic/claude-opus-5-5)

skills loaded: qubes-code-quality (SKILL.md, references/repos/xen.md), xenwave README 2026-12-21T03:09:03Z (reloaded after a second declined turn; this turn runs on ai-gateway-anthropic/claude-opus-5-5)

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

## Final deliverable sync (2026-12-21T04:11:28Z)
model: ai-gateway/gemini/gemini-4-carbon (availability fallback during refusal-fallback episode; X44-0094-01..03 verified earlier by ai-gateway-anthropic/claude-opus-5-5)
deliverables synced to R/XV-011/: VERIFY.md (20 leads), VARIANTS.md (3 variants, 55 xenidx runs in variants/xenidx-runs.txt), SPOTCHECK.tsv (25/25 clean agreement), REDO.tsv (0 redos), SUMMARY.md, followed by STATUS last.
