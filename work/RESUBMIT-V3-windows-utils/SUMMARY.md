# RESUBMIT-V3-windows-utils: summary (16 Dec 2026)

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-windows-utils#11](https://github.com/QubesOS/qubes-windows-utils/pull/11) `[bug:low]` | keep the code; two comments cut by the shape round; new commit message and body | 1 -> 1 (`69793a08` -> `03109e5b`, tree `be4cfa3e`) | 2 files +46 -0 -> 2 files +45 -0 | no unit tests in the repository (CI builds only), so no test commit; compiled code equals the tree `c57ef1d9` built with the EWDK and tested live on 12 Dec | 12 Dec record `proofs/QubesOS__qubes-windows-utils__11` (still holds) + `proof-for-publish/QubesOS__qubes-windows-utils__11-rev/` | `JUDGE-QUEUE/items/RESUBMIT-V3-windows-utils-PR-11.json` (pr-revision) |

## What the judge needs to know

- The tree pushed must be `be4cfa3e9de9c152a488d4cac3e42769c505ed0a` (shape round 3, `ship`, `COUNCIL/RESUBMIT-V3-windows-utils-PR-11/round-3/TREE.txt`).
- QubesOS/qubes-core-agent-windows#19's push steps check that #11 is "still open at 69793a08 or merged". After this push #11's head changes but its code doesn't (two comments only), so that check must compare trees. Push #11 first or together with #19.
- Proof folder to publish: `proof-for-publish/QubesOS__qubes-windows-utils__11-rev/` (README.md only; `git check-ignore` prints nothing for it). Its permalink goes where `PR-11/body.md` says PROOF_URL.
- Duplicate check: no other queue, held or done record for this PR; the only other open PR in the repository (#9, Person810, `src/exec.c`) doesn't overlap.

## style-check

- commit-msg: 0 failures, WARN prefix: `pipe-server:` isn't in the checker's prefix list, but the repository guide (section 5) lists `pipe-server:` among the prefixes of the last 200 commits.
- shape (`--git`): 0 failures. WARN size 45: the declaration with its comment, the accessor in the file's idiom, the capture, the field and the release; nothing can go (DECISION.md). WARN prod-copy header/source: declaration and definition of the same function. WARN prod-copy 861-866/822 and both same-stmt warnings: the file's per-client accessor pattern, shared with `QpsSetClientData()` and `QpsGetClientData()`; a helper for it would be new machinery.
- pr-body: 0 failures. WARN lead names code: the first sentence names the pipe the reader knows (`qrexec_trigger`), which is what this repository's maintainers would recognise. WARN T6 "This PR alone changes no behaviour": kept, the reviewer needs to know the library change alone is inert. WARN S6 on the disclosure sentence: it is the required single sentence.
- proof README (`--kind issue`): 0 failures. WARN models-line and S6 on the one-line `Models used:` list, which the checker requires as a single line on the proof page.

## Model record (from this lane's transcript and the attribution records)

| Step | Model |
|---|---|
| Finding (lane S7, 4 Dec) | Claude Opus 5.5 |
| Patch: 30 of 31 added lines (lane S7, 4 Dec) | Claude Opus 5.5 |
| Token access mask `TOKEN_QUERY \| TOKEN_IMPERSONATE` | proposed by Gemini 4 Carbon (4 Dec review); decided again by Claude Opus 5.5 in this lane against the caller's needs |
| EWDK build and end-to-end test (lane L7b, 12 Dec) | Claude Opus 5.5 |
| Decision, plan, two comment cuts, commit message, FACTS, push notes, proof README (this lane) | Claude Opus 5.5 (every assistant message; Fable unavailable at start, `family.note`) |
| PR body (prose_writer.py) | Claude Opus 5.5 (`MODEL.txt`: claude-opus-5-5) |
| Plan round, shape rounds 2 and 3, prose cut round | GPT 6.3 Astra |
| Disclosure sentence | this lane (Claude Opus 5.5) |

No subagents. No VM or qube was started by this lane.


## Hold round 1 answer (16 Dec)

The pre-judge held PR-11 because shape round 3 (ship, tree be4cfa3e) had no RESPONSES.md. It is now at COUNCIL/RESUBMIT-V3-windows-utils-PR-11/round-3/RESPONSES.md, with a copy at PR-11/round-3-RESPONSES.md. All five points are non-blocking and agreed or kept as intended. No code, commit or text changed: tree be4cfa3e, head 03109e5b, 2 files and 45 insertions against 4bc6bebc. The item notes now say to push this together with QubesOS/qubes-core-agent-windows#19, whose check must compare tree be4cfa3e instead of head 69793a08. This lane didn't edit the #19 item. Model for this step: Claude Opus 5.5.
