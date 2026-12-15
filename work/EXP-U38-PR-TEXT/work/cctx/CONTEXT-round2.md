# Context for the critics, round 2: the PR title and body as they would be posted

Author of the title and body: anthropic/claude-fable-5-1 (Fable 5.2 access is constrained, so the orchestrator's writer gate moved this lane to Fable 5.1 on 15 Dec; the plan of round 1 was written by Fable 5.2). The code is not part of this council: commit `f0808070d18cef6d120f7eaa37c4485c6793fd12`, tree `d9ac6b060d33fa877824d5f762662afb4c1da910`, written in another lane, passed four council rounds there (the last a shape round on this tree) and must not change. Only the PR title (`title.txt`) and body (`body.md`) are judged here, exactly as they would be posted.

## Files next to this note

| File | What it is |
|---|---|
| `patch-as-shipped.patch` | The commit with its message. A text that contradicts it is wrong. |
| `proof-README-as-published.md` | The proof page the body links, byte for byte as published at tracker commit `8362b48d`. Every number and observed result in the body must be on this page or in the folds. |
| `proof-traces-as-published.md` | The trace page of the same proof folder. The body's folds are its ten blocks plus `logs/live/pixel-diff.txt`, with plain-word summaries, a raw-log permalink in each, and the CI job summaries linking their log folders instead of "Made from the logs in this folder". The verbatim log lines are unchanged. |
| `facts-for-pr-text.md` | The patch lane's list of facts the text should state. Its "lane" and "judge" are internal words that must not reach the body. |
| `RESPONSES-round-1.md` | The author's answer to every point of round 1 and the choice after it. |

## What round 1 decided (details in RESPONSES-round-1.md)

Title: the commit subject plus the tag. Body: one grounds paragraph without a label (attacker by role, each role with the input it controls, the boundary, the default-install precondition, the user action, what was reproduced on which system, the no-code-execution limit), then cause and fix in behaviour terms (six places escaped, the failed template operation keeps plain text and appends its red line, the fetch-failure box no longer relies on the format guess), then verification (the rebuilt 4.3.25-1 package and why, three runs, the regression result stated by what was compared, the unit tests, the one untested item, one clause on `release4.3`, the #451 overlap, the proof link), then the two separate whole-screen captures from the `raw/8362b48d.../` permalink with one caption line each, then eleven folds, then `Models used:` and `Written with AI assistance.`

## Checks made on the artifacts (15 Dec 2026)

| Check | Result |
|---|---|
| `style-check --kind pr-body --repo QubesOS/qubes-manager --title "..." body.md` | 0 failures, 1 warning: the `Models used:` line is longer than 35 words, which its mandated form causes |
| Body size | 62,114 characters, under GitHub's 65,536 |
| The two embedded captures | `screenshots/arm1-stock/template-4-svg-in-description.png` and `screenshots/arm2-patched/template-4-svg-in-description.png` at `8362b48d`: 1280x800 whole-screen captures, looked at again today; the `raw/` URLs redirect to media.githubusercontent.com and answer 200 `image/png` (88,520 and 93,453 bytes), sha256 equal to the published files |
| Every raw-log link in the folds | `blob/8362b48d.../logs/...` paths exist in the published folder (file list checked) |
| "size figures and the backup file name" | Checked against the captures: the backup summary differs in `19.4 MiB` against `22.4 MiB`, the restore result in `19.4 MiB` against `22.5 MiB`; the restore source page differs in the backup file name, which carries a timestamp |
| Duplicates | GitHub search in QubesOS/qubes-manager (escape, rich text, plain text, html; all states, sorted by update, 15 Dec 10:xx UTC): nothing newer than our own #486 of 13 Dec on other subjects; the snapshot of our open items and the tracker's submissions list have no item on this bug |
| Models, from the transcripts | Finding: Claude Opus 5.5 (ten fallback calls to Gemini 4 Neon ended in errors and produced nothing). Verification: Gemini 4 Neon and Gemini 4 Carbon. Patch: Claude Fable 5.2. Patch council rounds 1 to 4: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5. This council, round 1: GPT 6.3 Astra, Gemini 4 Neon (part of its session answered by Gemini 4 Carbon), Gemini 4 Carbon as the spare, Claude Opus 5.5 returned an empty file. Text: the plan by Claude Fable 5.2, the body by Claude Fable 5.1. The line will be checked again against the last round before the item is queued |

## Standing rules the text has to meet (they are not options)

1. The first paragraph says who the attacker is and what they control, which boundary they cross, the precondition and how common it is, and what was shown, on what.
2. Nothing beyond what was shown: dom0 decoded a qube's image, and one crash. Code execution in dom0 was not attempted and the text must not suggest it.
3. A GUI change carries one real, whole-screen before and after pair.
4. The traces of the before run, the after run, the regression check and the tests are folded in the body; the proof link comes in addition. (The user's rule; the repository's own PRs use no folds.)
5. The last lines are `Models used: ...` and then `Written with AI assistance.`, and the model line names every model of every step, fallbacks included.
6. No lab names, no internal words, no model names outside the model line.
7. Visible length is reference information, not a gate; a sentence goes only if it has no reason to be there.
