# RESUBMIT-V3-Gizooyx-qubes-os-helper: summary

Lane on aws2, 16 Dec 2026 00:39-01:56 UTC. Writer: Claude Opus 5.5 (the writer gate moved the lane off Fable 5.2, whose access is constrained). Every step this lane did ran on Claude Opus 5.5: 145 assistant messages in its transcript, all `claude-opus-5-5`, no refusal fallback.

| PR | Keep or rewrite | Commits | Diff against main, before and after | Tests | Proof | Queue item |
|---|---|---|---|---|---|---|
| [Gizooyx/qubes-os-helper#2](https://github.com/Gizooyx/qubes-os-helper/pull/2) `[sec:high]` | rewrite (adopts and revises the 15 Dec Opus 5.5 rewrite; the current head's code is by Gemini 4 Carbon) | `9b70bae` "Copy only the requested folder or formula from a qube" (core.py, one line of the Salt tab), then `704a5c7` "Test what a qube's archive can add to dom0" (tests only); tree `d4677e2d1546220b235631e313ba10b034bcf2d6`, unsigned | before (head ddc2c72): 1 file, +8/-4; after: 3 files, +74/-8 (29 non-test lines changed, 15 of them code; tests +53) | pytest: main 119 passed, fix commit 119, tests commit 123; the 4 new tests fail on main and with the fix reverted; each partial revert fails only its own test; live run on bare-metal Qubes OS 4.3.2 for main, the revision and the revert, 01:31 UTC: every crafted case through on main and the revert, all blocked by the revision, regressions matched | `proof-for-publish/Gizooyx__qubes-os-helper__2-r2/` (README by Claude Opus 5.5; to be published as `proofs/Gizooyx__qubes-os-helper__2-r2/`; PROOF_URL in body.md) | `JUDGE-QUEUE/items/RESUBMIT-V3-Gizooyx-qubes-os-helper-2.json` (kind `pr-revision`, no reply_file: nobody asked for the change) |

## Decision (PR-2/DECISION.md)

Keeping ddc2c72 isn't allowed: Gemini 4 Carbon wrote its code (RESUBMIT-ATTRIB), it adds flags and guards the bug doesn't need, and it has no test. The revision changes only the two functions both tabs call. The script extracts only the requested name, taken literally (`--`, `--no-unquote`). It collects the member types before checking them, so a failing tar stops the script. It accepts only plain files and folders. The qube's formula list keeps only plain names, through `detect_formulas(..., untrusted=True)`, which `_run_detect()` passes, and the local list is unchanged. The tests are in their own commit, in the existing test classes. No maintainer has commented, and nobody is owed a reply.

## Councils

| Item | Round | Kind | Critic (actual model) | Result | What changed |
|---|---|---|---|---|---|
| `RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2` | 1 | plan | GPT 6.3 Astra | 3 blocking | fail-closed type check (accepted, same lines); owner/permission flags (rejected with dom0-facts.out); remote-only filter (rejected, then reversed in round 2) |
| same | 2 | patch | GPT 6.3 Astra | 1 blocking | qube-only formula filter, a new branch after reproducing the hidden local `_foo` (local-list-check.out); commit messages rewritten |
| same | 3 | shape | GPT 6.3 Astra | clean, ship, tree d4677e2d | none |
| `RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2-body` | 1 | prose | GPT 6.3 Astra (cut, reader) | clean | 19 cuts |
| same | 2 | prose | GPT 6.3 Astra (cut, reader) | clean | 8 cuts; "I showed this" restored |
| same | 3 | prose | GPT 6.3 Astra (cut, reader) | clean | 15 cuts; "I showed this" restored again, "disposable" undone, one skimmed bullet deleted |

Every point is answered in the round's RESPONSES.md (aws2 `/srv/lanes/council/`, copies in the lab host's `COUNCIL/`). `git diff --shortstat` per round is in NOTES.md and the code rounds' RESPONSES.md.

## Mechanical checks and the warnings they left

- Commit messages: `style-check --kind commit-msg` 0 failures, 0 warnings on both.
- Branch: `style-check --kind shape` 0 failures, 0 warnings (29 changed non-test lines, 43 test code lines for 20 non-test lines); tree d4677e2d.
- body.md: `style-check --kind pr-body` 0 failures, 4 warnings. W11 (three file names in "I showed this ... `.bashrc` ... `top.sls` and `_modules/qube_module.py`"): they are what was shown, part of the security grounds, and the cut rounds kept them. W12 (two possessives in "the qube's commands in dom0's next terminal"): they name the two sides of the boundary; the cut-only rounds kept the sentence. S11 (two parentheticals in "Affected actions: ..."): the precondition as the round-3 cut wrote it. W5 on "underscores": a false positive, since the word is the noun for the `_` character.
- Proof README: `style-check --kind issue` 0 failures, 1 warning, S6 on the `Models used:` line. The line has to name every step and model, and the checker accepts the model names only in that one line. `render_md.py --check`: 0 errors, 0 warnings.
- Lint as the repository pins it: ruff 0.6.9 reports the same 3 E741 on main and the branch. black already fails on main, so the new lines match the file (`evidence/lint.out`).

## Model record (for the `Written with AI assistance` sentence and the proof page)

| Step | Model | Source |
|---|---|---|
| Finding | not recorded (an AI model in the 9-12 Dec passes) | RESUBMIT-ATTRIB item for #2 |
| First version of the patch (ddc2c72, replaced) | Gemini 4 Carbon | RESUBMIT-ATTRIB |
| First live verification of that version, 12 Dec | Claude Opus 5.5 | RESUBMIT-ATTRIB (lane L8) |
| Patch rewrite, tests and the 15 Dec live run | Claude Opus 5.5 | RESUBMIT-CODE-Gizooyx-qubes-os-helper/NOTES.md |
| This revision: type check, message, docstrings, qube-only filter, commit split and messages, unit-test arms, both live runs of 16 Dec, DECISION, PLAN, FACTS, proof page, push.md, bundle, queue item | Claude Opus 5.5 | this lane's transcript |
| Plan, patch and shape reviews | GPT 6.3 Astra | COUNCIL/RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2 |
| PR text | Claude Opus 5.5 (prose_writer, MODEL.txt) | /srv/prose-writer/RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2/MODEL.txt |
| Cuts and reader checks of the text | GPT 6.3 Astra | COUNCIL/RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2-body |
| Closing sentence, restorations and deletions after the rounds | Claude Opus 5.5 | this lane |

The body's last sentence: "Written with AI assistance: AI models found the bug, wrote the patch, tests and text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand." The proof page names the model for each step in its `Models used:` line.

## Notes for the judge

- prose_writer's examples are three merged QubesOS PR bodies (`PR-2/examples/SOURCES.md`): this repository has no merged PR.
- Signing changes the two commit IDs but not the trees; push.md lists both trees to check (fix `35c94233`, final `d4677e2d`).
- The live runs used the bare-metal dom0 without a package swap, so no lock was taken. The throwaway qube (`e2e-rcgz-src`, left by the earlier lane and reused) and both scratch folders were removed at 01:54 UTC.
- Follow-ups outside this PR are in `notes/FOLLOW-UPS.md`: issue #1's body describes the replaced first version; the qube-side archive command lacks `--`; the state-shadowing idea; and a checker gap (the one-sentence body disclosure isn't treated as a disclosure line).

STATUS: done


## Body revision after the pre-judge hold (16 Dec, 02:21 UTC)

The pre-judge (PREJUDGE-20261216-0201-1) approved code, tests, commits, councils, proof and tree d4677e2d1546220b235631e313ba10b034bcf2d6, and held only the visible body. Only PR-2/body.md changed (previous text kept as PR-2/body-prejudge-hold-v1.md).

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #2 [sec:high] | rewrite (unchanged since the hold; body only) | 2 (fix, then tests), head 704a5c7 | 1 file +8/-4 -> 3 files +74/-8 (unchanged) | unchanged | proofs/Gizooyx__qubes-os-helper__2-r2 (unchanged) | JUDGE-QUEUE/items/RESUBMIT-V3-Gizooyx-qubes-os-helper-2.json (pr-revision, same tree, notes updated) |

- Change: the stray past-tense bullet "Formula detection accepted any name..." is now a present-tense prose sentence ("Formula detection on `main` accepts any name the qube returns ...") with the lead-in "With this change:" before the three change bullets; the tar bullet says "without decoding it or treating it as an option" again.
- Prose round: council RESUBMIT-V3-Gizooyx-qubes-os-helper-2-body-v2 round 1, cut-only, critic GPT 6.3 Astra (openai/gpt-6.3-astra), clean, 0 open reader points. All 9 cuts taken; one required fact restored ("I showed this on Qubes OS 4.3.2", the security grounds' what was shown), see that round's RESPONSES.md.
- style-check --kind pr-body: 0 failures (PR-2/evidence/style-pr-body-v2.txt). WARN S11 on "Affected actions: File transfer (qube to dom0) and Salt formulas (Detect then Copy)": the two parentheticals name the exact tab and direction the user acts in, kept. WARN W5 on "underscores": a detector false positive (the character class of the name rule), kept.
- Models: text revision and restoration by Claude Opus 5.5 (claude-opus-5-5, this session, no fallback); cut and reader by GPT 6.3 Astra.


## Code written again after the pre-judge's authorship hold (16 Dec, 02:53-03:15 UTC)

The pre-judge held the item because part of the code came from lane RESUBMIT-CODE-Gizooyx-qubes-os-helper on lanes4, which can't be reached and has no transcript. In this aws2 session (01a27cc4), Claude Opus 5.5 wrote every changed line again with its own edits, starting from `main`. The behaviour and the two-commit layout are unchanged (PR-2/DECISION.md, section "Code written again in this session").

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [Gizooyx/qubes-os-helper#2](https://github.com/Gizooyx/qubes-os-helper/pull/2) `[sec:high]` | rewrite (written again, same behaviour) | 2: `bb59f34` fix (tree 72e85519), then `9b94005` tests (tree cf56cba5) | PR head 1 file +8/-4; previous revision 3 files +74/-8; now 3 files +70/-8 | main 119 passed, fix commit 119 passed, tests commit 123 passed; the 4 new tests fail on main and on the revert; each partial revert fails exactly its own test (PR-2/evidence/arms.out) | live rerun on bare-metal Qubes OS 4.3.2, 03:06 UTC, same result line for every case; proof-for-publish/Gizooyx__qubes-os-helper__2-r3/ | JUDGE-QUEUE/items/RESUBMIT-V3-Gizooyx-qubes-os-helper-2.json (pr-revision, updated in place: bundle, head 9b94005, tree cf56cba5) |

- Shape round: council RESUBMIT-V3-Gizooyx-qubes-os-helper-2-code-v4 round 1, `--kind shape`, critic GPT 6.3 Astra (actual gpt-6.3-astra), 0 blocking points, verdict ship on tree `cf56cba5ea1b05585bf85f11b8e9682cb06c2303`. RESPONSES.md answers its 5 non-blocking notes; no code changed after it.
- style-check: shape 0 failures, 0 warnings; both commit messages 0 failures, 0 warnings (the same messages as before); body 0 failures, the same 2 warnings answered above; proof README 0 failures, 1 warning (S6 on the `Models used:` line, which the checker requires as one `<step> by <model>` list).
- Lint: ruff 0.6.9 shows the same 3 E741 findings as main; `git diff --check` is clean; black already fails on main and isn't run.
- Live run: perf3bm with KSM off, no package swap and so no lock, throwaway offline Fedora 44 qube `e2e-rv3gz4-src`. It was removed after the run, and its scratch folder too (`qvm-ls` and `/var/tmp` show 0 entries).
- Body: same text; only the proof link changed, to PROOF_URL (r3 folder), because no fact in it changed. The earlier text is kept as PR-2/body-prev-r2link.md. No new prose round was needed.
- Not repeated: `render_md.py --check` on the r3 README, because this host has no playwright. The page keeps r2's Markdown structure (r2 rendered with 0 errors), and only words and hashes changed.
- To publish: proof-for-publish/Gizooyx__qubes-os-helper__2-r3/ (README by Claude Opus 5.5).
- Superseded files are kept with the suffix `prev-d4677e2d` (bundle, patches, diff, tree hash, FACTS, push, DECISION, arms, lint, style outputs, queue item).
- Models for this step: the code, the tests, the test and live runs, the proof README, FACTS, DECISION and the queue item were all done by Claude Opus 5.5 (claude-opus-5-5, this session, no fallback); the shape review was by GPT 6.3 Astra.


## Pre-judge hold, round 1 (16 Dec 04:48 UTC): title and shape tree

The pre-judge held RESUBMIT-V3-Gizooyx-qubes-os-helper-2 because the item had no title_file, so the live title written by Gemini 4 Neon would have stayed, and the shape round folder had no TREE file. Both are fixed, and nothing else changed (code, commits, tree cf56cba5, head 9b94005d, bundle, body and proof are the same).

- PR-2/pr-title.txt: `Copy only the requested folder or formula from a qube [sec:high]`, the fix commit's subject plus the tag (D6 check 11). Written by Claude Opus 5.5 (claude-opus-5-5) in this session. Plan: PR-2/PLAN-title.md; plan round COUNCIL/RESUBMIT-V3-Gizooyx-qubes-os-helper-2-title round 1 by GPT 6.3 Astra, clean (0 blocking), points answered in its RESPONSES.md; cut-only prose round COUNCIL/RESUBMIT-V3-Gizooyx-qubes-os-helper-2-title-prose round 1 by GPT 6.3 Astra, clean, 0 cuts.
- COUNCIL/RESUBMIT-V3-Gizooyx-qubes-os-helper-2-code-v4/round-1/TREE: cf56cba5ea1b05585bf85f11b8e9682cb06c2303 (the item's tree_hash and PR-2/TREE_HASH).
- style-check --kind pr-body --repo Gizooyx/qubes-os-helper --title "<title>" body.md: 0 failures, 2 warnings (S11 on "Affected actions", W5 on "underscores"), the same two answered above (PR-2/evidence/style-pr-body-title.txt).
- Queue item updated in place: title_file set and listed in planned, records and the models key "title" added, and the notes say what changed.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #2 [sec:high] | rewrite (tree cf56cba5 unchanged by this hold answer) | fix, then tests | 1 file +8/-4 -> 3 files +70/-8 | three arms as before | proofs/Gizooyx__qubes-os-helper__2-r3 | JUDGE-QUEUE/items/RESUBMIT-V3-Gizooyx-qubes-os-helper-2.json (pr-revision, title_file added) |
