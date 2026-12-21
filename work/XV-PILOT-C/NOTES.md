# XV-PILOT-C lane notes

skills loaded: qubes-code-quality repository guide references/repos/xen.md 2026-12-20T22:54Z. The SKILL.md files of qubes-code-quality, qubes-description-quality and clear-human-communication are not needed: this lane writes no patch, commit message, submitted text, tracker note or proof README. VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv and SUMMARY.md are internal review records.

Model: anthropic/claude-opus-5-5 (PI_MODEL claude-opus-5-5, PI_PROVIDER anthropic; lane.conf `anthropic/claude-opus-5-5 max`; the writer gate found Fable unavailable at start).

Hosts:
- aws2 `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636: source reads of /srv/lanes/xenwave/trees, xenidx.py, ledger_check.py.
- aws lab host `<cloud-host>`, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88: reviewer lane dirs, /srv/qubes-lab/repos/xen (dev-qubes 119f9b8f47), tracker (read only), my lane dir.

Reviewed lanes: XF44-0096 (X44-0096, xen/common/grant_table.c:1-1407), XF44-0140 (X44-0140, xen/common/ioreq.c:1-1452), XF44-0085 (X44-0085, xen/arch/x86/pv/{callback,descriptor-tables,domain}.c; no leads).

Work log (20 Dec, UTC):
- 22:53 read the lead header lines and the code first, and only afterwards the reviewers' FINDINGS bodies, to compare citations.
- Leads: read the r44 code, then checked r43 (identical at every lead), dev-qubes 119f9b8f47, upstream staging 4d908c5ec8 and stable-4.22 59e7e39179 in XEN-WAVE-SETUP-20261219/work/xen.git, xsa-history.tsv, the tracker and earlier lane records.
- Variants: 26 xenidx runs (8 similar, 18 query; X44-0096-01, -02 and -03 share the similar run of map_grant_ref), raw output in xenidx-runs.txt.
- Sample and gate: tmp/sample_and_gate.sh on copies of the three ledgers; all gates OK.
- Scratch: tmp/devq_*.c and tmp/devq_hvm_ioreq.txt are verbatim copies of dev-qubes sources, kept only for diffs. The comment-checker hook flagged upstream comments in them; they are not my code and were left unchanged.
