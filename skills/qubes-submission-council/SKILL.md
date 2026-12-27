---
name: qubes-submission-council
description: "Use before anything we produce is sent to another project: a patch or commit, a pull request or its revision, an issue, a comment or review reply, a mailing-list mail. Defines the mandatory process (user rule, 14 Dec 2026) - plan first, critique of every decision, style choice and trade-off by one model from another family, the option the repository's maintainers would prefer, revise for at most three rounds - and the record a judge checks before posting. Use with qubes-code-quality and qubes-description-quality, which define what good looks like."
---

# Submission council

The user's rule (14 Dec 2026): "for all generated code/prose to be sent out, probably its better to have strict back and forth between multiple models, plan before writing, and critic all decisions, style, tradeoffs etc. and choose best option according to qubes os maintainers preference before submitting".

This skill is the process. `qubes-code-quality` and `qubes-description-quality` (with the repository's own guide under the code skill's `references/repos/`) say what good code and text look like; the council checks a draft against them with models other than its author.

## Who writes

- Code (patches, commits and every prototype of a fix): Claude only, from the first version on: Fable 5.2, Fable 5.1 or Opus 5.5 (user, 14 and 16 Dec: "it's likely preferable opus 5.5 or fable 5.2 always writes the initial code in the chain", "fable 5.1 too its ok"). Gemini 4 Neon/Carbon and GPT 6.3 Astra/6.2 Sol review, test and analyse, and write no fix code.
- Prose (PR descriptions, issues, replies, mails): Claude Fable 5.2, the winner of the blind comparison PROSE-AB-20261214 (12 votes to 2 against Opus 5.5, fewer factual errors); Claude Opus 5.5 when Fable declines; never Gemini. Texts are written in remote writer lanes and posted by judges, who don't write.
- One critic per round, always from a model family other than the author's (the tool picks it: GPT 6.3 Astra first, Gemini 4 Neon or Carbon when a critic fails or refuses). At most three rounds: if round 3 still has blocking points, stop and hold the item for the orchestrator with those points in SUMMARY.md and STATUS; `council.py` refuses rounds above 4. (User, 15 Dec: "tone down the multi model verification abit, right now it's using too many models and back and forths".)

## The steps

1. Plan before writing. In the item's folder write `PLAN.md`: the problem in two sentences; two or three real options (for code: where the change belongs, which existing helper it reuses, what it leaves out; for text: what the reader needs first, what goes visible, folded or linked); the trade-offs of each; and which option this repository's maintainers would prefer, with evidence from the repository's guide, a maintainer comment or a merged PR. Keep it under about 60 lines.
2. Council on the plan: `python3 /srv/lanes/council.py --item <ID> --round 1 --kind plan --repo <owner/name> --author <model> PLAN.md` (on aws2; artifacts on the lab host are given as `aws:/path`). It writes the prompt, each critic's answer and `SUMMARY.md` under `/srv/lanes/council/<ID>/round-1/` and copies them to the lab host's `COUNCIL/<ID>/`.
3. Decide. In `round-1/RESPONSES.md` answer every point of every critic: accepted, with the change, or rejected, with the reason and its evidence. Pick the option; where critics disagree, the evidence of maintainers' preference decides, not the vote count. Record the choice at the end of `PLAN.md`.
4. Write the code or text as decided.
5. Council on the result: the next round with `--kind patch`, `prose`, `reply` or `mail` and the files (a patch's diff and commit message; a text exactly as it would be posted). Answer every point in that round's `RESPONSES.md` with one of four outcomes: fixed in the code that owns the state (no new branch); fixed with a new branch, only when the failure was reproduced on the built package; out of scope, recorded as its own tracker item and never folded in; or rejected, with the reason and its evidence. Record `git diff --shortstat` before and after each round; a diff that grew needs a reason. Revise and run the next round. Stop when `RESULT: clean`, at most three rounds in all. If blocking points are still open after round three, don't run another round: hold the item for the orchestrator with the open points in SUMMARY.md and STATUS (`council.py` refuses rounds above 3).
5a. For a patch, the last round is `--kind shape` on the exact tree that will ship, by another model family than the one that wrote the code: the critics may only remove, and answer the five questions (the smallest change, the owner of the state and every place that duplicates it, existing helpers, what to delete, changes beyond the bug). Record `git rev-parse HEAD^{tree}` in the round folder; any later edit needs a new shape round. A critic's own diff is new code: it goes back to the implementation lane.
5b. Every change gets that review, code above all (user, 17 Dec: "you should always review with at least another model of another family + corrections and re-review if necessary", "Talking about code specially"). That covers a revision after a maintainer's review, a rebase, a hold fix, an adapted test, the code change a reply reports, and a one-clause edit to a text after its last round. Each is reviewed by a model of another family than its writer; the writer fixes what the review finds, and the review runs again on the fixed version until it passes. The orchestrator can't accept such an edit by decision alone. The only exception is a mechanical fill of a link placeholder that a judge checks by hash.
5c. The disclosure names that review for every change it reports, code first: who wrote it and which model of another family reviewed it (for example `patch by Claude Fable 5.1, reviewed by GPT 6.3 Astra`). A disclosure that names who wrote a change and only who trimmed the text reads as if nobody reviewed the change, so `style-check` fails it.
6. Mechanical checks last: the skills' final checks (code C8, text D6) and, `~/.omo/agent/skills/qubes-description-quality/tools/style-check`.

`RESULT: incomplete` (fewer than two valid critiques, for example after refusals) is never enough: run the round again or with `--context` that frames it as a code-correctness or writing review.

## What a judge checks before posting

- `PLAN.md` exists with options, trade-offs and the maintainers' preference with evidence.
- Every round's `SUMMARY.md` and `RESPONSES.md` exist; the last round says `RESULT: clean`; no point was left unanswered.
- The posted text and code are exactly the last round's artifacts (byte for byte, apart from the judge's own fixes, which then go through one more round).
- The judge's record lists who wrote (models) and who critiqued (models and rounds).
- Every change since the last round, including a hold fix or a one-clause edit, has its own review by another family, and the disclosure names the reviewer of each change it reports.
A judge that finds any of these missing holds the item and says what is missing.

## Small items

A short reply goes through the same steps, kept short: a plan of a few lines, one council round on the plan if the reply decides something (for example whether to argue, concede or ask), and one on the text. Nothing is too small to skip the council.
