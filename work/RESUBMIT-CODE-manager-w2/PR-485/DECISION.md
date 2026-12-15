# PR 485: keep the code

QubesOS/qubes-manager#485, "Fix crash when a thread finishes during a message box [bug:mid]"
Head 1ad8f72cc02a13fc0f5e40ba0338208c9dccc01c, tree 8c730e3f8af4bee4dfa0c0834a099cf25fc90270, parent = `main` 55a87fe7ae5d (upstream `main` has not moved since 8 Dec).
Decided by Claude Opus 5.5 as code author on 15 Dec 2026 (the writer gate chose Opus 5.5 while Fable 5.2 access is constrained). The current code was written by Claude Opus 5.5 (lane IF3, attribution record RESUBMIT-ATTRIB).

## State of the PR (read 15 Dec 11:20 UTC, snapshot taken 11:00 UTC)

- No review and no comment by a person; the only comment is Codecov's. Nobody asked for a change, so no reply is owed.
- CI on the merge with `main` (GitLab pipeline 3191005185): all 26 jobs passed; `checks:tests` 424 passed, 1 skipped, and it lists both new tests as PASSED; `checks:pylint` 10.00/10; packages build and install on host-fc41, fc44, fc45, bookworm, trixie, forky, noble and archlinux.
- The issue, QubesOS/qubes-issues#10996, was reported by a user (dimlev, 19 Jul 2026), is open with `needs diagnosis`, `P: default`, `affects-4.3`. A non-member proposed the same approach in a comment on 22 Sep and opened no PR; a search of qubes-manager PRs for 10996 and `clear_threads` finds only ours and #132 (2018, closed). Not a duplicate.
- It merges cleanly with every other open PR of the repository (`git merge-tree` against #483, #484, #486, #487).

## Owner note (C1.2)

1. Owner: `clear_threads()` of each window. It is connected to every worker thread's `finished` signal and owns two things: removing the finished thread from `threads_list`, and showing that thread's message.
2. Existing helper: none shared. `VmManagerWindow` (a `QMainWindow`) and `VMSettingsWindow` (a `QDialog`) have no common base; `common_threads.QubesThread` only carries `msg` and `msg_is_success`.
3. Siblings: only `qube_manager.py` and `settings.py` keep a `threads_list` (`git grep threads_list`). The last fix of this method, donoban's 22a9823 (2018, "Fix iterating and removing over list"), changed both copies the same way.
4. Places this patch changes: `VmManagerWindow.clear_threads()`, `VMSettingsWindow.clear_threads()`, one test in each existing test module.

Duplication count (C3.7): `self.threads_list.remove(thread)`: 2 places on base, 2 on head. No new loop, condition, `except` or helper.

## Why the code stays

The cause is the order inside one method: the thread is removed only after its message box closes, and the box's nested event loop can run `clear_threads()` again for another finished thread, which still finds the first one in the list. Moving the existing `remove()` above the message box is the whole fix, in the place that owns the list, in both copies, as the 2018 fix did. I would write the same change.

Alternatives I checked and would not use:
- A shared helper for both windows: new machinery for a 1-line move, and a refactor beyond the fix (C3.2, C1.4).
- Iterating over a copy of the list: the nested call still finds the same finished thread in the list, shows its message twice and removes it, so the outer `remove()` still raises.
- `if thread in self.threads_list` before `remove()`: hides the exception but keeps the second message box for the same thread.

The 2-line comment above each move says why the order matters; without it the line looks movable. The tests (one per copy, each in the existing module next to the existing thread test, `test_320_clear_threads`, built the same way) fail on `main` with the reported `ValueError` and pass with the change. style-check counts 36 test code lines for 2 changed code lines; the added tests stay under the 60-line threshold of the test-ratio rule.

## Checks on the current tree

- `style-check --kind shape`: 0 failures, 0 warnings, tree 8c730e3f (checks/style-shape-485-current.txt).
- `style-check --kind commit-msg`: 0 failures, 1 warning, S6 on the sentence "QMessageBox runs a nested event loop, so when another thread finished while the box was open, clear_threads() ran again, found the same thread still in the list, showed its message a second time and removed it." It is one causal chain that a reviewer reads in order. Changing it means a new commit and a force-push of an unreviewed PR for wording only, so the message stays; the prose step can split that chain in the PR body.
- `git diff --shortstat` against the base: 4 files changed, 65 insertions(+), 3 deletions(-) before and after (unchanged).

## Proof

The end-to-end run was made on this tree (8c730e3f; the signed head 1ad8f72 has the same tree as the tested 63ea5bd): Qubes OS 4.3.2, qubes-manager 4.3.25 with and without the change, two failing starts at once. Stock aborted with the reported `ValueError` (exit 134) and never showed the second error; with the change both errors showed and Qube Manager kept running; single failure, normal start and Qube Settings rename passed; the stock package was restored with `rpm -V` clean. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cc1506dfa32a3022668034cbbebe7fe867d9a022/proofs/QubesOS__qubes-manager__issue-10996/README.md

No new live run: the code is unchanged.

## Result

Keep. Shape round 1 on tree 8c730e3f8af4bee4dfa0c0834a099cf25fc90270 (COUNCIL/RESUBMIT-CODE-manager-w2-485/round-1): clean, 0 blocking points, `ship` from GPT 6.3 Astra and Gemini 4 Neon, the two families other than the author's (council.py checked the model each critic actually ran on). The Anthropic slot was answered by Claude Opus 5.5 after a provider fallback, the author's own model, so it counts as an extra read only, also `ship`. Every point is answered in round-1/RESPONSES.md; no edit followed, so the shape round stands for the tree that stays on the PR.

Re-checked on 15 Dec at 14:15 UTC (session 5, Claude Opus 5.5): the GitHub snapshot of 13:08 UTC still has no review or comment by a person; `git ls-remote` shows upstream `main` at 55a87fe7 and the PR head at 1ad8f72c; the commit cherry-picks cleanly onto `release4.3` 15f8d8e (`../cherry-pick-release4.3.txt`); the keep bundle verifies (`logs/bundle-verify.txt`).
