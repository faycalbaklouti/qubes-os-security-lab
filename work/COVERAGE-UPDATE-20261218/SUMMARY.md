# COVERAGE-UPDATE-20261218: TABLE.md and PLAN.md after the EXP-U67-01 mail

Internal lane record. R = /srv/qubes-lab/runs/completion-20261212. Files changed: R/SUBMISSION-GAP-20261217/TABLE.md and R/COVERAGE-GAPS-20261217/PLAN.md, nothing else. Backups: TABLE.md.bak-20261218-0531Z and PLAN.md.bak-20261218-0531Z next to each file (byte-identical to the originals, sha256 fe005051... and ebe25ab3...). Diffs: TABLE.md.diff and PLAN.md.diff in this dir. The originals were re-checked by sha256 just before the new files replaced them, so no other lane's edit was overwritten. New sha256: TABLE.md 75b30e55..., PLAN.md cd0f14b8.... Nothing was published, posted or mailed.

## Changes

| # | File, place | Change | Source |
|---|---|---|---|
| 1 | TABLE.md, Held and Submitted | The EXP-U67-01 row left Held and is now the first row of "Submitted, still open upstream", the section that holds the other 17 Dec Xen security mails (EXP-U69-01, EXP-U39-02/-08/-09, EXP-U56-F01). It names the Xen security team (security@xenproject.org) alone, no Cc, 18 Dec 05:28 UTC, the Message-ID and the proof link from the item. The note names the writer, the judge, the council and the three declined lanes. The range is now "Xen 4.17 to 4.20" (it was 4.18): the mail says 4.17 to 4.20, and the judge notes that only 4.19 was run and the branches confirm that 4.17 lacks the fix. Finding and Kind cells are otherwise unchanged. The Held intro sentence now says three are held and that EXP-U67-01 moved; its 02:00 sentence reads "were held". | JUDGE-QUEUE/verdicts/EXP-U67-gnttab-cache-flush-mail.json (decision send); JUDGE-QUEUE/done/EXP-U67-gnttab-cache-flush-mail.md (time, recipient, no Cc, Message-ID); JUDGE-QUEUE/items/EXP-U67-gnttab-cache-flush-mail.json ("proof" field: the tree URL at a4961130); R/JQ-MAIL-XEN-U67-20261218-R/SUMMARY.md (Notes: 4.17 vs 4.18; 15 of 15 Opus messages); R/EXP-U67-MAIL-MIN-20261218/SUMMARY.md; STATUS of EXP-U67-MAIL-REV-20261217, EXP-U67-MAIL-FACTS-20261218, JQ-MAIL-XEN-U67-20261218 |
| 2 | TABLE.md, Not counted | New row EXP-U10-ver-window-dump-grant-cap-pr (QubesOS/qubes-gui-daemon), after the ENTRY-UPDATES LX-01 row, in the section's three-column format: judge JQ19-U10, 12 Dec, headline maptrack exhaustion not shown, a denial of service that Qubes doesn't treat as security, nothing posted. | JUDGE-QUEUE/held/EXP-U10-ver-window-dump-grant-cap-pr.md ("Why held", point 2); JUDGE-QUEUE/items/EXP-U10-ver-window-dump-grant-cap-pr.json (per-VM max_grant_pages cap); R/GOAL-AUDIT-20261218/AUDIT.md, A4 |
| 3 | TABLE.md, top | New paragraph "Update of 18 Dec 05:35 UTC (lane COVERAGE-UPDATE-20261218)" above the 02:00 one, in the same form (what changed, sources, the previous counts). Title line now "updated 18 Dec 05:35 UTC". Counts line: "102 reached their project, 3 are held and none is open". Status table: Held 3, Submitted "74 (19 of them on 17 Dec, 1 on 18 Dec)". | The rows after changes 1 and 2 |
| 4 | PLAN.md, section 7 | Deleted "; the `-ver` lane dirs hold only their `lane.conf` so far" (the rest of the sentence stays: "(`run_chain2.sh ...` on aws2)."). In place of the deleted sentence "No row of section 1 changes until a chain and its verifier finish.", one sentence under the chain table: the cross-family check of ENTRY-XEN FINDING-01 and LEAD-01 is the Gemini first verifier's AMD bare-metal run (ENTRY-XEN-20261217-ver on amd1bm, Xen 4.19.6-9, KSM off, logs/bm-amd1bm-mtrr-tsrace.log). That run confirmed FINDING-01 with its AMD caveat and upheld the LEAD-01 downgrade. It ran 21:20:02 to 21:20:18 UTC, before the 21:25:34 domain destruction, and only the Intel run overlapped openQA, so ver2 reran Intel on perf2bm. | R/GOAL-AUDIT-20261218/AUDIT.md, A1 and A3; ENTRY-XEN-20261217-ver/SUMMARY.md (lines 5, 10, 12: verifier models, FINDING-01 and LEAD-01 results, AMD Zen 5 KSM off), SUPERSEDED.md (21:25:34 destruction), logs/bm-amd1bm-mtrr-tsrace.log (START/END lines, host=amd1bm); ENTRY-XEN-20261217-ver2/SUMMARY.md (line 80: Intel run inside the openQA session; line 146: "its AMD run is the remaining Gemini evidence") |

## Counts (TABLE.md)

| | Findings | Reached | Held | Open |
|---|---:|---:|---:|---:|
| Before (02:00 UTC) | 105 | 101 | 4 | 0 |
| After (05:35 UTC) | 105 | 102 | 3 | 0 |

Reached = Submitted 74 + Mailed early 13 + Fixed 15 = 102, and 102 + 3 + 0 = 105. Row counts per section after the change: Submitted 74, Mailed early 13, Fixed 15. Held has 4 table rows: the 3 forum guides, plus the EXP-U69-01 row that the file already kept with its 19:40 state "for the record" (sent, counted under Submitted). The U10 row is under Not counted and changes no count. In-page links checked: every `](#...)` in TABLE.md points to an existing heading (held, submitted-still-open-upstream, not-counted-as-confirmed-security-findings, fixed-closed-or-already-reported-upstream, open, mailed-as-security-reports-before-the-kind-system, claude-cyber-safeguard-declines, corrections); PLAN.md has no in-page links.

## Notes and things left as they are

- No private mail is quoted or paraphrased. The rows give only the send record (time, recipient, Message-ID) and the judge's decision. The mail text itself was not opened. The proof link comes from the queue item's "proof" field, which the judge's verdict confirms as the mail's link (gate 3, commit a4961130).
- The tracker's ops/completion-2026-12-12/ACTIONS.md (tracker commit 2c6e76279, 05:24 UTC) has no entry for the U67 mail yet, because it was synced before the 05:28 send. The row says so.
- Not changed, because the brief limits the edits: item 2 of "What the orchestrator can do now" and item 5 of the audit's "Next actions" still describe EXP-U67-01 as unsent, and "How this was checked" has no 05:35 bullet. A later map update can bring them up to date.
- The EXP-U67 declines are in the row note but not in the "Claude cyber-safeguard declines" table, which the brief didn't ask to change.
- style-check was not run: these are internal records, like the audit they follow.

## Model record

| Step | Model |
|---|---|
| Reading the sources, all edits, the checks, the diffs and this summary | anthropic/claude-opus-5-5 (this lane's transcript; no refusal fallback answered) |
