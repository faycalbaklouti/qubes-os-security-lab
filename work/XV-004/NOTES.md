# XV-004 lane notes

skills loaded: qubes-code-quality repository guide `references/repos/xen.md` 2026-12-21T01:04Z. This lane writes no patch, commit message, submitted text, tracker note or proof README (VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv and SUMMARY.md are internal wave records), so the SKILL.md files of qubes-code-quality, qubes-description-quality and clear-human-communication are not needed.

Model: anthropic/claude-opus-5-5 (PI_MODEL claude-opus-5-5, PI_PROVIDER anthropic, reasoning max; lane.conf `anthropic/claude-opus-5-5 max`; family.note says Fable was unavailable at start).

Hosts:
- aws2 `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636: code reading in /srv/lanes/xenwave/trees, xenidx.py, ledger_check.py, scratch under /srv/lanes/XV-004/work/.
- aws lab host `<cloud-host>`, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88: reviewer lane dirs (read only), /srv/qubes-lab/repos/xen (dev-qubes), tracker (read only), lane dir R/XV-004/.

No test, no test code, no lab VM: this is a source review.

Work log (UTC, 2026-12-21):
- 01:01-01:04 copied the ten finder lanes' FINDINGS.md, LEDGER.tsv, LEDGER.times, SUMMARY.md, STATUS and CHECKLIST.md to aws2 scratch (read only; nothing in the finder lanes was changed).
- 01:08 extracted dev-qubes (`119f9b8f47`) copies of the chunk files and their neighbours with `git show HEAD:<path>` on the lab host, for diffs against r44.
- Lead review: vPMU (0028), ASID and VCPUOP_initialise (0030), emulate.c (0031-0033), hpet.c (0034), hvm.c (0035-0037), each against r44, r43, dev-qubes, xsa-history.tsv, the tracker and earlier lane records.
- Ledger checks: `ledger_check.py <chunk> LEDGER.tsv` on all ten (all OK), LEDGER.times spread and name check.
- Spot check: `awk '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 004)` per lane, then a re-read of each sampled function.
- Variants: `variants/run.py` (uses xenidx.py's Index and Encoder; 102 runs, 36 s on aws2 with 4 threads), then reads and caller greps of the top hits.
- Duplicate search: grep of the tracker and R/ Markdown records for the distinctive names of each lead; read EXP-U19 findings 03 and 05 and their proof folder, XV-PILOT-C, ENTRY-XEN-20261217 R1, R2 and R17, EXP-U4-03, and the LEAD lines of XF44-0020, -0027, -0041, -0046, -0055, -0059, -0060, -0064, -0066, -0071, -0072, -0073, -0087 and -0101.

Writer: every deliverable in this lane was written by Claude Opus 5.5; no Gemini or GPT text is in them.
