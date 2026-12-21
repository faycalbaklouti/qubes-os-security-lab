# XV-001C lane notes

skills loaded: qubes-code-quality repository guide references/repos/xen.md 2026-12-21T08:18Z (this lane writes only internal review notes: no patch, commit message, submitted text, tracker note or proof README).
skills loaded: qubes-code-quality repository guide references/repos/xen.md 2026-12-21T09:48Z (again, because the provider declined three attempts of this turn and the earlier skill text was no longer in context).

Model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic; lane.conf "anthropic/claude-opus-5-5 max"; family.note: Fable unavailable at start). Every assistant-message model record in the session transcript is anthropic/claude-opus-5-5; the reviewer lanes' transcripts show only ai-gateway gemini/gemini-4-neon.

Hosts: aws2 qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636 (trees, xenidx); aws, the lab host, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 (reviewer lane records, dev-qubes clone, the wave setup's upstream clone XEN-WAVE-SETUP-20261219/work/xen.git, build objects, tracker).

Work log:
- Copied the ten reviewer lane records to scratch/lanes/ and read the 14 LEAD headers; lanes XF44-0001, XF44-0006 and XF44-0009 have none.
- Checked each lead in r44 and r43, then upstream staging, stable-4.22 and stable-4.19 in the wave setup's clone (the audited clone holds only dev-qubes and master), the Qubes XSA tracker page, the tracker and earlier lane records. Drafts from the declined attempts (scratch/v-X44-0002/0003/0004.md) were re-checked line by line before use.
- Disassembled the fixups of copy-guest.o, copy-unsafe.o (r44), usercopy.o (r43) and the r44 xen-syms for X44-0010-01 (reading compiled code, no test run).
- Variant search: tmp/xenidx_batch.py, 14 similar and 28 query runs, k=10, one index load; raw hits in xenidx-runs.tsv; hits read and greps for each pattern; six new locations in VARIANTS.md.
- Clean-row sample with shuf -n 3 --random-source=<(yes 001C) per lane, plus three more for XF44-0002 (same-second LEDGER.times batches); ledger_check.py on all ten ledgers; LEDGER.times compared with each lane's started.at and STATUS time.
- Did not open the XV-001 or XV-001B lane dirs. No tests, no test code, no submissions, no queue items.
