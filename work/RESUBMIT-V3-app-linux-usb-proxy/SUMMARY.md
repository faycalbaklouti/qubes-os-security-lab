# SUMMARY: RESUBMIT-V3-app-linux-usb-proxy (resume of 16 Dec ~18:40 UTC: ben answered, #65 continues)

ben-grande said on QubesOS/qubes-app-linux-usb-proxy#65 (review 6376499969, 17:20 UTC) that it is fine to reopen and continue, and on qubes-core-admin#855 (18:31 UTC) that the cache events are to be taken from #65. The orchestrator reopened #65 and held our earlier comment (its question was answered). This run queued the revision that brings the cache back with the two fixes, and a new comment without the question.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#65](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65) `[bug:mid]` (reopened) | rewrite: restore ben's cache with two fixes | 76f979f (fbe494a unchanged, author Ben Grande), d6a5723 backend fix, 55f67c5 rollback fix, 59d32b4 tests | old head a6c13960 vs 4591e95: 2 files, +40 -2 (code main no longer has); new head vs main 9d4e53d: 2 files, +75 -16, tree 30078581 | TC_30: 3 new tests fail on 4591e95, 18/18 on head, each commit 15/15 on its own, rollback-revert and backend-revert arms fail their tests; mypy clean on 9d4e53d and head; bare-metal Qubes 4.3.2 (perf3bm): cache-only fails, head works like stock in all four cases | proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__65-cache-review/ (gained mypy.log and two README sentences since tracker 75eac08e) | JUDGE-QUEUE/items/RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont.json (pr-revision, priority maintainer); -PR-65-ben-comment-2.json (comment, priority maintainer, depends_on -PR-65-cont); -PR-65-ben-inline.json (reply, queued earlier) |

New title: `q-dev: list attachments from the cache again [bug:mid]` (old: `ext: pass backend VM to Port in on_device_list_attached [bug:mid]`). Item id is -PR-65-cont because -PR-65 is the done close-with-comment item.

## Councils (every round has RESPONSES.md; records in COUNCIL/ on the lab host and /srv/lanes/council/ on aws2)
- Shape on the code: -PR-65-cont round 1 shrink (1 point, fixed), round 2 ship on tree 30078581ca317da59eab9275ae63d926fcf9a918 (earlier run, unchanged tree).
- Plan on code and text: -PR-65-cont-plan round 1 blocking (case D in folds, per-step model record, mypy), round 2 blocking (4 body points), round 3 clean. One round-3 suggestion not taken: the sentence "This restores fbe494a ... with two fixes" stays, since the PR's first commit is ben's reverted commit.
- Prose on body and title: -PR-65-cont-body round 1 clean (then revised for plan round 2), round 2 clean; final body.md and title.txt are its cut files byte for byte.
- Comment: -PR-65-ben-comment-2 round 1 clean (7 cuts, taken byte for byte).
- Critic in every round of this run: GPT 6.3 Astra.

## style-check
- body.md (--kind pr-body, with the title): 0 failures, 1 warning, "lead: the first sentence names code". The first word is the failing command `qvm-usb detach`, which is the symptom; kept.
- comment-2.final.md (--kind comment and --kind reply): 0 failures, 0 warnings.
- Proof README (--kind issue): 0 failures, 0 warnings. Commit messages and branch: 0/0 (earlier run, tree unchanged).
- mypy.log passes `git check-ignore` in the tracker (matched only by the `!proofs/**/*.log` allow rule).

## Models, per step (from this lane's transcripts and the council records)
- Finding: frontend in the listed Port: unknown (RESUBMIT-ATTRIB); the two failure-path problems: Claude Opus 5.5 (this lane).
- Code: commit 1 is ben-grande's fbe494a, unchanged; the two fixes and the tests: Claude Opus 5.5 (attempt-2/out.jsonl, every assistant message claude-opus-5-5). None of the old Gemini-written head a6c13960 ships.
- Verification (unit arms, mypy, end-to-end runs on perf3bm): Claude Opus 5.5.
- Texts: body and comment drafted by Claude Fable 5.1 through prose_writer.py (WRITER-OUT model=claude-fable-5-1); revisions, folds, title and disclosure sentences by Claude Opus 5.5; cut-only edits by GPT 6.3 Astra.
- Reviews: GPT 6.3 Astra (shape 1-2, plan 1-3, prose 1-2, reply 1).
- Kind judgement: [bug:mid] kept; re-checked by Claude Opus 5.5 and GPT 6.3 Astra (plan round 1).
- This run's session: Claude Opus 5.5 throughout (out.jsonl).

## For the orchestrator
- Order: -PR-65-ben-inline, then -PR-65-cont (force-push with lease against a6c13960, new title and body; push.md), then -PR-65-ben-comment-2.
- The publisher must republish the proof folder (new mypy.log, README sentences) and replace PROOF_URL in body.md and comment-2.final.md with that permalink.
- Hold -PR-65-cont if main moved from 9d4e53d or someone asked for something else on #65 after 17:20 UTC (push.md).
- No VM or throwaway qube was started in this run; perf3bm was left clean by the earlier run (stock package, rpm -V clean, lock released).

## Rebuild after the signing refusal (16 Dec ~19:40 UTC)

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #65 | rewrite (cache restored with two fixes), first commit now `git revert 9d4e53d` by us | 8104741 reapply fbe494a, bdab1e7 backend fix, dfdb090 rollback fix, 1beca7a tests | vs main 9d4e53d: 2 files, +75 -16 (unchanged); tree 30078581 unchanged | TC_30 per commit 15/15/15/18 (same trees), mypy clean | perf3bm runs unchanged (same trees); proof folder updated, needs republish | items/RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont.json (pr-revision, priority maintainer; held file from the refusal left for the orchestrator) |

Style-check WARN answered: pr-body lead names `qvm-usb detach`: the symptom is the command a maintainer types, kept since prose round 1.
Models for this step: revert commit, message, body edits, proof README edits: Claude Opus 5.5 (this lane); prose round 3 cuts and reader: GPT 6.3 Astra.
