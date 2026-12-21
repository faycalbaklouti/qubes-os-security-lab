# XV-026S: second review of XF44-0245 to XF44-0254

VERIFY.md has a verdict for each of the 33 leads of the ten reviewer lanes. Five need a lab test, the code alone confirms none, and two reviewer lanes need a redo, because a sampled clean row should have been a lead. XF44-0251 noted no leads. None of the noted code has changed upstream. The dev-qubes branch at 119f9b8f47 and upstream staging at 4d908c5ec815 match r44 for every file with a lead line. The only differences are the Qubes patches 0602 and 0607 in the vchan files, and staging has had no xenstored commit since 6b30eca0e3 (XSA-514, 2026-09-18).

## Verdicts

| Verdict | Count | Leads |
|---|---|---|
| needs-lab | 5 | X44-0247-01, X44-0248-01, X44-0249-02, X44-0253-04, X44-0254-01 |
| confirmed-source | 0 | |
| code-note | 9 | X44-0245-01, X44-0247-02, X44-0247-06, X44-0247-07, X44-0249-04, X44-0249-05, X44-0249-06, X44-0252-05, X44-0253-06 |
| duplicate | 16 | X44-0245-02, X44-0246-01, X44-0246-02, X44-0246-03, X44-0247-03, X44-0247-04, X44-0247-05, X44-0249-01, X44-0250-01, X44-0252-01, X44-0252-02, X44-0252-03, X44-0252-04, X44-0253-02, X44-0253-03, X44-0253-05 |
| refuted | 3 | X44-0246-04, X44-0249-03, X44-0253-01 |

Each duplicate line names the earlier record and gives my own reading. X44-0249-01 is the handler side of X44-0248-01, so its reading is needs-lab too. What the five lab tests should observe, in short:

- X44-0247-01: a stub domain keeps dom0's vchan-socket-proxy copying in its drain loop with stores to the shared ring alone. Compare the CPU time of the proxy with that of the stub domain.
- X44-0248-01: an XS_SET_PERMS (or an XS_WRITE to an existing node) that crosses the memory quota returns 0 without a reply. Look for xenstored aborting at `assert(conn->in == NULL)` instead of an ENOMEM reply.
- X44-0249-02: an XS_RM in a transaction that already holds 1023 nodes runs `corrupt()` and a full `check_store()` on every request, outside the write rate limit. Time the store check and another domain's wait.
- X44-0253-04: an XS_RM on a transaction copy whose owner has died runs `corrupt()` twice per request. The setup needs two cooperating domains.
- X44-0254-01: the unkeyed node hash lets one domain put about 1000 nodes on one hash value, which can be another domain's path. Measure that domain's reads and one `check_store()`.

X44-0247-01 differs from XV-035's code-note on its r43 copy X43-0082-01. VERIFY.md gives the reason: the drain loop is the one place where the stub domain sets dom0's CPU use without any notification.

## Variants

For each lead I did not refute, I ran one `similar` and two `query` searches with the xenidx index. The queries and their top 10 hits are in xenidx-runs.tsv and xenidx-hits.tsv, and VARIANTS.md lists the hits I read. Two new locations came out, and both are in earlier records already. V-026S-01 is `delete_child()` reaching `corrupt()` through a stale transaction copy of the parent. R/XV-R03/VARIANTS.md names it as XV-026's V-026-01, and my reading is needs-lab. V-026S-02 is the commit write-back of a copy whose owner has died. It is the `-K` case of X44-0256-03 in R/XF44-0256/FINDINGS.md. My reading is code-note. Without that non-default option, xenstored deletes the dead domain's nodes, and the commit fails with EAGAIN first.

## Clean-row sample and ledgers

ledger_check.py passes on all ten LEDGER.tsv files, and every LEDGER.times has one line per function. The local copies I read match the originals (md5). Seven lanes look written in one go. In XF44-0246, XF44-0248, XF44-0249, XF44-0252, XF44-0253 and XF44-0254, most consecutive times are equal (26 of 34 up to 53 of 59 gaps are 0 s). XF44-0251 has six functions within 3.5 minutes, about 33 s apart, so only its span flags it. Those seven lanes got 6 sampled clean rows and the other three got 3, drawn with `shuf --random-source=<(yes 026S)`. For six rows I took the three of the 3-row draw, then the next new rows of the 6-row draw. Of the 51 rows, 49 agree with the reviewer.

| Lane | Function | Why the row is not clean |
|---|---|---|
| XF44-0248 | send_event | The duplicate scan of the watcher's queue runs before the event is charged, so a guest that stops reading makes every new event rescan a long queue. Tracker patch 05 (advisory 60) measured it and fixes it. |
| XF44-0249 | delnode_sub | Its `domain_nbentry_dec()` error exit leaves the transaction entry marked deleted, without deleting the copy or failing the transaction. This is the chain of X44-0253-04, and XF44-0249-R lists it as X44-0249R-05. |

Both lanes are in REDO.tsv. The 21 extra rows of the one-go lanes all agree, so the timing alone sends no lane to a redo.

## Independence

Every assistant message in the ten reviewer transcripts is from ai-gateway gemini/gemini-4-neon, so this review comes from another model family. I didn't open XV-026's lane dir or its files. One grep of the tracker printed the names of its copies under tracker/work/XV-026/, and I left them unopened. Still, the verdicts of XV-026 reached me through R/XV-R03. Its VERIFY.md and VARIANTS.md quote them for the X44-0248, X44-0249 and X44-0253 leads, and they name `delete_child()` as V-026-01 of XV-026. I read XV-R03 after I had drafted my own verdicts for those leads.

## Models

| Step | Model |
|---|---|
| Lead verification, variant search, clean-row sample, ledger checks; VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv | anthropic/claude-opus-5-5: every assistant message in this lane's transcript names it, including the turns retried after provider refusals |
| SUMMARY.md and STATUS | ai-gateway-anthropic/claude-opus-5-5, after the retry engine moved the session to that route |

Fable was unavailable when the lane started (family.note), so Claude Opus 5.5 did all the work. No tests or demonstration code were written or run, nothing was queued for the judges, and there is no proof-for-publish folder.

skills loaded: qubes-description-quality, clear-human-communication 2026-12-21T12:15Z

style-check --kind comment on this file: every prose warning is fixed. The remaining FAILs and the heading WARN come from the rules for public QubesOS posts (disclosure line, model names, lane vocabulary). This internal record keeps them, because the brief asks for the model record and the independence statement above.
