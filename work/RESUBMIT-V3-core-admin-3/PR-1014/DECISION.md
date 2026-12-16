# QubesOS/qubes-core-admin#1014: decision

Decision: **reuse the earlier rework, split it into fix and tests, and re-tag the PR `[sec:low]`** (kind `pr-revision`). Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3) on 16 Dec 2026.

## The PR today

"ext: sync guivm/audiovm tags when cloning properties [bug:mid]", head 2e89e6fd, one commit, +63 -1. No review or comment by a person. Its body is from 12 Dec and describes an older run.

## The code

The held rework of lane RESUBMIT-CODE-core-admin-w2b (held item RESUBMIT-CODE-core-admin-w2b-1014; commit cd7808ed on main 54618967, tree 6481b6cf, +46 -1) still matches: main hasn't touched the three files since. It keeps the PR's two `clone-properties` handlers and the audio filter entry (written by Claude Opus 5.5 in the PR's commit) with comments reworded by Claude Fable 5.2, and replaces the tests with smaller ones on the fixture's `appvm_alt` (written by Claude Fable 5.2). The Gemini 4 Neon fallback in that lane only swapped the two files for test arms and restored them (its tool calls, /srv/lanes/RESUBMIT-CODE-core-admin-w2b/attempt-1/out.jsonl). The owners: `GUI.on_property_set()` and `AUDIO.set_tag_and_qubesdb_entry()` set and remove these tags, and the new handlers call them; nothing else computes the tags.

| Commit | What |
|---|---|
| 01382c70 `Sync guivm and audiovm tags after cloning properties` | `qubes/ext/gui.py`, `qubes/ext/audio.py`, with cd7808ed's message |
| 083173d3 `tests: check guivm and audiovm tags of new disposables` | `qubes/tests/app.py` (the two tests need the fix) |

Final tree 6481b6cfc5c12111088e94703c57c7fae01bc475. `git diff --shortstat` against the base: PR head 3 files changed, 63 insertions(+), 1 deletion(-); this branch 3 files changed, 46 insertions(+), 1 deletion(-).

## The kind: `[sec:low]`

The kind sweep of 14 Dec kept `bug` because the proof of 12 Dec showed stale tags and no cross-qube call. The live run of 14 Dec, on this code, showed one: a qube that was the system default GUI qube, with one policy line of the form the GUI domain setup ships for `admin.vm.List`, could list a disposable whose disposable template the user had set to dom0's GUI or to none, and was refused with the fix. Attacker: a compromised GUI domain; boundary: the GUI assignment; precondition: an opt-in GUI domain as the system default and a disposable template that overrides it; shown: that call, before and after. I judged `sec:low`, and the plan round 2 critic (GPT 6.3 Astra, another model family) chose the same. The body claims only the call that was shown. QubesOS/qubes-issues#11371 (ours) still says `[bug:mid]`; its title and Brief summary need the same change (D4.9), a follow-up for the orchestrator.

## Live proof

The live run of 14 Dec tested this code: the installed `qubes/ext/gui.py` and `qubes/ext/audio.py` had the sha256 of the final tree's files (raw/02-with-commit.log). Its earlier README was held because one line came from a Gemini-written text; this lane wrote a new README from the raw logs (proof-for-publish/QubesOS__qubes-core-admin__1014-r2). No new live run.

## Checks

- CI's commands on main 54618967 and on both commits: the same 50 failing test IDs everywhere (storage tests); pylint, mypy, black clean.
- Unit arms (`test_120`, `test_121`): 2 failed with main's code, 2 passed on the final tree, 2 failed with the fix reverted.
- style-check: commit messages and shape 0 failures, 0 warnings. Shape round (COUNCIL/RESUBMIT-V3-core-admin-3-PR-1014-shape round 1, GPT 6.3 Astra): ship.

## Title, reply

New title: `Sync guivm and audiovm tags after cloning properties [sec:low]` (title.txt). No reply: nobody asked for anything.
