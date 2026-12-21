# XV-R07 summary

WORKING: XV-R07 - done. skills loaded: none needed (internal review notes, nothing to submit) 2026-12-21.

Second review, by another model family, of the 4 LEAD lines in the X44-0248 chunk (tools/xenstored/core.c:1-1500, r44), from lanes XF44-0248-R (3 leads) and XF44-0248 (1 lead). Both reviewer lanes ran on Gemini 4 Neon (out.jsonl: 235 and 260 assistant messages, one Claude Opus 5.5 message each). This lane ran wholly on Claude Opus 5.5 (out.jsonl: 103 assistant messages, all claude-opus-5-5, no refusal fallback), so it is an independent family.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| duplicate | 3 | X44-0248R-01 and X44-0248-01 (the same db_write() errno defect, already needs-lab in R/XV-026, R/XV-026S, R/XV-R03); X44-0248R-02 (tracker advisory 60 item 1, patch 05, QubesOS/qubes-vmm-xen#229) |
| needs-lab | 1 | X44-0248R-03 (a frontend qube can fill its backend driver domain's xenstore memory quota with distinct watch events, so events for other qubes are dropped) |
| code-note | 0 | |
| confirmed-source | 0 | |
| refuted | 0 | |

My own reading of the duplicates: X44-0248-01 / R-01 is needs-lab (any qube can abort dom0 xenstored; availability only). R-02 is needs-lab for a live run the advisory did not do, availability only. For R-03 I narrowed the reviewer's claim: charging events to the receiving connection is XSA-326's intended design (commit f6d0013364), and the privileged-watcher part concerns trusted dom0 daemons. What remains is the case of dropping a third domain's events through the backend's state watch, which has no depth limit.

Variants: 1 new location, V-R07-01 (write_node_raw() turns quota failures into EIO; code-note, same root cause as X44-0248-01). The xenidx.py runs (4 similar, 8 query) found no other handler that returns 0 without a reply, and no other quadratic list walk.

## Ledgers and sample

| Lane | ledger_check.py | LEDGER.times | Clean rows | Sampled | Agreement |
|---|---|---|---:|---|---|
| XF44-0248-R | OK X44-0248 rows=59 | 59 lines in 8 batches from 12:30:25Z to 12:45:31Z (lane ran 12:27-12:53) | 52 | new_buffer, send_directory_part, send_directory | 3/3 clean |
| XF44-0248 | OK X44-0248 rows=59 | 59 lines in 8 batches from 04:40:15Z to 04:52:49Z (lane ran 04:36-05:00) | 54 | get_node, get_node_const, get_node_chk_perm | 3/3 clean |

Neither ledger was written in one go: both are spread over 13 to 15 minutes in batches of 3 to 10 rows. So I sampled 3 rows per lane (shuf -n 3 --random-source=<(yes R07) over the clean rows). Sample agreement 6/6. REDO.tsv has only its header.

## Model record

| Step | Model |
|---|---|
| Lead verification (all 4 leads), reach, newer code, earlier reports | anthropic/claude-opus-5-5 |
| Variant searches and V-R07-01 | anthropic/claude-opus-5-5 |
| Spot checks and ledger checks | anthropic/claude-opus-5-5 |
| Findings under review | gemini/gemini-4-neon (XF44-0248, XF44-0248-R) |

## Notes for the orchestrator

- X44-0248-01 is the strongest item in this chunk and has had three Claude-family reviews now. It is the same failure mode as XSA-481, and it is still unfixed in dev-qubes 119f9b8f47 and in r43. It needs one lab run before any report. Xen takes bug reports only (no patches), so it would go to the Xen security team as a bug report.
- R-03 depends on the backend quota actually filling, so it needs the lab before any claim; availability only.
- Nothing was queued, posted or published. No proof-for-publish folders.
- The xenidx outputs are in xenidx/ in this lane dir.
