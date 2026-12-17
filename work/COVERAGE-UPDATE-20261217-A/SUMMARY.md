# COVERAGE-UPDATE-20261217-A: coverage map and submission table brought to 17 Dec 19:40 UTC

Status: done. Both files were updated in place on the lab host, each after a backup next to it. Nothing was published, posted or queued. These are internal records: no skill-based text check was needed, and no style-check was run.

Backups: `R/COVERAGE-GAPS-20261217/PLAN.md.prev-20261217T1940Z` and `R/SUBMISSION-GAP-20261217/TABLE.md.prev-20261217T1940Z` (R = /srv/qubes-lab/runs/completion-20261212). Both live files had the md5 of my working copy when I uploaded (8aa45a30..., ffe155fd...), so no other lane's edit was overwritten. `diff` against the backups shows only the rows and sections listed below.

## PLAN.md (coverage map)

| Where | Change | Evidence |
|---|---|---|
| Status counts table | last column now "17 Dec 19:40 UTC": covered 94 -> 96, partly 2 -> 0 (the 14:45 values are in the new update note) | rows 10 and 33 below |
| New paragraph "Update of 17 Dec 19:40 UTC" | what moved and why | this file |
| Section 1 header | last status column renamed "17 Dec 19:40" (unchanged rows keep their value) | - |
| Row 1 | remaining gap: EXP-U67-01's mail held for a council revision by a Claude writer | JUDGE-QUEUE/verdicts/EXP-U67-ver-xen-gnttab-cache-flush-overrun.json |
| Row 5 (stays hardware-only) | evidence: XEN-CPU-SIDECHAN-EVAL-20261217 and -ver results, #11369 judged [feat:low], title edit queued, FINDINGS-XEN-CPU-SIDECHAN-20261217 running. Gap: a bare-metal AMD Zen (and maybe Intel hybrid) host is being rented, no host name yet | XEN-CPU-SIDECHAN-EVAL-20261217-ver/SUMMARY.md and TRACKER-NOTE.md; PRIORITY-qubes-issues-11369-tag-20261217/VERDICT.md; JUDGE-QUEUE/items/RETITLE-11369-20261217.json; aws2 /srv/lanes/FINDINGS-XEN-CPU-SIDECHAN-20261217 (process running, no STATUS); the rental comes only from this lane's brief |
| Row 10 | partly -> covered. EXP-U69 done (01 `sec:low`, 02 to 08 `bug:low`), EXP-U69-ver done (Gemini 4 Neon, five-arm bare-metal rerun). Gap: the 01 mail is with the Claude judge, verdict "send", proof at tracker e3799b0f, not sent at 19:40Z | EXP-U69/SUMMARY.md, findings.json, STATUS; EXP-U69-ver/SUMMARY.md, STATUS; JUDGE-QUEUE/verdicts/EXP-U69-netback-zc-mail.json; tracker e3799b0f (ancestor of origin/main) |
| Row 33 | partly -> covered. Environment B ran on R4.4.1, GPT 6.3 Astra verdicts, proof page with VERDICT-GPT.md and VERDICT-GPT-B.md published. Gap: 03 and 04 not run on R4.4, 06 (c) has no verdict | R44-LAB-EXP-U36-20261217/SUMMARY.md, STATUS; tracker 5633eb3b (ancestor of origin/main, files listed with `git ls-tree`) |
| Row 95 | F02 mailed 18:56Z, ruled intended by the project (private reply) | JUDGE-QUEUE/done/EXP-U71-ver-fred-pv-ibpb-entry.md; reply: this lane's brief only |
| Row 97 | F01 posted as qubes-issues#11422 | JUDGE-QUEUE/done/EXP-U70-F01-ISSUE-WRITER-20261217.md |
| Section 2.1 | note: linux-next moved into /srv/qubes-lab/repos (`forks/linux-next` is a symlink since 19:32Z), and refresh_repos.sh fetches every git dir there. All 18 repositories rated gap or covered elsewhere are present. The linux-next table row was updated | `ls`/`readlink` on aws; /srv/qubes-lab/scripts/refresh_repos.sh; directory check of the 18 |
| Section 5 | 19:40 state paragraph: the R4.4 OPEN.md item is closed; the 6.6/6.1 kernel check is in ENTRY-UPDATES' scope; perf3bm still on 4.19.6-7 | R44-LAB-EXP-U36-20261217/SUMMARY.md; ENTRY-UPDATES prompt.md; EXP-U69/SUMMARY.md |
| Section 6 | method bullet for this update | - |
| New section 7 | entry-point wave: one row per chain (ENTRY-QREXEC, -GUI-AUDIO, -XEN, -VMDATA, -ADMINAPI, -UPDATES), all "running" | aws2 /srv/lanes/ENTRY-*-20261217/{prompt.md,family.note}, `-ver/lane.conf` (gemini-4-neon xhigh), `pgrep` shows run_chain2.sh with opus-5-5 then gemini-4-neon for each; no STATUS in any finder or verifier lane |

## TABLE.md (submission table)

| Where | Change | Evidence |
|---|---|---|
| Title and lead | 101 -> 102 findings (+EXP-U69-01); 88 -> 89 confirmed by a verifier; 94 -> 96 reached, 4 -> 3 held, 3 open | rows below |
| New paragraph "Update of 17 Dec 19:40 UTC" | U70-F01 posted, U70-ver draft retired, U71-F02 mailed and ruled intended, U69-01 new, U67-01 back with its writer, openQA item (not security, not counted) | done/ records; held/EXP-U70-ver-privcmd-pv-ioreq-alias.md; OPENQA-UPDATE-20261217/SUMMARY.md and FINDINGS.md; held/OPENQA-UPDATE-20261217-dispvm-pr.md |
| Count table | Held 4 -> 3, Submitted 67 -> 68 (14 on 17 Dec), Fixed 14 -> 15 | - |
| "What the orchestrator can do now", item 2 | the remaining holds are now U67-01 (writer lane) and U69-01 (send) | verdicts above |
| "How this was checked" | 19:40 sources bullet | - |
| Held: EXP-U67-01 | new hold reason (Gemini-fallback judge, queued bytes not the council cut, no PLAN.md, model line, stable-4.18 citation) and next step | JUDGE-QUEUE/verdicts/EXP-U67-ver-xen-gnttab-cache-flush-overrun.json; EXP-U67-ver/holdfix-...-1.requested (18:45Z) |
| Held: EXP-U69-01 | new row | EXP-U69/findings.json; EXP-U69-ver/SUMMARY.md; EXP-U69-01-MAIL-WRITER-20261217/SUMMARY.md; JUDGE-QUEUE/verdicts/EXP-U69-netback-zc-mail.json |
| Held: EXP-U70-F01, EXP-U71-F02 | removed from Held | - |
| Submitted: EXP-U70-F01 | new row, qubes-issues#11422 | JUDGE-QUEUE/done/EXP-U70-F01-ISSUE-WRITER-20261217.md; EXP-U70-F01-ISSUE-WRITER-20261217/SUMMARY.md |
| Fixed/closed: EXP-U71-F02 | new row: mailed 18:56 with its Message-ID, "ruled intended by the project (private reply)", paraphrased | JUDGE-QUEUE/done/EXP-U71-ver-fred-pv-ibpb-entry.md; reply: this lane's brief only |

## Points for the orchestrator

- The Xen security team's private reply on EXP-U71-F02 is in no lab or lane file that I could find (searched R and aws2 lane files for the Message-ID and for FRED/IBPB text after 18:56Z). Both files cite the orchestrator's brief as the source. A short internal record of the reply in `R/JQ-MAIL-XEN-U71-20261217/` would back it up.
- EXP-U67-01's writer lane EXP-U67-01-MAIL-COUNCIL-20261217 (Claude Opus 5.5, started 15:20Z, before the 18:43Z hold) has no lane dir on the lab host. At 19:24Z its transcript showed only "not written yet" nudges, so check whether it is really working on the holdfix.
- EXP-U69-01: the judge JQ-MAIL-XEN-U69-20261217 has STATUS done and verdict "send", the item is still in items/, and there is no done/ record yet.
- OPENQA-UPDATE-20261217: its Matrix reply and follow-up are ready for the orchestrator to post (texts/), and the fix PR stays held for the maintainers' choice.

## Model record

| Step | Model (this lane's transcript) |
|---|---|
| Reading the records, the checks on aws and aws2, edits to PLAN.md and TABLE.md, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`); no refusal fallback answered |
