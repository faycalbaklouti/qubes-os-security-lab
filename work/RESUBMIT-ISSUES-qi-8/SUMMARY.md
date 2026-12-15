# RESUBMIT-ISSUES-qi-8: new bodies for QubesOS/qubes-issues #11408, #11412, #11413 and #11414

This lane rewrote the bodies of three of our open issues to the rules of 14 Dec 2026 and skipped the fourth. It posted, edited and commented nothing. A judge applies each queue item in place. No title changes, because the kind review confirmed no change of tag for any of the three.

| Issue | Written or skipped, and why | Council result | Queue item |
|---|---|---|---|
| [#11408](https://github.com/QubesOS/qubes-issues/issues/11408) | Written. The title and its `[sec:mid]` tag stay. The open fix PR QubesOS/qubes-anaconda-addon#30 carries the explanation, so the issue stays short and points to it. | Round 4 clean: 3 valid critiques (GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2), 0 blocking points | `RESUBMIT-ISSUES-qi-8-qubes-issues-11408.json` |
| [#11412](https://github.com/QubesOS/qubes-issues/issues/11412) | Written. The title and its `[sec:mid]` tag stay. The open fix PR QubesOS/qubes-mgmt-salt#50 carries the explanation. | Round 4 clean: 3 valid critiques (Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon; the Claude Fable 5.2 critic failed), 0 blocking points | `RESUBMIT-ISSUES-qi-8-qubes-issues-11412.json` |
| [#11413](https://github.com/QubesOS/qubes-issues/issues/11413) | Written. The title and its `[sec:low]` tag stay. The issue has no fix PR, so it carries its own explanation. | Round 7 clean: 3 valid critiques (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon), 0 blocking points | `RESUBMIT-ISSUES-qi-8-qubes-issues-11413.json` |
| [#11414](https://github.com/QubesOS/qubes-issues/issues/11414) | Skipped. Maintainers disputed the finding with no decision: marmarek quoted our Expected sentence and answered "I'd say currently it works as intended", and ben-grande disputed the analysis on our PR QubesOS/qubes-core-admin#1033. The lane CLOSE-11414 then closed the issue as not planned (14 Dec 19:27:57 UTC) and #1033 unmerged (19:28:23 UTC). On 15 Dec the issue is still closed as not planned, with the `R: self-closed` label. No body, council round or queue item exists for it, and the quoted sentence is unchanged. | none | none |

All three queue items are in `JUDGE-QUEUE/items/` on the lab host. None is claimed, held or done.

## What the judge needs to know

- In the GitHub snapshot of 15 Dec 14:13:10 UTC, the live bodies of #11408, #11412 and #11413 match the hashes in their queue items (`current_body_sha256_at_snapshot`). None of the three has a comment, and both fix PRs are open.
- Each queued body is byte-identical to the input of its last council round, which was clean (`planned_body_sha256`: #11408 `44cd84d9...`, #11412 `3b61233d...`, #11413 `cc30a2fc...`). A change by the judge needs one more council round.
- Three open PR items touch these issues: RESUBMIT-CODE-anaconda-addon-30 (keep #30), RESUBMIT-CODE-mgmt-salt-50 (new commit for #50, same title) and RESUBMIT-CODE-dist-upgrade-26 (new commit and title for #26). None of them makes a sentence in our bodies wrong. #11412 points to #50 and to its own test record. #11413 says #26 "changes which devices the upgrade puts into the devices file", which stays true under the planned title "Import LVM devices with the R4.2 default filter". The planned patch also keeps the `lvmdevices --refresh --update` call that #11413 cites (a context line of the patch; line 568 of `scripts/qubes-dist-upgrade-r4.3.sh` at `2e507773`).
- TIGHTEN-POSTS-20261214-r08 (#11413) and r28 (#11412) stay held as superseded by these items.
- Kind for #11413: the run shows only a denial of service on the added pool, and the issue has no `security` label. QSB-078 is the project's own bulletin for this exposure: it names the same blocked operations and says the parser exposure could be chained with another attack. The title keeps `[sec:low]`, because SEC-KIND-XFAM confirmed no change. Both sides are in the queue item's `kind_review_note` for the kind review.
- Style checker (`style-check --kind issue --repo QubesOS/qubes-issues --title <title>`): 0 failures on all three bodies. Each body has one warning (S6) on the `Models used:` line, whose one-line form the brief fixes. #11412 also keeps the warning about the `qubesctl:` prefix in its title, because the brief changes a title only with a kind change. The answers are in NOTES.md and the RESPONSES files.

## Model record

Earlier steps, from `RESUBMIT-ATTRIB/attribution.json`, as they appear in each `Models used:` line:

| Issue | Finding | Verification | Earlier review |
|---|---|---|---|
| #11408 | unknown | Claude Opus 5.5 | Claude Opus 5.5 |
| #11412 | Gemini 4 Carbon | Claude Opus 5.5, Gemini 4 Neon | Claude Opus 5.5 |
| #11413 | unknown | Claude Fable 5.2, Gemini 4 Neon | Claude Opus 5.5 |

Steps in this lane. Each row counts the assistant messages with content in that run's transcript (`attempt-N/out.jsonl`; run 9 is `out.jsonl`), by the model that sent them:

| Run (UTC) | Models | What it wrote |
|---|---|---|
| 1, 14 Dec 16:08-18:00 | Claude Fable 5.2 49, Claude Opus 5.5 7 | fact lists, plans and first drafts of #11408, #11412 and #11413; the skip record for #11414; round-1 plan councils |
| 2, 14 Dec 18:02-18:47 | Claude Fable 5.2 33 | nothing new (provider timeouts) |
| 3, 14 Dec 19:21-22:51 | GPT 6.3 Astra 354, Claude Opus 5.5 134, Claude Fable 5.2 56 | Fable: a new template for #11408. Opus: the plan decisions and round-1 answers, the round-2 bodies, the queue-item edit for #11412 and the last revision of #11408. Astra: the round-3 and round-4 revisions of #11412 and #11413, the answers of rounds 2 and 3, the queue items for #11412 and #11408, and the #11414 closure check |
| 4, 15 Dec 03:07-03:10 | none (20 failed turns) | nothing |
| 5, 15 Dec 09:56-10:08 | Claude Fable 5.1 10 | one entry in NOTES.md |
| 6, 15 Dec 10:40-12:23 | Claude Opus 5.5 79 (and 16 empty Claude Fable 5.1 messages) | #11413: the round-4 interruption record and answers, the revisions reviewed in rounds 5 and 6, the round-5 answers |
| 7, 15 Dec 12:25-13:09 | Claude Opus 5.5 13 | #11413: the round-6 changes, and Gemini 4 Carbon added to the Models line (last body edit, 13:05:33) |
| 8, 15 Dec 13:24-14:31 | Claude Opus 5.5 47 | #11413: the round-6 and round-7 answers, the round-7 run, a first queue-item script (it had two quoting errors and never ran) |
| 9, 15 Dec from 14:39 | Claude Opus 5.5 | #11413: the claim checks, the fixed queue-item script and the queue item, the lab-host copy; this summary and STATUS. No body text changed |

Council critics, from each round's SUMMARY.md (the actual model where council.py recorded it). A failed, refused or stopped critic counts as not done:

| Issue | Round 1 (plan) | Round 2 | Round 3 | Round 4 | Later rounds |
|---|---|---|---|---|---|
| #11408 | Astra, Neon, Opus | Astra, Neon, Fable | Neon, Opus, Fable: clean | Astra, Neon, Fable: clean | none |
| #11412 | Astra, Neon, Opus | Astra, Neon, Carbon (Fable failed) | Neon, Opus, Fable | Neon, Opus, Carbon (Fable failed): clean | none |
| #11413 | Astra, Neon, Opus | Astra only (incomplete) | Neon, Opus, Fable (that slot finished by Opus) | Neon, Opus (interrupted) | 5: Astra, Neon, and the Fable slot answered by Opus, the author's own model: clean; 6: Astra, Neon, Carbon (Fable failed): clean; 7: Astra, Neon, Carbon: clean |

The `review by` part of each Models line names the earlier reviewer and every model that completed a critique of that text. The `text by` part names Claude Fable 5.2, Claude Opus 5.5 and GPT 6.3 Astra for all three bodies. Claude Fable 5.1 wrote no part of a body. No Gemini model wrote any part of a body, a queue item or this summary.

## Files

- On the lab host, `RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-<N>/`: `body.md`, `queue-item.json`, `style-check.txt`, `FACTS.md`, `PLAN.md` and `council-logs/` (the answers of every round). `ISSUE-qubes-issues-11414/SKIPPED.md` records the skip. `NOTES.md` has the lane log, and `CONSTRAINTS.md` the fixed rules that were given to the critics.
- Council records: `COUNCIL/RESUBMIT-ISSUES-qi-8-<N>/round-*/` (PROMPT, inputs, each critique, SUMMARY, RESPONSES).
- No proof folder for publication, no VM, no build, and no job on another host.
