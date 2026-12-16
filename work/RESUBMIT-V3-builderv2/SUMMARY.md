# RESUBMIT-V3-builderv2: summary

Lane RESUBMIT-V3-builderv2, 16 Dec 2026. Task: bring our open PRs QubesOS/qubes-builderv2#274 and #272 up to the standards of 15 Dec, as their code author. The writer gate chose Claude Opus 5.5: Fable 5.2 access is constrained, and Fable 5.1 didn't answer at start (`family.note`). Every assistant message of this lane was Claude Opus 5.5: 410 in the first attempt (365 direct, 45 through the gateway route) and only direct ones in this session (`out.jsonl` on aws2).

| PR | keep or rewrite | commits | `git diff --shortstat 12fc331`, before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-builderv2#274](https://github.com/QubesOS/qubes-builderv2/pull/274) `[sec:mid]` | **stopped: duplicate of https://github.com/QubesOS/qubes-builderv2/pull/276**. fepitre opened #276 on 15 Dec at 14:14 UTC, and it says "Supersedes https://github.com/QubesOS/qubes-builderv2/pull/274" | unchanged: 1 (`dc43204`) | unchanged: `3 files changed, 152 insertions(+), 32 deletions(-)` | none this session (the prepared split isn't used) | none | none, by the duplicate rule (`PR-274/DECISION.md`) |
| [QubesOS/qubes-builderv2#272](https://github.com/QubesOS/qubes-builderv2/pull/272) `[bug:low]` | rewrite against the PR head, with the 15 Dec code unchanged | 2: the fix (tree `8b79ced5`), then its test (tree `02489d35`) | before (`5577325`): `1 file changed, 16 insertions(+)`. After: `2 files changed, 47 insertions(+), 1 deletion(-)`. The non-test change shrinks from 16 to 10 lines; the rest is the new test | Per commit, as CI runs them. `tests/test_scripts.py`: 20 passed on the fix, 21 on the test commit. CI's `pytest` targets: the same 11 environment failures as `main` on both. Lint: the same findings as on `main`. The new test fails on `main`, on current upstream `da52b9d` and with the script reverted | `proof-for-publish/QubesOS__qubes-builderv2__272-r2/`: end to end with `qb package sign` in the qubesos-ci container on 15 Dec, on the same script and test files, plus the per-commit logs of 16 Dec | `JUDGE-QUEUE/items/RESUBMIT-V3-builderv2-PR-272.json` (`pr-revision`) |

## PR #274: duplicate, stopped

#276 (fepitre, open, head `164abdc9`) fixes the same problem in the same function. `QubesExecutor.copy_out()` unpacks into a `TemporaryDirectory(dir=dst, prefix=".copy-out-")`, fails unless only the requested name arrived, then renames it into place. A second commit changes the container executor. Its first commit says "Supersedes QubesOS/qubes-builderv2#274". The lane rule says to stop such an item and queue nothing, so nothing was queued, cloned or pushed for #274.

#274 stays open as it is. Closing it, or leaving that to fepitre when #276 is merged, is for the orchestrator to decide. The analysis of the three-commit split prepared earlier today is kept in `PR-274/DECISION-before-276.md`.

Tracker note `PR-274/TRACKER-NOTES.md`: in #276 an `OSError` from creating the staging directory or from the final rename isn't turned into `ExecutorError`. So a copy-out into an unwritable destination probably leaves the disposable running, where `main` removes it. This is inferred from the earlier live run of our rework without its `except OSError` branch, not run on #276. It's minor, so under the rule on others' code it stays in the tracker.

## PR #272: revision

Decision (`PR-272/DECISION.md`): the PR head can't stay as it is. It makes a listed but missing package fatal, and that breaks signing of real builds: dummy-psu 1.0.1-4 fails the sign stage with rc=1, and 25 of 1,740 published R4.3 buildinfo files list such a package. It also parses the section twice, checks more than the bug, and has no test. The 15 Dec rework (Claude Opus 5.5) fixes this and goes out unchanged, split into the fix commit and then the test commit. Owner: `update-rpmbuildinfo`, the only code that turns buildinfo names into paths on the signing host. Duplication counts: the section's `sed` expression appears once on base and once on the branch. `while read` loops appear 1 on base and 2 on the branch. The second loop is needed because an error inside the hashing loop, which sits in a pipe to gpg, can't stop the script.

Checks:
- Current upstream: `main` is `da52b9d`. It differs from `12fc331` only in `example-configs/qubes-os-main.yml`, and the new test fails there.
- Fix-only commit: `tests/test_scripts.py` gives 20 passed. CI's `pytest` targets give 11 failed and 182 passed, the same 11 as `main`. Lint output is identical to `main`.
- Test commit: `tests/test_scripts.py` gives 21 passed; CI's targets give the same 11 failed and 183 passed.
- Script reverted: the new test fails.
- Tested tree: the end-to-end log records the script and test sha256 the proof ran, `f7a42dee...` and `5410c42c...`. They equal the final tree's files, and the fix commit has the same script.
- Mechanical checks: `style-check --kind shape` on the branch has 0 failures and 0 warnings (tree `02489d35`, 10 changed non-test lines). The commit messages have 0 failures; commit 1 has 1 warning, answered below.

Councils (one critic per round from another model family; files under `COUNCIL/` on the lab host):

| Round | Critic | Result | Answered in |
|---|---|---|---|
| `RESUBMIT-V3-builderv2-PR-272-plan` round 1 (plan) | GPT 6.3 Astra | blocking: 1 point, asking for checks on current upstream, on the fix-only commit and on the tested tree; no code point. Choice B, the same as ours | `round-1/RESPONSES.md`: the checks were done, no code change |
| `RESUBMIT-V3-builderv2-PR-272-shape` round 1 (shape, tree `02489d35`) | GPT 6.3 Astra | clean, 0 blocking, verdict ship | `round-1/RESPONSES.md`. One wording point: a refused buildinfo leaves the RPMs signed, so "signs nothing" was wrong. It is fixed in the proof README and the facts; `TREE.txt` records the tree |
| `RESUBMIT-V3-builderv2-PR-272-prose` round 1 (cut-only prose round and reader test) | GPT 6.3 Astra | clean, 0 open reader points; 11 cuts, the testing fold down from seven sentences to five | `round-1/RESPONSES.md`: all 11 cuts taken and nothing restored; the one sentence the reader skimmed ("Normal builds don't list such names.") deleted |

WARN answers:
- Commit 1, `prefix`: `sign_rpm:` isn't among the six most common prefixes. The repository uses plugin names as prefixes (`source_rpm:` 20 times, `source_deb:` 9, `publish_rpm:` 7, `chroot_rpm:` 3), and the PR already carries this subject.
- Body, `W11` (three code names in the cause sentence): the sentence names the script, the buildinfo section and the path the script builds, which a reviewer looks up in the diff. The cut-only round kept it, and the lane doesn't reword the writer's text.
- Proof README, `S6` on the `Models used:` line: the checker requires that list on one line, so it stays long.
- Shape (`--kind shape`) and commit 2: no warnings.

Tracker note `PR-272/TRACKER-NOTES.md` (from 15 Dec, unchanged): on `main` a listed package that is missing stops the hashing loop, so the signed buildinfo leaves out the packages after it (dummy-psu signs 2 of 6). It's a separate non-security bug and not part of #272.

## Models for each step

| Step | Model | Record |
|---|---|---|
| #272: finding (9-12 Dec audit passes) | not recorded | `RESUBMIT-ATTRIB/attribution.json` |
| #272: first patch and first end-to-end run (11-12 Dec) | Claude Opus 5.5 | attribution record |
| #272: review of the first version (12 Dec) | Claude Fable 5.2, Gemini 4 Carbon | attribution record |
| #272: this revision's code, test, commit messages and end-to-end runs (15 Dec) | Claude Opus 5.5 | lane RESUBMIT-CODE-builderv2-w2 |
| #272: critique on 15 Dec | GPT 6.3 Astra (plan), Gemini 4 Neon (patch); Gemini 4 Carbon timed out or answered empty, so it counts as not done | `COUNCIL/RESUBMIT-CODE-builderv2-w2-272/` |
| #272: commit split, per-commit checks, plan (16 Dec) | Claude Opus 5.5 | this lane, attempt 1 |
| #272: council answers, shape context, fact sheet, proof README, queue item (16 Dec) | Claude Opus 5.5 | this lane, this session |
| #272: critique on 16 Dec (plan, shape) | GPT 6.3 Astra | `COUNCIL/RESUBMIT-V3-builderv2-PR-272-{plan,shape}` |
| #272: PR description | Claude Opus 5.5 through `prose_writer.py`, cut by GPT 6.3 Astra. The first writer run was killed by this lane's own 30-minute watcher deadline before it wrote anything; the second run wrote the text | `/srv/prose-writer/RESUBMIT-V3-builderv2-PR-272/MODEL.txt`, `COUNCIL/RESUBMIT-V3-builderv2-PR-272-prose` |
| #272: disclosure sentence | Claude Opus 5.5 (this lane, from its records, not the writer) | `PR-272/body.md`, last line |
| #274: duplicate check and decision (16 Dec) | Claude Opus 5.5 | `PR-274/DECISION.md` |

No Gemini model wrote anything in this lane. Gemini models only critiqued, in the 15 Dec councils.

## Lab and cleanup

This lane started no VM or qube. The checks ran in podman containers on aws2, and all of them were removed (`podman ps -a` shows none). The lint image built for the checks, the extracted test trees and a `gpg-agent` left by an earlier run of the test keyring were removed at the end. Earlier lanes kept the lab evidence. The aws3 and aws4 KVM hosts didn't answer ssh at 02:38 UTC, and no lab was needed.

## Notes for the orchestrator

- #274 needs a decision on whether to close it now that #276 supersedes it. Nothing was queued.
- #272 is a `pr-revision`. Push it only if the head is still `5577325` and no person has commented (`PR-272/push.md`).
