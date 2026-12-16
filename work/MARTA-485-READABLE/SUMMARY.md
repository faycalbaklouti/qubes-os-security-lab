# MARTA-485-READABLE: summary

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality (with references/repos/qubes-manager.md) 2026-12-15T23:41Z. The description skill, the code skill and both AGENTS.md files changed on disk at 23:51Z. I read the changed code skill in full at 00:03Z and the changed parts of the description skill (D1-D6) and AGENTS.md rule 6a at 00:08Z, before the round-3 edit. `council.py` changed at 00:08Z to the user's "Cut-only + reader test" process for prose; round 3 ran under it. There was no context compaction.
guide read: qubes-manager 2026-12-15T23:42Z (description only: no code, commit or branch was edited).

## Result

The description of QubesOS/qubes-manager#485 is rewritten and queued as the pr-body-edit item `JUDGE-QUEUE/items/MARTA-485-READABLE.json`. It answers marmarta's comment of 15 Dec 16:22 UTC ("please do not leave whole dissertations here. rewrite this in a human-readable way, ideally with an actual person."). The title, the commit `1ad8f72` (tree `8c730e3f`) and the code stay as they are. No separate comment is planned: the edited description is the answer.

| | Now on the PR | Queued body |
|---|---|---|
| Size | 17,411 characters | 6,107 characters |
| Above the first fold | about 400 words in six paragraphs, a results table, two screenshots, test narration | four sentences: the symptom and when, the cause in two short sentences, the fix (credited to the issue, which proposes it) |
| Testing | bare visible paragraphs | bold `Testing and verification` fold: six short sentences, the existing screenshot pair (each under the sentence it shows), the proof link |
| Trace folds | four folds of full traces (14,253 characters) | the same four runs as decisive-line excerpts (4,041 characters), copied from the published logs |
| Trailer | `Fixes`, `Written with AI assistance.` | `Fixes`, `Models used:`, `Written with AI assistance.` |

## Files (lab host: /srv/qubes-lab/runs/completion-20261212/MARTA-485-READABLE/)

- `body.md`: the body to post, sha256 `9b53d8d0c9447c5e17f8313414e7add52f75359dacd0457df28003a40224002e`.
- `cut-to-final.diff`: the three corrections made to the round-3 cut text (see Checks).
- `PLAN.md`: options, trade-offs, the maintainers' preference, and the choice.
- `CONTEXT.md`, `RULE-CHANGE.md`: what the critic was given (marmarta's comment, the brief's limits, the commit message, the issue's proposal, the 23:51Z rule change).
- `VERBATIM-CHECK.txt`: the source log of each fold line, and the lines that are not log output.
- `tree-check.txt`: `63ea5bd` (tested, named on the proof page) and `1ad8f72` (PR head) have the same tree `8c730e3f`.
- `style-check.txt`: the final checker output.
- `current-body.md`: the body now on the PR, for comparison.
- Council record: `COUNCIL/MARTA-485-READABLE/round-1` (plan), `round-2` and `round-3` (prose), each with SUMMARY.md, the critique and RESPONSES.md.

## The maintainer's request (C6.3)

marmarta asks for the description to be rewritten in a human-readable way instead of a "dissertation", ideally by a person.
- Asked for: a short, readable description. Done.
- Not asked for: code, commit or title changes, a reply comment, new tests or runs. None were made.
- "ideally with an actual person": this pipeline has no person to write it. The user decided on 15 Dec: "Goal is that marta can read things fine even if you generate them entirely". The body says what the AI did in its `Models used:` line and `Written with AI assistance.`

## Deviation from the brief: the trace folds

The brief says "keep the existing plain trace folds below it unchanged". Two things overrode that:
1. The unchanged folds fail the brief's own check: style-check gave 11 FAILs on them (9 lab qube names `e2e-if3-a/b/c`, and 2 for the label `## KSM at L0: on (nested lab, mem-merge=on)`).
2. At 23:51Z, after this lane started, the user's 15 Dec choice "Decisive lines only" went into both AGENTS.md files (rule 6a) and qubes-description-quality D2.1 item 5 and D2.6: "the folds quote only the few lines that prove the before and after results, and the full commands, logs and outputs stay on the proof page, linked". D2.9 says to regenerate after a rule change, and the round-2 critic blocked on the full folds.

So the four folds are now excerpts. Every quoted line is copied from the published proof logs (a script checked whole-line matches, none missing). The exceptions are listed in `VERBATIM-CHECK.txt`: `...` marks left-out lines; `<qube-a>`..`<qube-d>` stand for the lab qube names (C4.4: "map them to role names in public excerpts"); there are a few `##` section labels; and the `$` lines are the commands from the published `scripts/in-ctr-test.sh`. Left out: setup, hashes, window geometry, core dumps from other days, lab paths, the `if3` release tag of the test RPM, our `ci.sh` and `tee` lines, the `qvm-ls` usage text and pytest source listings. The full logs stay at the proof permalink, which the Testing fold links as "Full logs and all screenshots".

One thing stays as it is: the after screenshot shows the lab's qube list (`l1b-fw`, `j2-pdf` and the test qubes), because the screenshot rules require the real, whole screen. It was already public in the current body.

## Checks

- style-check `--kind pr-body --repo QubesOS/qubes-manager --title "Fix crash when a thread finishes during a message box [bug:mid]"`: 0 failures, 0 warnings (113 visible words, information only).
- INFO `W8 vague_quantifier "several"`: the number isn't known. It is any start or restart of two or more qubes at once, so "several" stays (the round-2 critic agreed).
- Council (one critic per round, GPT 6.3 Astra each time; no refusal and no fallback):
  - round 1, plan: 3 blocking points (screenshots, commit identity, folds), all answered in round-1/RESPONSES.md;
  - round 2, prose: 2 blocking points (internal identifiers in the folds and "Decisive lines only", the `f2bb5a4` sentence), both answered in round-2/RESPONSES.md;
  - round 3, prose (the new cut pass and reader test): 6 cuts; the reader restated what breaks, for whom, the change and why; RESULT: clean, 0 open reader points. I took the cut text with three corrections where a cut broke a D6 rule: main clause first in sentence 1 (S1/T1), "virtual machine" instead of "a Qubes OS 4.3.2 VM" (W9), and an "and" for a comma splice (S6). Each correction uses the cut's own words, adds back nothing a cut removed, and is listed in round-3/RESPONSES.md and `cut-to-final.diff`. If the judge wants the round-3 artifact byte for byte, `round-3/cut-body.md` passes style-check too (0 failures, 0 warnings), but breaks those three D0 rules.

## Facts checked in this lane

- Live PR (anonymous API, 2026-12-15T23:45Z and again 2026-12-16T00:20Z): head `1ad8f72cc02a13fc0f5e40ba0338208c9dccc01c`, state open, 2 issue comments (Codecov, marmarta 16:22 UTC), 0 review comments, body 17,411 characters, matching the 22:47Z snapshot.
- Issue QubesOS/qubes-issues#10996 (anonymous API): its Additional information proposes this exact change in both `qube_manager.py` and `settings.py`, and a commenter offered the same approach on 22 Sep. So the body says "as the issue proposes".
- Trees: `63ea5bd2bb8a` and `1ad8f72cc02a` both have tree `8c730e3f8af4bee4dfa0c0834a099cf25fc90270` (bundles fetched into a shared clone on the lab host). The proof page records `f2bb5a4` as the same tree with an earlier subject.
- The screenshot and proof URLs answer 200 to an anonymous request (PNGs of 61,395 and 120,396 bytes; proof README HTML). I viewed both images.
- Every claim in the Testing fold is on the proof page: virtual machine, scripted input, memory setting, stock 4.3.25-1 result, fixed result, the three regression checks, the libxl and Settings caveats.

## Model record (from the transcripts and records)

| Step | Model |
|---|---|
| Finding | none: a person reported it (QubesOS/qubes-issues#10996) |
| Patch and verification (lane IF3, 12-13 Dec) | Claude Opus 5.5 (attribution record RESUBMIT-ATTRIB, item QubesOS/qubes-manager#485) |
| Review | Claude Opus 5.5 (judge JQ-IF3, 13 Dec); shape review of tree 8c730e3f on 15 Dec by GPT 6.3 Astra and Gemini 4 Neon, with Claude Opus 5.5 as an extra read |
| This lane: fact list, plan, text, fold excerpts, responses, checks | Claude Opus 5.5. Every assistant message in `out.jsonl` is `anthropic/claude-opus-5-5` and no refusal fallback answered (the writer gate fell back from Fable 5.2 at start) |
| Text review (this council, rounds 1-3) | GPT 6.3 Astra (council.py recorded the model it actually ran on) |

Line in the body: `Models used: patch, verification and text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text review by GPT 6.3 Astra.` This is the older form. D2.1 keeps it accepted for items written before 15 Dec, and the brief asks for it. The new one-sentence form would need a per-step model list on the proof page, which the published page doesn't have.

## For the judge and the orchestrator

- The held `RESUBMIT-CODE-manager-w2-485` stays held. This item replaces its body part (that item was a pr-keep whose body was still to be written from its FACTS.md).
- Re-read the live PR before posting: marmarta may have written again since 2026-12-16T00:20Z.
- Follow-up outside this lane: qubes-code-quality C4.7 (user, 15 Dec: "maybe always add tests in separate commit(s)") is not met by this PR's single commit, which holds both the fix and its tests. The brief keeps the commit as it is, so nothing was changed here.
- Nothing was posted, pushed or mailed, and nothing went to Matrix.
