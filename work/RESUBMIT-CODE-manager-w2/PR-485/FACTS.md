# FACTS: QubesOS/qubes-manager#485 (pr-keep)

The D1 fact list for the prose step, which writes the PR body again from it (regenerate, don't append). Written by Claude Opus 5.5 on 15 Dec 2026 from the final diff (tree `8c730e3f8af4bee4dfa0c0834a099cf25fc90270`, unchanged since the PR opened) and the published proof README. Placement: V visible, F fold, P proof folder only, X drop.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cc1506dfa32a3022668034cbbebe7fe867d9a022/proofs/QubesOS__qubes-manager__issue-10996/README.md

| Fact | Place |
|---|---|
| Title stays: `Fix crash when a thread finishes during a message box [bug:mid]` (the commit subject plus the tag). | title |
| Symptom: Qube Manager aborts with `ValueError: list.remove(x): x not in list` when a qube operation finishes while the error message of another operation is still open. The second qube's error message is never shown. | V |
| Who and when: a user who starts or restarts several qubes at once when one of them fails to start. Reported by a user in QubesOS/qubes-issues#10996 (19 Jul 2026); QubesOS/qubes-issues#11142 was closed as its duplicate. | V |
| Cause: `clear_threads()` removes a finished thread from `threads_list` only after its message box closes. The box runs a nested event loop, so the `finished` signal of a second thread calls `clear_threads()` again. That call still finds the first thread in the list, shows its message a second time and removes it, and the outer call's `remove()` then raises. | V |
| Change: remove the thread from the list before its message is shown, in Qube Manager and in the same method of Qube Settings. A two-line comment above each move says why the order matters. | V |
| Why this design (one clause, only if needed): it is the reordering the issue proposes, and a commenter on the issue (Jayant-kernel) suggested the same; credit them. Iterating over a copy or guarding `remove()` would still show the first message twice. | V (one clause) |
| Verification: Qubes OS 4.3.2, the official qubes-manager 4.3.25-1 package against 4.3.25 plus this commit, built with the package's own spec file; two qubes whose start fails, Start/Resume on both, OK on each dialog. Stock: the first qube's dialog shows twice, the second qube's error never shows, and Qube Manager aborts after the second OK (exit status 134). With the change: each message shows once and Qube Manager keeps running. | V |
| Regression with the change: a single failing start still shows its message, a working qube still starts and shuts down without dialogs, and renaming a qube from Qube Settings still renames it and closes the window. | V (one sentence) |
| Unit tests: 424 passed, 1 skipped with the change; the two new tests fail on `main` with the same `ValueError`. The repository's CI passed on the merge with `main` (GitLab pipeline 3191005185). | V (one sentence) |
| The commit cherry-picks cleanly to `release4.3` (the issue is labelled affects-4.3). | V (one clause) |
| Limitation: the starts were made to fail through the qube's memory setting, not through the libxl failure in the report; the nested call in Qube Settings is covered by its unit test only. | V (one sentence) |
| Screenshots, one pair: before `shots/10996-before-05-crashed.png`, after `shots/10996-after-04-manager-still-running.png` (raw URLs under the proof permalink above). | V |
| Traces: one fold each for before (`logs/run-10996-before.log`, `logs/10996-before-terminal.log`), after (`logs/run-10996-after.log`), regression (`logs/regress-10996.log`) and unit tests (`logs/A-tests-only-on-main.log`, `logs/A-full-suite.log`), with the exact commands and output. | F |
| In the folds, give the throwaway qubes role names (`e2e-if3-a` -> `work-a`, `e2e-if3-b` -> `work-b`, `e2e-if3.dot` -> `work.dot`, `e2e-if3-c` -> `work-c`) and leave out the `## host:` boot_id lines, the KSM line and the coredumpctl rows from other days. | F |
| Not visible: the nested lab, KVM, KSM, Xen and kernel versions, boot ids, lab host names, the lane names, how the bug was found again. The bug is an ordering bug, not a timing one. | X |
| If a maintainer asks for Qube Manager only: the `settings.py` hunk and `test_114_clear_threads_nested` come out together. | P |
| Trailer: `Fixes QubesOS/qubes-issues#10996`, then the model line, then `Written with AI assistance.` last. | V |
| Model line (the finding step is left out, a person reported it): `Models used: patch and verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by <the prose step's model>.` | V |

Sources: the commit `1ad8f72cc02a13fc0f5e40ba0338208c9dccc01c` (diff in `pr-485-current.patch`), the proof README above, the lane's DECISION.md, and the attribution record `RESUBMIT-ATTRIB/attribution.json` (item QubesOS/qubes-manager#485: patch, verification and earlier text by Claude Opus 5.5 in lanes IF3 and JQ-IF3).
