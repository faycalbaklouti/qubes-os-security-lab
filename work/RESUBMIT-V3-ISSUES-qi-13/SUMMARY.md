# RESUBMIT-V3-ISSUES-qi-13: two issue bodies brought to the 15/16 Dec standard

Both issues have a council-clean text in the judge queue. This lane posted, edited and commented nothing.

| Issue | Written or skipped, and why | Council result | Queue item |
|---|---|---|---|
| [QubesOS/qubes-issues#11405](https://github.com/QubesOS/qubes-issues/issues/11405) `[bug:low]` | Written. **Title changed** to the symptom without the component prefix: "Copying a folder from a Windows qube follows directory links inside it [bug:low]". Six headings, steps with role-named qubes, Expected as an observable only, the design question asked directly, one fold of the decisive lines (installed build and test build). Hashes, boot ID, KSM and the stock build stay on the proof page. Supersedes the held RESUBMIT-ISSUES-qi-7 item. | round 1 plan: blocking (2, answered); round 2 prose: clean | `RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11405.json` |
| [QubesOS/qubes-issues#11418](https://github.com/QubesOS/qubes-issues/issues/11418) `[bug:low]` | Written; title unchanged. The 300-line trace becomes one fold of decisive lines (verbatim, in log order, `[...]` for gaps) with the full log linked. One sentence on why it isn't a security issue (ben's reason on #1041) replaces the paragraph. Points to QubesOS/qubes-core-admin#1041 and says what it does and what its review proposes. The existing cc stays. | round 1 plan: blocking (2, answered); round 2 prose: blocking (reader: "what the change does", fixed); round 3: clean | `RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418.json` |

## What the judge needs to know

- Each body is the last clean round's cut text plus the changes listed in that round's RESPONSES.md (#11405: one skimmed sentence deleted, one "It" made explicit; #11418: "policy changes" corrected to "the policy that applies to it", one possessive removed). `planned_body_sha256` matches body.md on the lab host (checked).
- Neither issue has comments, and nobody quoted either body, so nothing had to be kept word for word. The live bodies match `current_body_sha256` at snapshot 2026-12-16T04:07:35Z.
- No PROOF_URL tokens and no new proof folder: every link is an existing tracker or upstream permalink. Every quoted line in both folds was checked against the published logs (`t5-filesender-before-after.log` at b19c7e83, `arm-1-stock.sh.log` at 9f1cb76a).
- Kind: no change proposed for either issue.
- #11418 attribution: `RESUBMIT-ATTRIB/attribution.json` (generated 14 Dec) has no entry for this 15 Dec issue, so the earlier steps come from the Models used line on the issue and its proof page, and the kind step from COUNCIL/REV-1041-BEN-kind.
- Follow-up for the PR lane, not folded in here: the user's 15 Dec 23:39 comment on QubesOS/qubes-core-admin#1041 notes that the PR body still has a "Security grounds:" paragraph under the `bug:` tag (D4.9).

## Style check (`style-check --kind issue --repo QubesOS/qubes-issues --title <title> body.md`)

| Issue | Result | WARN answered |
|---|---|---|
| #11405 | 0 failures, 0 warnings | - |
| #11418 | 0 failures, 0 warnings | - |

Outputs: `ISSUE-qubes-issues-<n>/style-check.txt`. The writer drafts failed on the disclosure form only (no `Written with AI assistance:` prefix); fixed before round 2.

## Model record

| Step | Model |
|---|---|
| Earlier steps (finding, verification, review, kind) | in each item's `models` field: #11405 from `RESUBMIT-ATTRIB/attribution.json`, #11418 from its Models used line and COUNCIL/REV-1041-BEN-kind |
| PLAN.md, FACTS.md, RESPONSES.md, post-writer and post-cut edits, queue items, this summary | Claude Opus 5.5 (this lane; the writer gate picked Opus) |
| Bodies of #11405 and #11418, first draft | Claude Opus 5.5 through `prose_writer.py` (clean context, FACTS and three qubes-issues examples; MODEL.txt: claude-opus-5-5) |
| Council critic (plan, cut, reader, all rounds) | GPT 6.3 Astra |

Council records: COUNCIL/RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11405/round-1..2, COUNCIL/RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418/round-1..3, each with RESPONSES.md.


## Hold answers (16 Dec, after the 04:56Z pre-judge holds)

| Issue | Hold point | Answer |
|---|---|---|
| #11405 | No "Models used for each step" section on the proof page | Pipeline step: models_step.py writes it from the item's `models` record (one key per step) and repoints the proof links. This lane can't run it because it pushes to the tracker. Item updated in place. |
| #11418 | Same models section | Same answer as #11405. |
| #11418 | Proof README lead argued the old security framing | Already fixed at tracker c57aee724 (lane REV-1041-BEN): the "compromised qube" sentence is gone and the lead says it isn't a security issue. Only README.md changed in that folder since 9f1cb76a, so the repointed links still show every quoted log line. |

No body or title changed, so there was no new council round. Both items now carry `body_sha256` in place of `planned_body_sha256` (same value), because models_step.py only refreshes `body_sha256` when it repoints links. For the orchestrator: models_step.py's automatic selection skips items that already have a verdicts/ or prejudge/ entry, so run it with these two item ids. Model for this pass: Claude Opus 5.5.

