# RESUBMIT-V3-builderv2: summary

Lane RESUBMIT-V3-builderv2, 16 Dec 2026. Task: bring our open PRs QubesOS/qubes-builderv2#274 and #272 up to the standards of 15 Dec, as their code author. The writer gate chose Claude Opus 5.5, because Fable 5.2 access is constrained and Fable 5.1 didn't answer (`family.note`). Every assistant message of this lane, in all three sessions, is Claude Opus 5.5 (`out.jsonl` and `attempt-*/out.jsonl` on aws2).

Session 3 answered the pre-judge's authorship hold on #272. The 15 Dec rework came from a lanes4 lane with no transcript. This session wrote the fix, the test and both commit messages again, ran the checks and the end-to-end signing run again, and ran the shape round on the new tree.

| PR | keep or rewrite | commits | `git diff --shortstat 12fc331`, before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-builderv2#274](https://github.com/QubesOS/qubes-builderv2/pull/274) `[sec:mid]` | **stopped: duplicate of https://github.com/QubesOS/qubes-builderv2/pull/276**, which fepitre opened on 15 Dec and which says "Supersedes https://github.com/QubesOS/qubes-builderv2/pull/274". Still open, head `164abdc9` (checked 16 Dec 06:3x UTC) | unchanged: 1 (`dc43204`) | unchanged: `3 files changed, 152 insertions(+), 32 deletions(-)` | none (no change prepared) | none | none, by the duplicate rule (`PR-274/DECISION.md`) |
| [QubesOS/qubes-builderv2#272](https://github.com/QubesOS/qubes-builderv2/pull/272) `[bug:low]` | rewrite, with the code written again in session 3 | 2: the fix `d098de50` (tree `0d70c65f`), then its test `d42d8d67` (tree `c5e6555f`) | before (PR head `5577325`): `1 file changed, 16 insertions(+)`. After: `2 files changed, 52 insertions(+), 1 deletion(-)`, with 14 non-test lines (16 on the PR head) and a 39-line test | Per commit, as CI runs them. `tests/test_scripts.py`: 20 passed on the fix, 21 on the test commit. CI's `pytest` targets: the same 11 environment failures as `main` on both. Lint: the same as `main`. The new test fails on `main`, on upstream `da52b9d` and with the script reverted | `proof-for-publish/QubesOS__qubes-builderv2__272-r3/` (to be published; body has PROOF_URL) | `JUDGE-QUEUE/items/RESUBMIT-V3-builderv2-PR-272.json`, kind `pr-revision`, updated in place 06:43 UTC |

## PR #274: duplicate, stopped

#276 (fepitre, open) fixes the same problem in the same function. Its first commit says "Supersedes QubesOS/qubes-builderv2#274". By the lane rule, nothing was queued, cloned or pushed for #274. Closing #274, or leaving that to fepitre when #276 is merged, is for the orchestrator. The tracker note on #276 (`PR-274/TRACKER-NOTES.md`) stays in the tracker under the rule on others' code.

## PR #272: why the code was written again, and what changed

The hold said the 15 Dec code came from lane RESUBMIT-CODE-builderv2-w2 on lanes4, whose author can't be shown. In this session I made a fresh branch from `12fc331` and wrote the script change and the test with the edit tool. The old branch served only as the description of what the change must do. Details are in `PR-272/DECISION.md`, section "Session 3 rewrite".

The behaviour is the same. A listed name that contains `/` or is `..` makes `update-rpmbuildinfo` print `ERROR: invalid file name in <buildinfo>: '<name>'` and exit 1 before anything is signed. A listed file that is missing stays allowed, as on `main`.

One design point differs. The section's `sed` expression now sits in a two-caller function `checksums()`, not in a variable that needed an empty-section guard. The expression stays in one place: 1 on base, 1 on the branch. `while read` loops: 1 on base, 2 on the branch. The second loop is needed because an error in the hashing loop can't stop the pipe to gpg. Compared with the 15 Dec code the diff grew by 5 lines: the function and a longer comment, minus the guard. No maintainer asked about size.

Checks on the new tree, all on aws2 (aws3 and aws4 didn't answer ssh, and e2e1 said CAPACITY WAIT):

| Tree | `tests/test_scripts.py` | CI `pytest` targets | lint |
|---|---|---|---|
| `main` 12fc331 | 20 passed | 11 failed, 182 passed | black on `qubesbuilder` clean, mypy 1 error, shellcheck clean |
| fix `d098de5` | 20 passed | the same 11 failed, 182 passed | the same as `main` |
| test `d42d8d6` | 21 passed | the same 11 failed, 183 passed | the same as `main` |
| test commit, script reverted | the new test fails (`assert 0 != 0`); one unrelated teardown error in `test_existing_repository_no_version_tags` | 12 failed | the same as `main` |
| upstream `da52b9d` plus the new test | the new test fails | 12 failed | |

End to end (`qb package sign` in qubesos-ci `d597468d6a4d` with systemd as init, on artifacts built with stock `main` on 15 Dec):

- `../(...)/host-secret.txt` listed: `main` rc=0 and the file's hash is signed; this branch rc=1 and the buildinfo isn't signed; with the script reverted, rc=0 and the hash is signed.
- `..` listed: the same pattern.
- dummy-psu as built: rc=0 and 2 of 6 entries signed on `main`, on this branch and with the script reverted. The PR's current head fails it (rc=1).
- Normal use: sign, sign again and publish give rc=0 on both trees. 10 of 10 published RPMs and `repomd.xml.asc` verify, and the signed names are the same.

The run used commit `f4315a6`. The final test commit only changes one test comment, and the script's sha256 `56c6a835...` is the same in the log, in the fix commit and in the final tree. The first two container attempts failed for environment reasons and were thrown away: a non-root user couldn't write `/w`, and without systemd mock can't make a chroot. Their logs are kept on aws2 under `e2e-s3/logs/`.

Councils (one critic per round, GPT 6.3 Astra, another family than the author):

| Round | Result | Answered in |
|---|---|---|
| `RESUBMIT-V3-builderv2-PR-272-plan` round 1 (session 2) | 1 blocking point asking for checks, done; the plan didn't change, and the rewrite follows it | its `RESPONSES.md` |
| `RESUBMIT-V3-builderv2-PR-272-shape-s3` round 1, tree `d51a9d74` | ship, 0 blocking. One scope point: the test comment "is skipped" overstated `main`'s behaviour | `round-1/RESPONSES.md`: only the comment was changed, which gives tree `c5e6555f` |
| `RESUBMIT-V3-builderv2-PR-272-shape-s3` round 2, tree `c5e6555f` | clean, ship, no change asked | `round-2/RESPONSES.md`, `round-2/TREE.txt` |
| `RESUBMIT-V3-builderv2-PR-272-prose` round 1 (session 2) | clean | its `RESPONSES.md` |

The body text wasn't rewritten, because no fact in it changed: the same message, exit code, refused names and test results. Only its proof link changed, to the new folder (PROOF_URL). `FACTS.md` got the new line counts and one sentence on how the section is read; the body contains neither.

Mechanical checks:
- `style-check --kind shape` on the branch: 0 failures, 0 warnings.
- Commit 2: 0 failures, 0 warnings.
- Commit 1: 0 failures, 1 warning (`prefix`). The repository uses plugin names as prefixes (`source_rpm:` 20 times, `publish_rpm:` 7), and the PR already carries this subject.
- Body (`--kind pr-body`): 0 failures, 1 warning (W11, three code names in the cause sentence). The cut-only round kept that sentence, and the lane doesn't reword the writer's text.
- Proof README (`--kind issue`): 0 failures, 4 warnings. `models-line`: this is the proof page, where the list belongs. W11 on the files list: it names folders. S6 on the `Models used:` line and on the disclosure sentence: each has to be one line.

Tracker note `PR-272/TRACKER-NOTES.md` is unchanged: on `main` a missing listed package ends the hashing loop. That is a separate non-security bug and not part of #272.

## Models for each step

| Step | Model | Record |
|---|---|---|
| #272: finding (9-12 Dec audit passes) | not recorded | `RESUBMIT-ATTRIB/attribution.json` |
| #272: first patch and first end-to-end run (11-12 Dec) | Claude Opus 5.5 | attribution record |
| #272: review of the first version (12 Dec) | Claude Fable 5.2, Gemini 4 Carbon | attribution record |
| #272: the 15 Dec rework (no longer used; its author is unverified) | lanes4 lane, no transcript | the hold reason |
| #272: fix, test, commit messages, per-commit checks, end-to-end signing run, proof README, queue item (16 Dec, session 3) | Claude Opus 5.5 | this lane, this session (`out.jsonl`) |
| #272: plan critique, two shape rounds (16 Dec) | GPT 6.3 Astra | `COUNCIL/RESUBMIT-V3-builderv2-PR-272-plan`, `-shape-s3` |
| #272: PR description (16 Dec, session 2) | Claude Opus 5.5 through `prose_writer.py`, cut by GPT 6.3 Astra | `/srv/prose-writer/RESUBMIT-V3-builderv2-PR-272/MODEL.txt`, `COUNCIL/RESUBMIT-V3-builderv2-PR-272-prose` |
| #272: disclosure sentence | Claude Opus 5.5 (this lane, from its records) | `PR-272/body.md`, last line |
| #274: duplicate check and decision | Claude Opus 5.5 | `PR-274/DECISION.md` |

Cleanup: the e2e container, the lint image, the extracted trees, the copied artifacts and the scratch branches were removed. No VM or qube was started.
