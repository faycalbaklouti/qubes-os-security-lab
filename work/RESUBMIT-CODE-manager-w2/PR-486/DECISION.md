# PR 486: keep the code

QubesOS/qubes-manager#486, "Accept dots in the clone name and search fields [bug:low]"
Head 5dde992eb9dec686c8a3a5a3f0c3492fa3dd0ac2, tree 41c8d2aa8478ff8dd69b3d06f559c151795dce31, parent = `main` 55a87fe7ae5d (unchanged since 8 Dec).
Decided by Claude Opus 5.5 as code author on 15 Dec 2026 (writer gate: Opus 5.5 while Fable 5.2 access is constrained). The current code was written by Claude Opus 5.5 (lane IF3, attribution record RESUBMIT-ATTRIB).

## State of the PR (read 15 Dec 11:20 UTC)

- No review and no comment by a person (only Codecov). No reply is owed.
- CI on the merge with `main` (GitLab pipeline 3191005282): all 26 jobs passed; `checks:tests` 424 passed, 1 skipped; `checks:pylint` 10.00/10.
- QubesOS/qubes-issues#10433 was reported by a user (jmynes, 26 Nov 2025), closed by the bot as "cannot reproduce", reproduced by another user on 19 Feb 2026 ("If the VM that is being cloned contains a `.` (dot/period) in the name, then the clone dialog will not allow the name for the clone to be edited") and reopened; open with `needs diagnosis`, `P: default`, `affects-4.3`. No other PR for it.
- Merges cleanly with every other open PR.

## Owner note (C1.2)

1. Owner: the validator installed on each line edit. qubesd owns the name rule (`validate_name()` in qubes-core-admin `qubes/vm/__init__.py`: at most 31 characters, the first one not a digit, `_`, `.` or `-`), and the GUI validators only filter characters.
2. Existing helper: none. The character class `[a-zA-Z0-9_-]*` is written out at each field.
3. Siblings: three copies on `main`: `clone_vm.py:83` (clone dialog name), `qube_manager.py:868` (search box), `settings.py:513` (Qube Settings name field).
4. Places this patch changes: the first two, plus one test each in the existing modules.

Duplication count (C3.7): `"[a-zA-Z0-9_-]*"`: 3 places on base, 1 on head; `"[a-zA-Z0-9_.-]*"`: 0 on base, 2 on head. No new place.

## Why the code stays

The clone dialog fills in a suggested name with the source qube's dot before it installs a validator that has no dot, so every edit that keeps the dot is undone (Qt only rolls back an edit when the text was valid before it). Adding `.` to the character class is the fix at the owner, and it is one character. The search box filters the same characters and drops a typed dot, so a user can't search for the dotted qube either; it is the same missing character in the same kind of field, and the commit names both.

Left out on purpose: the Qube Settings name field (`settings.py:513`). It is always disabled (`self.vmname.setEnabled(False)`, `settings.py:519`) and renaming goes through `QInputDialog.getText()` without a validator (`settings.py:928`), so changing it would change nothing a user sees (C3.3).

Alternatives I checked and would not use:
- One shared constant for the three fields: a refactor beyond the fix, and the third field is disabled.
- A full name pattern (letter first): it would also block a leading digit in the search box, a behaviour change beyond the bug.

Tests: `test_08_edit_name_with_dot` in `test_clone_vm.py` uses the module's fixtures and adds a dotted qube the way `test_backup.py:34` and `test_qube_manager.py:1135` add theirs (`_qubes[...] = MockQube(...)`, `update_vm_calls()`); `test_237_searchbox_dot` sits next to the search-box tests. Both fail on `main` and pass with the change (proof logs). 13 test code lines.

## Checks on the current tree

- `style-check --kind shape`: 0 failures, 0 warnings, tree 41c8d2aa (checks/style-shape-486-current.txt).
- `style-check --kind commit-msg`: 0 failures, 1 warning, S6 on "When the source qube's name has a dot, the suggested name of the clone (for example "my.vm-clone-1") is already invalid, so the dialog refuses any edit that keeps the dot, and typing a dot in the search box does nothing." Kept for the same reason as on #485: a force-push of an unreviewed PR for wording only; the PR body can say it in two sentences.
- `git diff --shortstat`: 4 files changed, 25 insertions(+), 2 deletions(-) before and after (unchanged).

## Proof

End-to-end run on this tree (41c8d2aa; the signed head has the tested commit's tree) on Qubes OS 4.3.2 with qubes-manager 4.3.25: stock refused editing `e2e-if3.dot-clone-1` and dropped a typed dot in the search box; with the change the name could be edited and the clone was created, and the dot reached the search box; typing over the suggestion, refused characters and Cancel still behaved as before; stock restored, `rpm -V` clean. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/364fee3d6e1fb52d58f4496b9ceb4a33b5f61ff2/proofs/QubesOS__qubes-manager__issue-10433/README.md

No new live run: the code is unchanged.

## Result

Keep. Shape round 1 on tree 41c8d2aa8478ff8dd69b3d06f559c151795dce31 was blocking: GPT 6.3 Astra asked to remove the search box hunk as beyond the issue. I kept it, with the maintainer's own precedent: marmarta's 3f0af4498c17 (2018, "Fixed VM name validation in GUI tools (Create VM, Settings, Manager)") fixed every name field in one commit when `_` was missing, Qube Manager's validator included (round-1/RESPONSES.md, point 1). Shape round 2 on the same tree was clean: `ship` from GPT 6.3 Astra ("Keep both, following Marta's merged underscore fix") and Gemini 4 Neon, the two families other than the author's; Gemini 4 Carbon ended without an answer and counts as not done. Every point is answered in each round's RESPONSES.md; no edit followed, so the shape round stands for the tree that stays on the PR.

Re-checked on 15 Dec at 14:15 UTC (session 5, Claude Opus 5.5): the GitHub snapshot of 13:08 UTC still has no review or comment by a person; `git ls-remote` shows upstream `main` at 55a87fe7 and the PR head at 5dde992e; the commit cherry-picks cleanly onto `release4.3` 15f8d8e (`../cherry-pick-release4.3.txt`); the keep bundle verifies (`logs/bundle-verify.txt`).
