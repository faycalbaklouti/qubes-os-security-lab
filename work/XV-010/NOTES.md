# XV-010 lane notes

skills loaded: qubes-code-quality repository guide references/repos/xen.md 2026-12-21T02:48:49Z. This lane writes internal review notes only (no patch, commit message, submitted text, tracker note or proof README), so the SKILL.md files of qubes-code-quality, qubes-description-quality and clear-human-communication are not needed.

Model: anthropic/claude-opus-5-5 (PI_MODEL claude-opus-5-5, PI_PROVIDER anthropic). Attempt 1 (02:03-02:36Z) ran on claude-opus-5-5 only (480 assistant messages, all claude-opus-5-5) and ended after 20 turns in a row ended in an error, before it wrote anything to the lab host. This run (from 02:42Z) starts the deliverables again and reuses only attempt 1's saved index query outputs (tmp/idx/) after checking them.

Hosts:
- aws2 qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636: code reading in /srv/lanes/xenwave/trees, index queries, ledger_check.py runs.
- aws lab host, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88: reviewer lane dirs (read only), /srv/qubes-lab/repos/xen (dev-qubes), tracker (read only), this lane dir.

Reviewer lane inputs: copied with one tar stream at 2026-12-21T02:48:49Z; identical to attempt 1's copies of 02:05Z (diff -rq empty), lane dirs last changed 01:34-01:58Z.

## Progress recovered after a context loss (03:05Z)

The turn at about 02:59Z was declined by the provider and its context was lost; this section restates what the transcript shows was already checked.

Leads (11): X44-0087-01..04, X44-0088-01, X44-0089-01, X44-0090-01, X44-0091-01, X44-0091-02, X44-0092-01, X44-0092-02. Lanes XF44-0323, XF44-0084, XF44-0086 and XF44-0093 have no leads.

X44-0087-01 facts already read: r44 pv_emulate_sw_interrupt() calls the decoder without setting ctxt.cpu_policy or ctxt.addr_size; this is XSA-551 ("x86/pv: NULL cpu_policy pointer dereference during emulation"); its fix commit is not in RELEASE-4.22.0, not in the r44 queue (qubes-vmm-xen main 9b0525d) and not in release4.3; QubesOS/xen dev-qubes 119f9b8f47 (22 Nov) predates the fix. Earlier records: H3-xen-boundary/publish/11327-05-pv-sw-interrupt.md, N1-xen-fresh/qubes-packaging-status.md, EXP-U16/evidence/qubes-xsa-tracker-verdicts.txt.
X44-0092-02: matches XSA-543 (fix not in r44); still to be checked against the tracker proof.
X44-0091-01 may repeat EXP-U71 finding-01 and X44-0014-01; X44-0091-02 may repeat EXP-U56-F01; both still to be checked.

## Progress 03:18Z

All 11 leads have draft verdicts in draft/verify.d/ (4 duplicate, 6 code-note, 1 refuted). Index runs for the 10 kept leads: tmp/idx2/ on aws2 (query texts in queries.tsv), run 03:15-03:17Z. Spot-check sample (shuf -n 3 --random-source=<(yes 010) over the clean rows): 26 functions, XF44-0092 has no clean rows and XF44-0086 has 2. ledger_check.py: OK for all 10 lanes. LEDGER.times: present for all 10, one line per ledger row, distinct times spread over each session (largest batch 10 of 27 rows in XF44-0091); no lane written in one go.

## Progress 03:31Z

VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv and SUMMARY.md written; draft/ removed from the lab host; STATUS written last.
