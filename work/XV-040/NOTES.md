# XV-040 lane notes

skills loaded: qubes-code-quality (SKILL.md and references/repos/xen.md) 2026-12-21T07:25Z
model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic), reasoning max
host: qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636
dev-qubes clone on aws: /srv/qubes-lab/repos/xen at 119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd (2026-11-22)
tracker checkout read: /srv/qubes-lab/tracker at 1a52b67c3c76 (2026-12-21 07:25Z)

All ten chunks are class D0 in chunks.tsv (dom0, toolstack or hardware only).

## Inputs

- Reviewer files copied read-only from aws R/<lane>/ to aws2 /srv/lanes/XV-040/in/<lane>/ (FINDINGS.md, LEDGER.tsv, LEDGER.times, CLASS.md, SUMMARY.md, STATUS).
- Reviewer models: each lane's aws2 out.jsonl has only ai-gateway gemini/gemini-4-neon assistant messages (95 to 155 per lane).
- dev-qubes copies of the 27 files the leads touch, taken with `git show dev-qubes:<path>` on aws; diffs in DEVQ-DIFF.txt.
- r43 against r44 per function: R43-R44-FUNCDIFF.txt (script fndiff.py on aws2, function ranges from xenwave functions/<tree>/).

## Earlier records used

- XV-036 (X44-0261-01, X44-0262-01..03, V-036-01): platform_limit and the Px statistics.
- XV-005 (X44-0039-02) and XV-015 (X44-0142-06): hvm_next_io_handler() publication race.
- XV-020 (X44-0190-02): RCU idle window, r43 checked there.
- ENTRY-XEN-20261217 FINDINGS.md:100: NR_IO_HANDLERS overflow unreachable for domUs.
- XF43-0095 (X43-0095-01, -03, -04, -05): the same cpufreq defects reported for r43, finished at 07:25Z, after XF44-0307 (07:10Z); not verified yet.
- Passing mentions: XF44-0160 FINDINGS.md:147 (reset op assumes pdev->domain), XF44-0258 FINDINGS.md:124 (lu_binary missing free), XF44-0261 FINDINGS.md non-lead note 4(b) (state_count mismatch), XF44-0190 CHECKLIST.md:30 (rangeset_purge has no lock).

## Commands

- Gate: `python3 /srv/lanes/xenwave/ledger_check.py <chunk> in/<lane>/LEDGER.tsv` (gate.sh, output in LEDGER-GATE.txt).
- Sample: `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 040) | cut -f1-3,7`; extra `unreachable` sample with the same seed (sample2.sh). Output in SAMPLE.txt.
- xenidx: xenidx-runs.sh, XENIDX_THREADS=4, -k 15, output in XENIDX-RUNS.txt.

No test or demonstration code was written or run; the review reads code only.
