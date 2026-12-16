# RESUBMIT-V3-desktop-linux-common: summary

Lane model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5; Fable 5.2 access is constrained, and the writer gate started this lane on Opus 5.5).
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T02:33Z.
guide read: qubes-desktop-linux-common 2026-12-16T02:33Z. No context compaction happened in this lane.

| PR | keep or rewrite | commits | diff vs main, before -> after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#83](https://github.com/QubesOS/qubes-desktop-linux-common/pull/83) `[perf:mid]` | rewrite (`pr-revision`) | 1 -> 2: fix 41cf98f6 (tree 3718339e), then test 1eccab29 (tree cb8f6bb3) | 2 files, +114 -6 (19 non-test lines) -> 2 files, +21 (3 non-test lines) | repo CI job: main 22 OK; fix commit 22 OK; both 23 OK; fix reverted FAILED (new test); pylint 10.00/10 each | proof-for-publish/QubesOS__qubes-desktop-linux-common__83-revision (bare-metal e2e of 15 Dec reused, plus this lane's CI logs) | JUDGE-QUEUE/items/RESUBMIT-V3-desktop-linux-common-PR-83.json |

## PR #83

- State read on 16 Dec: open, head 9428ee94, base main 992d022c (unchanged), no review or human comment. So no reply is owed and there's no reply_file.
- Duplicate check: docs/submissions.md lists #83 as ours; there's no other open PR or queue item for this change. The 15 Dec rework (RESUBMIT-CODE-desktop-linux-common-w2) was never queued.
- Decision (PR-83/DECISION.md): one early return in `update_appmenus()`, which owns the "ask the GUI qube" decision, instead of a helper plus five guarded handlers. One test sits in `TC_00_Appmenus` with `TestVM`. The fix and the test are separate commits.
- Reuse: w2's code was not reused, because its transcript is missing. This lane wrote it again and got the same code. w2's bare-metal run 2 (perf3bm, KSM off, main / revision / main again plus the normal-use checks) tested tree 5b0d4294. The shipped tree differs from it only in the test assertion `assert_awaited_once_with`, and the runtime file is byte-identical, so that run was reused and not redone.
- Council: plan rounds 1-2 of 15 Dec (COUNCIL/RESUBMIT-CODE-dlc-w2-83, round 2 clean) cover the same plan. This lane's rounds: 1 patch clean (5 non-blocking points applied: commit wording, assertion), 2 shape `ship` on tree cb8f6bb3 (TREE recorded), 3 prose clean. After the shape round only commit 1's message changed (a false clause dropped), and the trees stayed the same.
- Body: prose_writer.py (claude-opus-5-5, second try with `--thinking medium`; the first timed out after 1800 s with no text), then the cut from round 3. I restored two facts that the cut removed and added the disclosure sentence. No `Fixes`/`Related` line, because there's no issue.
- `git merge-tree` with #81: clean, while the old head conflicted. With release4.3: clean (not built or tested there).

## style-check

| text | result | WARN answered |
|---|---|---|
| branch (`--kind shape`) | 0 FAIL, 0 WARN, tree cb8f6bb3 | - |
| commit 1, commit 2 (`--kind commit-msg`) | 0 FAIL, 0 WARN each | - |
| body.md (`--kind pr-body`) | 0 FAIL, 2 WARN | W11 on the `default-menu-items` sentence: the option and feature names are what a maintainer greps for, and there's no shorter plain-word form. S6 on the disclosure sentence: its form is fixed by the user's rule, and splitting it would break the one-sentence format. |
| proof README (`--kind issue`) | 0 FAIL, 5 WARN | `models-line`: the per-step model list is required on the proof page, and this is the proof page. W11 x3: CI commands, package names and the test file are what readers need to reproduce. S6 on the model line: each step is its own sentence, and the line is long only because it lists every step. |
| proof folder file names | `git check-ignore`: only the `!proofs/**/*.log` allow rule matches, nothing ignored | - |

## Models

| step | model |
|---|---|
| finding and first version of #83 (8-10 Dec) | an earlier lane, not in this lane's records |
| end-to-end runs (15 Dec, perf3bm) | Claude Opus 5.5 per w2 NOTES.md (transcript not found) |
| plan critique (15 Dec) | GPT 6.3 Astra; Gemini 4 Neon and Gemini 4 Carbon (round 2) |
| code, tests, commit messages, CI runs, DECISION/PLAN/FACTS, proof README | Claude Opus 5.5 (this lane) |
| patch, shape and prose critique | GPT 6.3 Astra |
| PR body draft | claude-opus-5-5 (prose_writer.py, MODEL.txt) |
| cut | GPT 6.3 Astra; facts restored by Claude Opus 5.5 |

## Notes

- No VMs or qubes started by this lane; no GitHub, mail or Matrix action.
- Tracker note already exists for the shadowed `property-set:provides_network` handler (w2 TRACKER-NOTE-provides-network-handler.md).
- The comment-checker hook flagged comments in `e2e/scripts/lib.sh` of the proof folder. These are w2's original comments in a published script, copied verbatim, so I kept them.
