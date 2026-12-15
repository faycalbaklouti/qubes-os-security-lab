# FACTS: QubesOS/qubes-manager#486 (pr-keep)

The D1 fact list for the prose step, which writes the PR body again from it (regenerate, don't append). Written by Claude Opus 5.5 on 15 Dec 2026 from the final diff (tree `41c8d2aa8478ff8dd69b3d06f559c151795dce31`, unchanged since the PR opened) and the published proof README. Placement: V visible, F fold, P proof folder only, X drop.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/364fee3d6e1fb52d58f4496b9ceb4a33b5f61ff2/proofs/QubesOS__qubes-manager__issue-10433/README.md

| Fact | Place |
|---|---|
| Title stays: `Accept dots in the clone name and search fields [bug:low]` (the commit subject plus the tag). | title |
| Symptom: when a qube's name contains a dot, the Clone qube dialog suggests a name such as `my.vm-clone-1` and then refuses every edit that keeps the dot. Typing a dot in the Qube Manager search box does nothing either. | V |
| Who and when: anyone cloning a qube whose name has a dot. Reported by a user in QubesOS/qubes-issues#10433 (26 Nov 2025); another user found the dot trigger on 19 Feb 2026 and the issue was reopened. | V |
| Cause: qube names may contain dots, but both validators accept only letters, digits, `_` and `-`. `QLineEdit` undoes an edit that makes the text invalid only when the text was valid before, and the clone dialog fills in the suggested name before it sets the validator. So every keystroke that keeps the dot is undone, while typing straight over the preselected name works, which is why the issue looked intermittent. | V |
| Change: add `.` to both validators. | V |
| Why both fields (one clause, only if needed): the search box has the same character class and drops a typed dot, so a dotted qube can't be found by typing its name. When `_` was missing from these validators, marmarta fixed all of them in one commit, the search box included (3f0af4498c17, 2018). | V (one clause) |
| Left out on purpose: the Qube Settings name field has the same pattern, but it is always disabled and renaming goes through a separate dialog without a validator, so changing it would change nothing a user sees. | V (one clause) |
| Verification: Qubes OS 4.3.2, the official qubes-manager 4.3.25-1 package against 4.3.25 plus this commit, built with the package's own spec file; clone a throwaway qube whose name has a dot, click at the end of the suggested name, Backspace seven times, type `copy`. Stock: the name stays `...-clone-1`. With the change: the name becomes `...-copy` and OK creates the clone. In the search box, stock drops the typed dot and the change keeps it. | V |
| Regression with the change: typing over the preselected name still works, a space, `/` and `+` are still refused, and Cancel creates no qube. | V (one sentence) |
| Unit tests: 424 passed, 1 skipped with the change; the two new tests fail on `main`. The repository's CI passed on the merge with `main` (GitLab pipeline 3191005282). | V (one sentence) |
| The commit cherry-picks cleanly to `release4.3` (the issue is labelled affects-4.3). | V (one clause) |
| Screenshots, one pair: before `shots/10433-before-04-edit-refused.png`, after `shots/10433-after-02-name-edited.png` (raw URLs under the proof permalink above). | V |
| Traces: one fold each for before (`logs/run-10433-before.log`), after (`logs/run-10433-after.log`), regression (`logs/regress-10433.log`) and unit tests (`logs/B-tests-only-on-main.log`, `logs/B-full-suite.log`), with the exact commands and output. | F |
| In the folds and the visible text, give the throwaway qubes role names (`e2e-if3.dot` -> `my.vm`, so `e2e-if3.dot-clone-1` -> `my.vm-clone-1` and `e2e-if3.dot-copy` -> `my.vm-copy`; `e2e-if3-a` -> `work`, `e2e-if3-new` -> `work-new`) and leave out the `## host:` boot_id lines. | F |
| Not visible: the nested lab, KVM, KSM, Xen and kernel versions, boot ids, lab host names, lane names; "not tested on bare metal" (it changes nothing for a validator). | X |
| If a maintainer asks for the clone dialog only: the `qube_manager.py` hunk and `test_237_searchbox_dot` come out together. | P |
| Trailer: `Fixes QubesOS/qubes-issues#10433`, then the model line, then `Written with AI assistance.` last. | V |
| Model line (the finding step is left out, a person reported it): `Models used: patch and verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by <the prose step's model>.` | V |

Sources: the commit `5dde992eb9dec686c8a3a5a3f0c3492fa3dd0ac2` (diff in `pr-486-current.patch`), the proof README above, the lane's DECISION.md and council RESPONSES, and the attribution record `RESUBMIT-ATTRIB/attribution.json` (item QubesOS/qubes-manager#486: patch, verification and earlier text by Claude Opus 5.5 in lanes IF3 and JQ-IF3).
