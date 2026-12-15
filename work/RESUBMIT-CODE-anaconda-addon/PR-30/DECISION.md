# QubesOS/qubes-anaconda-addon#30: keep

Decision: keep the code and the commit exactly as they are on the PR (head `10761f1d38a72fb4e28b0c4fc748de4ecdbb5215`, tree `51f5b22529273bfb2925b467ab387565e5f9703c`). No new commit, no push. The only thing to redo is the PR body, written again from FACTS.md by the prose step.

Written by Claude Opus 5.5 on 15 Dec 2026, the model the writer gate chose while Fable 5.2 access is constrained. Claude Fable 5.2 reached the same decision in this lane on 14 Dec. It wrote the change again from `main` and got a file byte-identical to the PR head (sha256 `b47816b7...`).

## What the PR changes

The graphical initial setup's Qubes OS screen shows "Automatically accept USB keyboard" under "Use a qube to hold all USB controllers". When the user leaves the screen, `QubesOsSpoke.apply()` copies every check box into the Initial Setup service, one assignment per option, but it had no assignment for this box. So the service kept its start value, `bool(usb_keyboards_detected)`, whatever the user ticked. The PR adds the missing assignment, written like the mouse line above it.

## Owner note (C1.2)

1. Owner: `QubesOsSpoke.apply()` in `org_qubes_os_initial_setup/gui/spokes/qubes_os.py`, the one place where the GUI writes the user's choices to the service (`self.qubes_data`, a `CamelCaseWrap` around the D-Bus proxy). `refresh()` already reads this option back into the box (line 695).
2. Existing helpers reused: `QubesChoiceBase.get_selected()` (the box's tick, False while the box is greyed out) and `CamelCaseWrap` (maps `allow_usb_keyboard` to the D-Bus property `AllowUsbKeyboard`). The service side already exists and needs no change: the `AllowUsbKeyboard` property, `allow_usb_keyboard` in `QubesData.bool_options`, and the `pillar.qvm.usb-keyboard` state in `service/tasks.py`.
3. Sibling entry points: the line just above saves the mouse box. The text-mode spoke saves every boolean option through one loop over `bool_options` and shows no keyboard box, so it keeps the service value. A kickstart `%addon` sets the option through `service/kickstart.py` without the GUI.
4. Places this patch changes: one statement in `apply()`, which is 3 lines as black wraps it at 88 columns.

## Checks against the rules

| Rule | Result |
|---|---|
| C0.2-C0.6 allowed to send | Security fix, tag `sec:mid` kept (grounds in FACTS.md). Fixes QubesOS/qubes-issues#11408 (labels C: installer, P: default, affects-4.3, pr submitted). Not a duplicate: ours is the only PR for it. |
| C0.3 / C6.3 reviews | No maintainer review or comment. ryrona2 (not a member) asked about the parentheses on 12 Dec. Our reply explained black's wrap and ryrona2 answered "Okay." on 13 Dec. Nobody asked for a change, so there is no reply_file. |
| C1.1 current main | `main` is still `d19b7de` (git fetch, 15 Dec 10:45 UTC). The stock file on `main` and on the 4.3.2 ISO is the same (sha256 `7935a4e0...`). |
| C1.4 general fix | The flaw has no sibling: every other option on the screen has its save line, and the text-mode spoke saves all boolean options in a loop. |
| C2.1 / C2.2 style | Same idiom as the mouse line. Black's default 88 columns wraps the 90-character line exactly as in the diff. `py_compile` is clean. CI runs no linter. |
| C3.1 size | 3 changed non-test lines (one statement). No smaller change fixes it. |
| C3.3 behaviour | Nothing beyond the bug: the saved value is now the tick the user sees. A greyed-out box (sys-usb unticked) saves as off, which is `get_selected()`'s existing rule for every box; the mouse box behaves the same. |
| C3.7 duplication | `self.qubes_data.allow_usb_keyboard =`: 0 places on base, 1 on head. `choice_allow_usb_keyboard.get_selected()`: 0 on base, 1 on head. No second place does the job. |
| C4.1 / C4.3 tests | The repository has no test suite and no fixtures (guide: "Fixtures: none"; CI only builds and installs the RPM), so the PR adds no test. Verification is the RPM built as shipped plus a live first boot. |
| C4.2 three arms | Live: the proof's stock run is the reverted arm, because the reverted tree's file is byte-identical to `main` and the ISO. Internal stub harness: base 3 failed / 4 passed, head 7 passed, reverted 3 failed / 4 passed (`logs/harness-three-arms.txt`). |
| C4.4 built as shipped | Proof at tracker commit `608db4e`: Qubes OS 4.3.2 from the signed ISO, an RPM built from `d19b7de` plus this commit (its `qubes_os.py` is the PR head's bytes), stock versus patched first boot with a USB keyboard detected, and the box-left-ticked regression run. |
| C4.6 CI | GitLab pipeline 3190551200 on merge commit `52cb49a8`: sources, build, install and repro all passed (`logs/ci-pipeline-3190551200.txt`). |
| C5.1 commit message | `style-check --kind commit-msg`: 0 failures, 0 warnings. I re-read its 6 `[low]` INFO prompts: the message is accurate, and changing it would mean force-pushing a signed commit without changing the tree. |
| C5.2 / C5.3 history, identity | One commit. Author and committer are faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, with no trailer. Signed with C639016166787AC6. |
| C5.5 shape review | See "Shape round" below. |
| C6.4 size | No revision, so the shortstat against `main` stays 1 file changed, 3 insertions(+). |

## Options considered

1. Keep the commit as it is. Chosen: it is the smallest change, in the function that owns the state and in the file's idiom, and the proof covers these exact bytes.
2. Rewrite `apply()` as a loop over `QubesData.bool_options`, like the text-mode spoke. Rejected: it rewrites a dozen lines that aren't the bug, and the GUI's widget names don't map one to one onto option names (`choice_usb` saves `usbvm`, `check_advanced` saves `skip`, `choice_install_whonix` feeds `templates_to_install`).
3. Also add a keyboard box to the text-mode spoke. Rejected for this PR: that is a missing feature, not this bug. The text-mode screen never offered the choice, so it keeps the default (tracker note 1).
4. Also repair systems already installed with the bug, whose policy stays `allow`. Out of scope: initial setup runs once, and those systems need a manual policy change (tracker note 2, and a limitation line in FACTS.md).

## Not part of this decision

- The PR body has 485 visible words, against the repository's merged-PR median of 11.5 and p75 of 31.5 (guide section 6). The prose step rewrites it from FACTS.md.
- `release4.2` has the same missing line, but Qubes OS 4.2 has been unsupported since 2026-06-21 (doc.qubes-os.org supported releases), so no backport.

## Shape round

`council.py --kind shape`, item RESUBMIT-CODE-anaconda-addon-30, round 1, on tree `51f5b225`. The record is on the lab host at `COUNCIL/RESUBMIT-CODE-anaconda-addon-30/round-1/` (SUMMARY.md, RESPONSES.md, TREE.txt). RESULT: clean, 3 valid critiques, 0 blocking points, all three `ship`.

- GPT 6.3 Astra (OpenAI) and Gemini 4 Neon (Google), two families other than the code's author: ship, nothing to remove.
- The slot configured for Claude Fable 5.2 was answered by Claude Opus 5.5 after a provider fallback. That is the author's own model, so it counts only as an extra read: ship.
- RESPONSES.md answers every point. No code change. The greyed-out-box side effect goes into FACTS.md X2 and X3, and the text-mode gap is tracker note 1 (TRACKER-NOTES.md).

`style-check --kind shape` (15 Dec 11:00 UTC): 0 failures, 0 warnings, tree `51f5b225`, 3 changed non-test lines, review gap 49.4 h (INFO only). `git diff --shortstat d19b7de 10761f1d` is 1 file changed, 3 insertions(+), before and after the round.
