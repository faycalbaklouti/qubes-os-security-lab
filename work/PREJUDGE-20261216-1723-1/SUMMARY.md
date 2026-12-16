# PREJUDGE-20261216-1723-1: pre-judge of two rework items

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5, not a fallback), 16 Dec 2026 17:24-17:38 UTC, on aws2.
skills loaded: qubes-description-quality, qubes-code-quality (guide qubes-gui-daemon.md), qubes-submission-council 2026-12-16T17:27Z

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-manager-PR-488-body (pr-body-edit, QubesOS/qubes-manager#488, closed) | hold | The body passes, but the proof page it links (tracker 62b14d05) has a per-step model table built from the reopen-ask comment's record. That table doesn't list the code reviewers or this body's writers and critic, which the body's disclosure names. Fix: the publisher re-runs models_step.py from this item's record merged with the reopen-ask record, republishes, repoints PROOF_URL in both texts and requeues. | pr-body: 0 FAIL, 1 WARN (S6 on the required one-sentence disclosure; it must stay one sentence), 262 visible words |
| REV-193-MARMAREK-A2-revision-icccm (pr-revision, QubesOS/qubes-gui-daemon#193) | hold | Code, commits and council are ready (tree 04b30a80 answers marmarek's 4946180773). The body's closing sentence names no models, and style-check now FAILs that on a PR (16 Dec rule). Fix: lane REV-193-MARMAREK-A2 rewrites only the disclosure from the r4 proof page's model list, re-runs style-check, and requeues with the same tree and bundle. | pr-body: 1 FAIL (disclosure), 2 WARN (S6 on the restored grounds sentence and on the disclosure); commit-msg 0/0 on both commits; shape vs e8336df4 0 FAIL 1 WARN (size 32: the move marmarek asked for plus a one-call change); shape vs base 0 FAIL 1 WARN (size 62, whole PR) |

## Answers to the WARNs

- #488 S6 disclosure: the standard asks for exactly one sentence, so it isn't split.
- #193 S6 grounds sentence: it is the 'what was shown' ground, restored word for word after the cut, as recorded in icccm-body round-2 RESPONSES.md.
- #193 S6 disclosure: must stay one sentence; it has to be rewritten anyway to name the models.
- #193 shape size WARNs: 32 lines are a pure move into handle_unmap(), which marmarek asked for, plus the XWithdrawWindow() call and its comment. 62 is the whole PR since main, of which 30 lines were judged and posted at 09:17Z.

## Evidence

- Verdicts: JUDGE-QUEUE/verdicts/RESUBMIT-V3-manager-PR-488-body.json, JUDGE-QUEUE/verdicts/REV-193-MARMAREK-A2-revision-icccm.json (written via temp file and rename).
- style-check output: stylecheck-488.txt and stylecheck-193.txt in this folder.
- Live reads at 17:36Z (anonymous API): #488 closed, head 0c8d0eab, last human activity marmarta 2026-12-15T16:12:45Z. #193 open, head e8336df4, last human activity marmarek inline 4946180773, edited 2026-12-16T12:57:34Z.
- Transcripts (aws2 /srv/lanes): RESUBMIT-V3-manager is claude-opus-5-5 only. EXP-U38-FABLE-PATCH is claude-fable-5-2 only. EXP-U38's 10 Gemini turns are empty connection errors. EXP-U38-ver is Gemini 4 Neon and Carbon (verification only). REV-193-MARMAREK-A2: attempt-6 has 173 claude-fable-5-1 messages (the new commits, tests, proof page), attempt-7 is claude-opus-5-5 (body revision, record fix), and the 17:03Z session is claude-fable-5-1 (file restore only, hashes unchanged).

## Model record (this lane)

| Step | Model |
|---|---|
| Reading records and transcripts, style-check runs, live reads, verdicts, this summary | Claude Opus 5.5 (anthropic route only) |

Nothing was posted, pushed, or created under claimed/, held/ or done/. No subagents and no council runs.
