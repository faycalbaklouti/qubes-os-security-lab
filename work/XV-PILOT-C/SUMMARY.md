# XV-PILOT-C summary

I gave every lead from XF44-0096 and XF44-0140 a verdict from the code: 2 code-notes and 7 duplicates of earlier records. None needs a lab run. XF44-0085 raised no leads. The 9 sampled clean rows all hold up, all three ledgers pass the gate again, and no lane needs a redo. Details with file:line are in VERIFY.md and VARIANTS.md.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| refuted | 0 | |
| code-note | 2 | X44-0096-01, X44-0096-02 |
| needs-lab | 0 | |
| confirmed-source | 0 | |
| duplicate | 7 | X44-0096-03 (XSA-517), X44-0096-04 (tracker 11327-09 and the -EPERM kit), X44-0140-01 (EXP-U19-ver-01), X44-0140-02 (qubes-issues#11325), X44-0140-03 (upstream fefe9682f9, tracker 11327-07), X44-0140-04 (upstream 383aa8f617), X44-0140-05 (tracker UARCH-01) |

| Lane | Leads | Result |
|---|---:|---|
| XF44-0096 | 4 | 2 code-note, 2 duplicate |
| XF44-0140 | 5 | 5 duplicate |
| XF44-0085 | 0 | no leads to verify |

The variant search found one new location, V-PILOT-01 (`hvmemul_acquire_page()` in `xen/arch/x86/hvm/emulate.c`). It duplicates a note in the held -EPERM kit, and VARIANTS.md adds the path a guest takes to reach it.

## Sample and gate

| Lane | Clean rows | Sampled (`shuf -n 3 --random-source=<(yes PILOT)`) | Agree | Gate |
|---|---:|---|---:|---|
| XF44-0096 | 26 | grant_write_unlock, _get_maptrack_handle, grant_write_lock | 3/3 | OK X44-0096 rows=37 |
| XF44-0140 | 27 | ioreq_server_create, ioreq_server_add_vcpu, ioreq_server_dm_op | 3/3 | OK X44-0140 rows=42 |
| XF44-0085 | 26 | pv_destroy_ldt, pv_make_cr4, do_nmi_op | 3/3 | OK X44-0085 rows=42 |

Overall agreement is 9 of 9. REDO.tsv has only its header. The ledgers I checked had these sha256 sums: XF44-0096 `4cb6eb6dfd2c24aefa3d10e2ba9323f1e27ecd4e1e646ac9709bf7bcb2373e38`, XF44-0140 `29f0a352e2582458c6aada73c63b91de9b9a4a2418923550f4942b2a0007e1bc`, XF44-0085 `7db12d2bf751189207e1d65610f2602c3956057fd8fb0bc46ce4e3decbbdbb2e`.

## Where this review differs from the reviewers, and what is new

- X44-0140-02: the reviewer treats the rollback race as new. I count it as a duplicate of qubes-issues#11325, because it comes from the same missing `s->enabled` check in `ioreq_server_get_info()` and the fix prepared for #11325 closes it. The NULL dereference it causes, which survives upstream `fefe9682f9`, is not in the #11325 records. It belongs in that item, not in a new report.
- X44-0140-01: I agree it duplicates EXP-U19-ver-01. From the code there are two more effects of the same root cause for that item's owner: a NULL write in `hvm_add_ioreq_gfn()` when a server that was enabled first is later disabled or destroyed, and a NULL `s->ioreq.va` when a vCPU with a pending request resumes.
- X44-0096-01: I agree the stale v2 header pointer is real and still in upstream `staging` after XSA-517 and XSA-540. It is v2 only (Qubes patch 1015) and stays inside the granting domain, so it is a code-note.
- X44-0096-04: the reviewer cites advisory 31 Bug 9. The closer earlier records are `work/H3-xen-boundary/publish/11327-09-gnttab-eperm.md` and the kit `work/XK-e2e2/kits/03-gnttab-eperm` (debug builds only).
- Packaging gaps I noticed but didn't act on: r43 and r44 lack upstream `fefe9682f9` (stable-4.22 `00e7dfe520`), with which a device model can no longer crash Xen through a server enabled without pages. They also lack `383aa8f617`. The orchestrator may want a tracker note for the Qubes patch queues.

## Model record

| Step | Model (from this lane's transcript) |
|---|---|
| Lead verification: source reading, reach, upstream and tracker checks | anthropic/claude-opus-5-5 |
| Variant search: hit review (the index itself ran Qwen3-Embedding-0.6B) | anthropic/claude-opus-5-5 |
| Clean-row spot-check | anthropic/claude-opus-5-5 |
| Ledger gate rerun | ledger_check.py, no model |
| VERIFY, VARIANTS, SPOTCHECK, REDO, SUMMARY, notes | anthropic/claude-opus-5-5 |

All 54 assistant messages in this lane's transcript are anthropic claude-opus-5-5, with no refusal fallback. The reviewed lanes' transcripts are all ai-gateway gemini/gemini-4-neon: 29 messages for XF44-0096, 34 for XF44-0140 and 35 for XF44-0085. So this review is by another model family.

## Hosts, files, limits

- aws2 `qubes-lab-aws2` (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636) ran the source reads, xenidx and ledger_check. The lab host (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88) held the reviewers' lane dirs, the tracker (read only), `dev-qubes` `119f9b8f47` and the upstream clone (`staging` `4d908c5ec8`).
- Files in this lane dir: VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md, NOTES.md, xenidx-runs.txt, STATUS.
- Nothing was published, queued, posted or mailed, and no proof-for-publish folder exists. No test or test code was written.
- style-check was not run. This lane prepared no submitted text, advisory or proof README, so there is no WARN to answer.
