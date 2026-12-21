# XV-034 summary

This lane gave the 21 LEAD lines of reviewer lanes XF43-0067 to XF43-0076 (libxl in Xen 4.19.6, as Qubes R4.3 ships it) a second review from another model family. It also ran a variant search for the 18 leads it didn't refute, re-reviewed 3 sampled clean rows per reviewer, and ran the ledger gate and the LEDGER.times check. It was source review only: no tests and no test code.

## Verdicts

| Verdict | Count | Leads |
|---|---|---|
| duplicate | 13 | X43-0067-01, -02, -03, -04, -05, X43-0070-01, X43-0071-01, X43-0072-02, -03, -05, -06, X43-0073-03, X43-0074-01 |
| refuted | 3 | X43-0068-02, X43-0072-04, X43-0073-01 |
| code-note | 4 | X43-0068-01, X43-0071-02, X43-0071-03, X43-0073-02 |
| needs-lab | 1 | X43-0072-01 |
| confirmed-source | 0 | |

Two of the duplicates point at r44 leads that XV-024 judged needs-lab, and I read them the same way for r43: X43-0072-02 (the suspend event-channel loop, twin X44-0226-02) and X43-0072-05 (the suspend binding leak, twin X44-0226-04). Their lab runs should include an r43 host. Of the other duplicates, four are tracker items: the EXP-U29-ver disk-eject kit, already mailed, and EXP-U29 finding-04. The rest repeat XV-023 and XV-024 code-notes.

## For the orchestrator

X43-0072-01 is the one new item that needs a lab. Qubes patch 0612 added a stub-domain branch to libxl__dm_resume. It resumes a stub domain it finds suspended with `dmrs->suspend_cancel`, a field that only libxl__domain_resume sets. On the unpause path the field is 0, so libxl runs the non-cooperative xc_domain_resume_any on the PV stub domain. That function uses two frame numbers from a page the stub domain chooses as indexes into the mapped p2m, without a bound check, and writes the results back into that page.

dom0 reaches it through libvirt's unpause: qvm-unpause, or host wake-up for a qube that qubesd paused instead of suspending. The result is an out-of-bounds read in dom0's libvirt daemon, which either crashes it or copies its memory into the stub domain. The same code is in r44 (libxl_dom_suspend.c:662) and dev-qubes, where XF44-0226 marked the function clean, so that clean row in XV-024's group is affected too. VERIFY.md describes what a test should observe and what a fix has to do. Nothing was queued: a judge item needs the lab result first.

V-034-01 (code-note, VARIANTS.md) is a new dom0-only bug next to X43-0068-01. If libxl__device_disk_setdefault fails during the bootloader's local disk attach, the bootloader's completion callback runs twice. The libxl bootloader never runs in R4.3.

## Variants

| Variant | Verdict |
|---|---|
| V-034-01 libxl_disk.c:1457 double completion on the local-attach error path | code-note |
| V-034-02 libxl_qmp.c:928 human-monitor-command without a timer | duplicate V-024-04 |
| V-034-03 libxl_dm.c:3509 qdisk backend kill by a pid kept in /libxl | duplicate V-024-03 |

The raw xenidx output is in variants/, 3 runs per lead and 10 hits each.

## Sample of clean rows

30 of 30 sampled clean rows agree: 3 per lane, chosen with `shuf -n 3 --random-source=<(yes 034)` (SPOTCHECK.tsv, spotcheck-sample.txt). One row's reason is imprecise without changing the verdict. XF43-0072's domain_resume_done credits the xc_domain_resume_hvm path, but Qubes' wake-up passes suspend_cancel 1, so the cooperative resume runs.

## Ledger gate and LEDGER.times

`python3 /srv/lanes/xenwave/ledger_check.py <chunk> LEDGER.tsv` printed `OK` for all ten lanes (ledger-check.txt). Every LEDGER.times has one line per ledger row, in ledger order.

Three lanes wrote their rows in batches and are in REDO.tsv as `ledger written in one go`:

| Lane | Rows | Distinct times | Most rows in one second | Ledger written | Session |
|---|---|---|---|---|---|
| XF43-0071 | 31 | 6 | 11 | 06:12:33Z to 06:19:29Z | 06:07:13Z to 06:26:19Z |
| XF43-0073 | 52 | 6 | 15 | 06:13:37Z to 06:21:20Z | 06:07:21Z to 06:30:46Z |
| XF43-0074 | 30 | 7 | 7 | 06:11:54Z to 06:17:03Z | 06:07:25Z to 06:20:38Z |

The other seven lanes have one timestamp per row. That includes three with short spans for small chunks: XF43-0068, XF43-0070 and XF43-0075 (ledger-times.tsv, NOTES.md). REDO.tsv: 3 lanes. Their sampled clean rows and leads held up.

## Model record

| Step | Model |
|---|---|
| Lead verification against r43, r44, dev-qubes, libvirt patches and qubes-core-admin (VERIFY.md) | Claude Opus 5.5 |
| Variant search with xenidx.py and review of the hits (VARIANTS.md) | Claude Opus 5.5 |
| Clean-row sample and re-review (SPOTCHECK.tsv) | Claude Opus 5.5 |
| Ledger gate and LEDGER.times check (REDO.tsv) | Claude Opus 5.5 |
| Notes, this summary and STATUS | Claude Opus 5.5 |

Source: my transcript (/srv/lanes/XV-034/out.jsonl on aws2). Every assistant message carries `"model":"claude-opus-5-5"` from provider anthropic. The provider refused three turns ("Cyber safeguards flagged this message"), and each time the refusal fallback ran the turn again on Claude Opus 5.5. No Gemini or GPT model answered any part of this lane. The writer gate had picked Opus 5.5 because Fable was unavailable at the start (family.note).

The reviewed lanes ran only on Gemini 4 Neon, per their own transcripts on aws2, counting assistant messages by model:

| Lane | Gemini 4 Neon messages |
|---|---|
| XF43-0067 | 63 |
| XF43-0068 | 43 |
| XF43-0069 | 45 |
| XF43-0070 | 48 |
| XF43-0071 | 41 |
| XF43-0072 | 75 |
| XF43-0073 | 49 |
| XF43-0074 | 36 |
| XF43-0075 | 44 |
| XF43-0076 | 76 |

So this review comes from another model family. Nothing was posted, queued or mailed, no subagents were started, and the reviewers' files weren't edited.
