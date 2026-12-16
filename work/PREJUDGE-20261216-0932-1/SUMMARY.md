# PREJUDGE-20261216-0932-1

Six rework items judged independently: four post, two hold. Skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council (16 Dec, about 09:35 UTC). Final read of every PR: 09:44 to 09:48 UTC. No comment, review or inline comment by any person other than us on any of the six. Every head is unchanged. The verdicts are in JUDGE-QUEUE/verdicts/<id>.json.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-Whonix-qubes-whonix-PR-11 | hold | Code round 3 ended blocking with "hold the item for the orchestrator". The lane then ran the shape round as round 1 of a new ID (-PR-11-shape), and no ORCHESTRATOR-DECISIONS.md line grants it. Fix needs no lane work: the orchestrator adds a line granting that shape round on tree 6efcc31f, then a pre-judge re-checks. Everything else passes. | body 0 FAIL 0 WARN; commit-msg 0/0; shape 0 FAIL, WARN size 42 lines (the opener and its checks are the smallest owner fix) |
| RESUBMIT-V3-app-linux-pdf-converter-PR-67 | post | Tree 3d0ea89 is round 5's ship tree, and GRANT-ROUND-4 and GRANT-ROUND-5 cover the extra rounds. The body is body round 1's cut text plus one whitespace fix. | body 0/0; commit-msg fix 0 FAIL, WARN prefix 'client:' (a checker data gap: 'client:' is the repository's most frequent prefix, 34 commits); tests 0/0; shape 0/0 |
| RESUBMIT-V3-core-admin-5-PR-1011 | post | Tree 1639582a (fix, then tests) was shape-reviewed. The body is round 3's cut text, changed only by the proof-link repoint, which answers the 08:19Z hold. | body 0/0; commit-msg 0/0 x2; shape 0/0 |
| RESUBMIT-V3-core-qrexec-PR-256 | hold | The ASan hold is answered (tracker 0f1c6ba9 has per-commit ASan). But sentence 1 names the variable `policy_pending` (D2.1, D6 row 3), and the Fixes lines sit above the folds (D2.1 step 6). Lane RESUBMIT-V3-core-qrexec should redo sentence 1, move the Fixes lines and run body round 2, keeping tree 561e65a3. | body 0 FAIL, WARN S6 on the '128 + signal' sentence and S6 on the disclosure (must stay one sentence); commit-msg 0/0 x4; shape 0 FAIL, WARN old-tests (4 fixture lines become optional stderr arguments) |
| RESUBMIT-V3-gui-daemon-2-PR-201 | post | Tree ad887d7d is the shape ship tree, and it differs from the tested head deb2196a only in three comments (git diff checked). The body is the round 1 cut text with the release moved to the end of sentence 1. | body 0 FAIL, WARN S6 on the disclosure (must stay one sentence); commit-msg 0/0 x2; shape 0 FAIL, WARN size 34 lines (commit 2 rewrites the search loop in place; the shape round found nothing to remove) |
| RESUBMIT-V3-gui-daemon-PR-190-revision | post | The screenshot-placeholder hold is answered by permalinks at e6bda377 (orchestrator 07:18Z), and body_sha256 matches. Tree c1befca7 is the shape ship tree. | body 0/0; commit-msg 0 FAIL, WARN prefix 'gui-common:' (names the file's directory and is the PR's existing title; the file's earlier commits used 'double-buffer:'); shape 0/0 |

Saved style-check output is in style-check/<id>.txt in this lane dir.

## Notes for the orchestrator

- The body files changed at 09:28 to 09:32 UTC, after the items recorded their hashes in proof_placeholders_replaced. In each case the only change is the pipeline's proof-link repoint, checked by diff against the last council cut. The verdicts carry the body_sha256 I read.
- Whonix #11: the Whonix PR template's legal checkbox is not in the body. The lane left that to the user.
- core-admin #1011: the lane's note about six sentences in the Testing fold cites no rule I could find, so I didn't count it as a fail.

## Models used, from this session's records

| Step | Model |
|---|---|
| all judging, checks, verdicts, this file | Claude Opus 5.5 (anthropic/claude-opus-5-5); partway through, the retry engine moved the session to ai-gateway-anthropic/claude-opus-5-5, the same Claude model on another route. No other model family answered. |

No subagent and no council round was run; no item, body, bundle or claim dir was touched.
