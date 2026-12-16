# QubesOS/qubes-anaconda-addon#30: keep

Decision: keep the code and the commit exactly as they are on the PR. That is head `10761f1d38a72fb4e28b0c4fc748de4ecdbb5215` with tree `51f5b22529273bfb2925b467ab387565e5f9703c`, one commit on `main` `d19b7de1a14db30e59918a16077499faa7c2bb16`. No new commit and no push. The queue item is a `pr-keep`: only the body changes, written again by `prose_writer.py` from `FACTS.md`, and the proof page gets its per-step model list.

Written by Claude Opus 5.5 on 16 Dec 2026, as the code author, in lane RESUBMIT-V3-anaconda-addon. Opus 5.5 is the writer gate's choice while Fable 5.2 access is constrained (`family.note`, `/srv/lanes/.fable.state`). It reuses the keep decision of held item RESUBMIT-CODE-anaconda-addon-30 (15 Dec) after checking each of its facts again on the current branch, below.

## State read on 16 Dec

| What | Value | Source |
|---|---|---|
| `main` | `d19b7de` ("version 4.3.4"), unchanged since 10 Sep | `git ls-remote https://github.com/QubesOS/qubes-anaconda-addon` at 01:55 UTC |
| PR head | `10761f1d`, the only commit, parent `d19b7de` | same, `refs/pull/30/head` |
| tree | `51f5b225` | `git rev-parse origin/pr30^{tree}` |
| author, committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer, signed with C639016166787AC6 | `git log --format=... -1` |
| reviews, comments | no maintainer review or comment. One thread by ryrona2 (not a member): "Unnecessary extra level of parentheses. Remove?", our answer, "Okay." at 2026-12-13T09:30:06Z (review submitted 09:30:07Z). No issue comments. | GitHub snapshot taken 2026-12-16T00:55:17Z |
| CI | GitLab pipeline 3190551200 on merge commit `52cb49a8` (PR head into `d19b7de`): `prep:sources`, `build:host-fc41`, `install:host-fc41`, `repro:host-fc41` all `success` (12 Dec 21:18 UTC) | GitLab API, read 16 Dec |
| compile | `python3 -m py_compile` on every `.py` file at the head: clean (Python 3.12.3) | this lane |
| other open PRs | #27, #28 and #29 each merge cleanly with #30 | `git merge-tree --write-tree`, 16 Dec |

Nobody asked for a change, so there is no reply and no `reply_file`.

## What the PR changes

The graphical initial setup's Qubes OS screen shows "Automatically accept USB keyboard" under "Use a qube to hold all USB controllers". When the user leaves the screen, `QubesOsSpoke.apply()` copies every check box into the Initial Setup service, one assignment per box, but the keyboard box had no assignment. So the service kept its start value `bool(usb_keyboards_detected)` (`service/qubes.py:116`), whatever the user ticked. The PR adds the missing assignment, written like the mouse line above it: one statement, three lines as black wraps it at 88 columns.

## Owner note (C1.2)

1. Owner: `QubesOsSpoke.apply()` in `org_qubes_os_initial_setup/gui/spokes/qubes_os.py`, the one place where the graphical screen writes the user's choices to the service. `refresh()` already reads this option back into the box (line 695).
2. Reused: `QubesChoiceBase.get_selected()` (the tick, False while the box is greyed out, lines 79-84) and `CamelCaseWrap`, which maps `allow_usb_keyboard` to the D-Bus property `AllowUsbKeyboard` (`service/qubes_interface.py:170-175`). The service side needs no change: `QubesData.bool_options` lists the option (`service/kickstart.py:48`), `QubesInitialSetup.properties` exposes it over D-Bus (`service/qubes.py:72`), and `service/tasks.py:262-263` turns it into `pillar.qvm.usb-keyboard`.
3. Siblings: the line above saves the mouse box the same way. The text-mode spoke saves every boolean option through one loop over `bool_options` (`tui/spokes/qubes_os.py:207-208`) and has no keyboard box. A kickstart `%addon` sets the option in `service/kickstart.py` without either screen.
4. Places this patch changes: one statement in `apply()`.

## Duplication counts (C3.7)

- `self.qubes_data.allow_usb_keyboard =`: 0 places on base, 1 on head.
- `choice_allow_usb_keyboard.get_selected()`: 0 on base, 1 on head.
- `self.qubes_data.allow_usb_mouse =`: 1 on base, 1 on head.

No other place in the tree writes the option from a screen (`git grep allow_usb_keyboard origin/pr30`).

## Tests and commits (C4.7)

The repository has no test suite and no fixtures. Its CI only builds, installs and checks the reproducibility of the RPM (guide: "Fixtures: none"). So there is no test to move out of the fix commit, and the PR stays one commit. A test harness for GTK spokes would be new machinery that CI doesn't run (C3.2), so none is added. The single commit builds and passes the repository's CI on its own (pipeline 3190551200 above).

`git diff --shortstat d19b7de 10761f1d`: 1 file changed, 3 insertions(+), before and after this lane (same commit).

## Proof that still holds

The 12 Dec end-to-end proof (tracker commit `608db4e1`) installed Qubes OS 4.3.2 from the signed ISO and compared the ISO's package with an RPM built from `d19b7de` plus this commit. The patched RPM's `qubes_os.py` has sha256 `b47816b7a87e1bd7aeee0c43a06ea3c26a5d11c281f96fe2e9d8883bc9a7e12b`, the same as the PR head's file today. The stock file, `7935a4e0...`, is `main`'s file today. No other file differs between `main` and the head. So the proof covers these exact bytes, and the brief says not to redo a proof that still holds; no new lab run.

## Checks against the rules

| Rule | Result |
|---|---|
| C0.2-C0.6 allowed to send | Security fix (grounds in FACTS.md). Fixes QubesOS/qubes-issues#11408. Not a duplicate: ours is the only PR for it, and no other queue item for #30 is open (the 15 Dec items are held). |
| C0.3 / C6.3 reviews | No maintainer review. ryrona2's question was answered and closed with "Okay.". Nothing asked for, nothing owed. |
| C1.1 current main | `main` is `d19b7de`, the base of the PR and the source of the tested stock file. |
| C1.4 general fix | No sibling has the flaw: every other box on the screen has its line, and the text-mode spoke saves all boolean options in its loop. |
| C2.1 / C2.2 style | Same idiom as the mouse line. Black's default 88 columns wraps the 90-character line exactly as in the diff. CI runs no linter. |
| C3.1 size | 3 changed non-test lines, one statement. No smaller change fixes it. |
| C3.3 behaviour | The saved value is now the tick the user sees. A greyed-out box (sys-usb unticked) saves as off, which is `get_selected()`'s rule for every box; the mouse box behaves the same. |
| C4.1-C4.4 tests and proof | No fixtures, so no unit test. Built as shipped (RPM) and run on a fresh 4.3.2 install, stock and patched, plus the box-left-ticked regression run. |
| C5.1 commit message | `style-check --kind commit-msg`: 0 failures, 0 warnings (`logs/style-commit-msg.txt`). |
| C5.2 / C5.3 history, identity | One commit, our identity, no trailer. |
| C5.5 shape review | Council round 1 on tree `51f5b225`, below. |
| C6.4 size | No revision; the shortstat stays 1 file changed, 3 insertions(+). |
| shape check | `style-check --kind shape`: 0 failures, 0 warnings, tree `51f5b225` (`logs/style-shape.txt`). |

## Options considered

1. Keep the commit as it is. Chosen. It is the change I would write as this repository's maintainer: the smallest one, in the function that owns the state, in the file's idiom, and the proof covers its bytes.
2. Rewrite `apply()` as a loop over `QubesData.bool_options`, like the text-mode spoke. Rejected: it rewrites a dozen lines that aren't the bug, and the graphical widgets don't map one to one onto option names (`choice_usb` saves `usbvm`, `check_advanced` saves `skip`, `choice_install_whonix` feeds `templates_to_install`).
3. Add a keyboard box to the text-mode spoke too. Rejected for this PR: that screen never offered the choice, so it is a missing feature, not this bug (tracker note 1 of the 15 Dec lane).
4. Repair systems already installed with the bug. Out of scope: initial setup runs once. The limitation goes into the body, and the manual fix is a tracker note (note 2 of the 15 Dec lane).

## Shape round

`council.py --kind shape`, item RESUBMIT-V3-anaconda-addon-PR-30, round 1, on tree `51f5b225` (`TREE.txt` in the round folder). Result: `RESULT: clean`, 1 valid critique, 0 blocking points, `VERDICT: ship`. The critic was GPT 6.3 Astra (actual model `gpt-6.3-astra`), a family other than the code author's (Claude Opus 5.5). It listed no hunk, branch or test to delete and no change beyond the bug. Its five answers and mine are in the round's `RESPONSES.md`, and the round folder holds `TREE.txt` with `51f5b22529273bfb2925b467ab387565e5f9703c`. Records: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-anaconda-addon-PR-30/round-1/`.
