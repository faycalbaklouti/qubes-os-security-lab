# XV-044 lane notes

skills loaded: qubes-code-quality repository guide references/repos/xen.md 2026-12-21T07:59Z. This lane writes no patch, commit message, submitted text, tracker note or proof README (VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv and SUMMARY.md are internal review records), so the description skills are not needed.

Model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic; lane.conf "anthropic/claude-opus-5-5 max").

Hosts: aws2 qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636 (reading, xenidx); aws <cloud-host> boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 (lane dirs, upstream clone, tracker; read only except R/XV-044/).

Work (21 Dec 2026, 07:58-08:55 UTC):
- Read the 12 `## LEAD` header lines of XF44-0336, -0337, -0339, -0340, -0341 and -0343 and checked each against r44, r43, dev-qubes 119f9b8f47, staging 4d908c5ec8 and stable-4.22 59e7e39179 (`XEN-WAVE-SETUP-20261219/work/xen.git`). The finders' bodies were opened only to see which call path each lead meant.
- Earlier reports: grep of `R/XV-*/VERIFY.md`, `R/XV-*/VARIANTS.md`, `R/XF4*-*/FINDINGS.md` and the tracker (`/srv/qubes-lab/tracker`) for the functions and terms of each lead.
- Outside sources for X44-0343-03 only: linux-next `arch/x86/kernel/cpu/common.c` and commits 8974eb588283 and c9f4c45c8ec3 (read on aws), Intel's microcode `releasenote.md` (raw GitHub), and XSA-435 (xenbits).
- Variant search: 36 xenidx runs (`xenidx-runs.txt`), plus greps for each pattern.
- Spot check: `shuf -n 3 --random-source=<(yes 044)` over each lane's clean rows, then the same command over the remaining clean rows. Lanes with fewer than 6 clean rows got `unreachable` rows as substitutes, drawn with `shuf -n <6 - clean rows> --random-source=<(yes 044)` and labelled in SPOTCHECK.tsv.
- No tests, no lab runs, no test code; nothing pushed, posted, mailed or queued.
