# XEN-COVERAGE-REV-20261221 Summary

Reviewed `/srv/lanes/xenwave/orchestrator/coverage-review/xenwave_coverage.py` (written by Claude Opus 5.5) against the sandbox inputs, live lane files in `/srv/qubes-lab/runs/completion-20261212` on `aws`, verifier transcripts under `/srv/lanes/` on `aws2`, and synthetic edge-case tests in `/tmp`. No files in the sandbox or elsewhere outside `R/XEN-COVERAGE-REV-20261221/` were modified.

Verdict: `VERDICT: changes` (9 blocking points, 6 non-blocking points; full details, line numbers, failing cases, and proposed fixes are in `REVIEW.md`).

## Environment

- Review host (`aws2`): boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`
- Lab host (`aws`, read-only except record folder): boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`
- Collector run command: `python3 -B /srv/lanes/xenwave/orchestrator/coverage-review/xenwave_coverage.py /tmp/xen-cov-rev-out` (sandbox verified clean before and after)

## Key findings at a glance

- Blocking: `XV-001B` (19 verdicts, 4 `confirmed-source`, 8 `needs-lab`) and `XV-PILOT-C` (10 verdicts) are silently dropped because they are absent from `xenwave.queue`; finished second passes leave superseded first-pass `V-*` variants in `leads`/`findings` and double-count `SPOTCHECK.tsv`; `cross_family` defaults to `True` for any verifier missing from `xenwave-secondpass.json['models']` (currently `XV-042`, `XV-043`, and all second passes); `SPOTCHECK.tsv` counts 9 blocked `XV-PILOT-G` `not-reviewed` rows, 1 `XV-004` header row after `#` comments, 1 `XV-028` qualified `clean` row as false disagreements (reporting 18 instead of 7) plus 2 `XV-017` `none` placeholders; missing/unmounted `R` or remote `OSError` silently overwrites outputs with zeros; unmatched verdicts are silently dropped and conflicting duplicate verdicts in one file silently overwrite; `VARIANTS.md` `## LEAD` headers are ignored so 98/123 variants (including `V-003-01` in Findings) have blank `where`; lab lookup ignores lab `STATUS` and hardcodes 3-digit `XL-NNN` names; finished redo ledgers do not update `functions` and running finders' partial leads leak into `leads`.
- Non-blocking: stale `xenwave-onego.tsv` misses 19 one-go finders from `XV-042`/`XV-043`; 9 calibration leads permanently inflate `no verdict yet`; nondeterministic `glob` order; `coverage.md` omits `second_passes_pending` and does not escape Markdown pipes/newlines; minor `COLLECT` hygiene; variant `tree`/`class` hardcoded to `'?'`.
- State on `aws` at review time: 492/497 non-data-only finders done (5 `r43 BOOT` finders running), 0/5 redo finders done, 0/10 second passes done, 0/41 lab lanes done (`XL-001` and `XL-003` running without `LAB.md` or `STATUS`).

## Models used per step

- Code reading and analysis: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Live collector run, `aws` spot-checks, `aws2` transcript model audit, and synthetic edge-case tests: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Review write-up (`REVIEW.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Session transcript assistant turns recorded before final turn: `{('ai-gateway', 'gemini/gemini-4-neon'): 20}` (no refusal fallback occurred; cross-family review of Claude Opus 5.5 code).
