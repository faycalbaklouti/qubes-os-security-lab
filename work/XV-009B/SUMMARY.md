# XV-009B summary

All 15 leads of the ten XF44 lanes have a verdict from the code: 11 code-note and 4 duplicate. None is needs-lab, confirmed-source or refuted. Under Qubes defaults every defect stays inside the guest that triggers it, or needs a dom0 action or a non-default CPUID policy. The variant search found one new location, V-009B-01 (code-note). All 14 sampled clean rows agree with the reviewers, every ledger passes `ledger_check.py`, and no lane needs a redo.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| code-note | 11 | X44-0078-02, -03, -04, -05, -06, -07, -09, -10, -11, -12; X44-0322-01 |
| duplicate | 4 | X44-0078-01 (XSA-542; tracker 11327-06 and WORKAROUNDS 0D), X44-0078-08 (tracker advisory 37, item 0006), X44-0079-01 (X44-0078-02), X44-0270-01 (V-003-03 in XV-003) |
| needs-lab, confirmed-source, refuted | 0 | |

Variants: V-009B-01 (aaa/aas, `x86_emulate.c:1675`), code-note.

## For the orchestrator

The XSA-542 patch is in neither tree. The lab host's qubes-vmm-xen clone has no xsa542 patch file on `main` (9b0525d, 8 Dec, the r44 base) or `release4.3` (60777e8, 15 Dec, the r43 base). The tracker already says this for Qubes OS 4.3 (WORKAROUNDS 0D); the 4.4 queue lacks it too. The femms fix `867580e` is in neither tree either. In r44 that one is only guest-internal, because 4.22 has no lazy FPU switching left.

X44-0078-11 and -12 are fixed upstream (`cf90c8a48a`, `4c1aba82cf`). Both fixes are in dev-qubes, but not in r44 or r43.

My reach ratings are lower than the reviewers' in two places. The reviewer rated X44-0078-03 "trigger: high", but register-form pextr only reaches the emulator when a guest races its own code bytes, and the result lands in that guest's register. X44-0078-01 was rated "medium" and is XSA-542.

## Sample of clean rows

The sample was taken from the original ledgers on the lab host with `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 009B)`; the md5 of each ledger is below.

| Lane | Rows | Clean | Sampled | Agree | ledger_check | LEDGER.times |
|---|---:|---:|---:|---:|---|---|
| XF44-0078 | 1 | 0 | 0 | | OK | 1 line, one function |
| XF44-0079 | 3 | 0 | 0 | | OK | 3 lines over 57 s |
| XF44-0080 | 10 | 10 | 3 | 3 | OK | spread, 17-123 s apart |
| XF44-0081 | 24 | 15 | 3 | 3 | OK | spread over 19 min |
| XF44-0082 | 2 | 0 | 0 | | OK | 2 lines, 15 s apart |
| XF44-0083 | 4 | 1 | 1 | 1 | OK | 4 lines over 3 min |
| XF44-0269 | 14 | 3 | 3 | 3 | OK | spread, median 18 s apart |
| XF44-0270 | 39 | 0 | 0 | | OK | in one go: 10 distinct seconds for 39 rows, 29 of 38 gaps 2 s or less |
| XF44-0274 | 42 | 1 | 1 | 1 | OK | in one go: 34 of 41 gaps 2 s or less |
| XF44-0322 | 35 | 7 | 3 | 3 | OK | spread over 14 min, median 19 s apart |

Agreement: 14 of 14. I counted a ledger as written in one go when most of its rows are one or two seconds apart. A per-function review can't produce that, and it holds for XF44-0270 and XF44-0274 only. The six-row sample adds nothing there, because those lanes have 0 and 1 clean rows. Their other rows are `unreachable` (37 and 41), and the brief samples only clean rows, so those weren't re-checked. The small lanes (0078, 0079, 0082, 0083) naturally span less than a few minutes and have at most one clean row.

Ledger md5 (lab host originals): 0078 f694d98c, 0079 ac043ccad, 0080 deb78aef, 0081 5acff066, 0082 1bba7a6c, 0083 bd34f1ef, 0269 1e5b28c0, 0270 891f1695, 0274 f9a68387, 0322 8b7ec0ae.

## Model record

From this lane's transcript (`/srv/lanes/XV-009B/out.jsonl` on aws2): all 136 assistant messages so far came from `anthropic/claude-opus-5-5` (reasoning max). Two earlier attempts in this session ended in a provider refusal, and both re-ran on `anthropic/claude-opus-5-5`; no Gemini or GPT fallback answered. The lane's family note says Fable was unavailable at the start (08:16:43Z), so the writer is Claude Opus 5.5. That is a different family from the reviewers (Gemini 4 Neon).

| Step | Model |
|---|---|
| Lead verification (15 leads), newer-code and earlier-report checks | Claude Opus 5.5 |
| Variant search and V-009B-01 | Claude Opus 5.5 |
| Clean-row spot check, ledger and LEDGER.times checks | Claude Opus 5.5 |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md | Claude Opus 5.5 |

## Files

VERIFY.md (verdict lines first), VARIANTS.md, SPOTCHECK.tsv, REDO.tsv (header only), xenidx-runs.txt (every index run with its top hits), NOTES.md (skills and host record), STATUS.
