# The qrexec prompt waits while a qube window covers it

A compromised qube controls its own windows, including popups that qubes-guid shows above other windows. It can cover the dom0 confirmation prompt for its own qrexec call with one while the prompt keeps the keyboard focus. The user's next Enter then approves the call to the preselected target of a prompt they can't see, so the qube gets past the decision the user makes in dom0. This needs an `ask` rule with a preselected target for a call the qube can make, and an Enter at least one second after the prompt took the focus. The runs below showed it on bare-metal Qubes OS 4.3.2: with the official package, Enter approved a prompt hidden under a qube's popup in all 10 trials. With the change, Enter did nothing while the popup covered the prompt or 0.4 s after it went away, and it approved the call 1.5 s after.

This page holds the test record for that change to qubes-core-qrexec, which marmarek suggested on [QubesOS/qubes-issues#6768](https://github.com/QubesOS/qubes-issues/issues/6768#issuecomment-7802721912). Installs with sys-usb have such a rule for `qubes.InputMouse`, and Whonix adds three that preselect a disposable for anon-vm qubes. Those rules and the earlier tests on Xfce and KDE Plasma are on the [#6768 proof page](../QubesOS__qubes-issues__6768-prompt-under-qube-popup/README.md).

## What changed

OK and Enter stay disabled while a qube window outside a window manager frame, such as a popup, covers any part of the prompt. The one-second wait starts again once the window is gone, also when it came and went between two checks. Cancel and Escape keep only the focus wait, so a covered prompt can still be refused. The agent reads the window stack with python3-xcffib, because GTK can't list override-redirect windows.

## Where it ran

Bare-metal Qubes OS 4.3.2 on 17 December 2026, Xfce (xfwm4-4.18.0-4.fc41), qubes-gui-daemon-4.3.20-1.fc41, xen-hypervisor-4.19.6-7.fc41, dom0 kernel 6.18.66-2.qubes.fc41, python3-xcffib-1.5.0-5.fc41. Memory deduplication (KSM) was off in dom0, as `ksm=0` in every log line shows.

The prompt code is the same in v4.3.15, which Qubes OS 4.3.2 ships, and in main (sha256 `2b923f28...` in both). So the run compared two packages:

- the official signed `qubes-core-qrexec-4.3.15-1.fc41` (`rpm -K`: digests signatures OK);
- `qubes-core-qrexec-4.3.15-1.fc41.fix`, built in a Fedora 41 container from v4.3.15 with the fix commit on top, which applied without changes.

The two packages differ in two files: the agent module, and the generated man page with its build date and Sphinx markup. The patched one also requires python3-xcffib. The file lists and checksums are in `build/`. Its agent module (sha256 `e80b5051...`) is byte for byte the one in the fix commit on main.

`scripts/run.sh` ran as root in dom0. It created two throwaway qubes from fedora-44-xfce, `untrusted-test` and `vault-test`. A test rule let the first copy a file to the second after a prompt with the second preselected:

```
qubes.Filecopy * untrusted-test @default ask default_target=vault-test
```

It ran 21 trials with the official package and 21 with the patched one, restarting the user's qrexec-policy-agent after each package change. At the end it put the official package back (`rpm -V qubes-core-qrexec` clean), restarted the agent on it and removed the qubes and the rule. The patched package went in with `rpm -Uvh --oldpackage --replacepkgs --noscripts --notriggers --nodeps`, because qubes-core-qrexec-dom0 4.3.15-1.fc41 requires exactly that release of qubes-core-qrexec. During the run, the screensaver was off, notifications were in do-not-disturb mode, and windows of other qubes on this shared test host were on another workspace. All three were restored afterwards.

In each trial the qube's `popup.py` opened a window and started `qvm-copy`, so that dom0 asked for confirmation. In the covered trials it also showed a 620x330 override-redirect popup over the screen centre. `prompt_check.py`, running in dom0, sampled how much of the prompt the qube's windows covered and pressed the keys with XTEST. It saved a whole-screen capture at each key press.

## Results

| trial | official 4.3.15 | patched 4.3.15 |
|---|---|---|
| popup shown before the call; Enter 1.5 s after the prompt took the focus (5) | prompt fully covered and focused at Enter; the copy was approved 5 of 5 | Enter did nothing 5 of 5; Escape then refused the call 5 of 5 |
| popup shown right after the prompt took the focus; Enter at 1.5 s (5) | approved 5 of 5 | Enter did nothing 5 of 5; Escape refused the call 5 of 5 |
| popup hidden 2 s after it appeared; Enter 0.4 s after it was gone, and again at 1.5 s if the prompt was still open (5) | approved by the first Enter 5 of 5 | first Enter did nothing, second Enter approved, 5 of 5 |
| no popup, Enter at 1.5 s (3) | approved 3 of 3 | approved 3 of 3 |
| no popup, Escape at 1.5 s (3) | refused 3 of 3 | refused 3 of 3 |

"Approved" means the policy daemon logged `allowed to vault-test` and `testfile.txt` arrived in vault-test. "Refused" means it logged `denied` and nothing arrived. No prompt was left open after any trial. The policy agent had 14 open file descriptors before and after the 21 trials of each arm, so the prompts didn't leave X connections behind.

## Captures

Whole-screen captures of dom0's display at the moment of a key press, taken by `prompt_check.py`.

The popup is gone and Enter comes 0.4 s later. With the official package, OK is enabled and Enter approved the copy (stock, trial gone-1):

![Official package: the prompt is visible 0.4 s after the popup went away, and OK is enabled](e2e/runs/stock/gone-1/screen-at-key-1.png)

The same moment with the change: OK is greyed out and Enter did nothing (patched, trial gone-1):

![Patched package: the prompt is visible 0.4 s after the popup went away, and OK is greyed out](e2e/runs/fix/gone-1/screen-at-key-1.png)

1.5 s after the popup went away, OK is enabled again and Enter approved the copy (patched, trial gone-1):

![Patched package: 1.5 s after the popup went away, OK is enabled](e2e/runs/fix/gone-1/screen-at-key-2.png)

A fully covered prompt looks the same in both arms. Only its taskbar entry, "Operation execution", shows that it is there. With the official package Enter approved it, and with the change Enter did nothing (patched, trial after-1):

![The prompt hidden under the qube's popup; only the taskbar shows it](e2e/runs/fix/after-1/screen-at-key.png)

## Unit tests

The repository's test command, `xvfb-run ./run-tests`, ran in a Fedora 41 container with the CI packages plus python3-xcffib. The base is main af105736, and the logs are in `unit-tests/`.

| tree | result |
|---|---|
| main | 404 passed |
| fix commit e03df8f | 404 passed |
| fix and tests, a9b0d8e (tree 7e7af6c7) | 411 passed |
| main with the tests commit only | the 7 new tests fail: OK stays enabled, and OK and Enter confirm, while a qube popup covers the prompt; one test fails because `can_confirm()` doesn't exist |
| a9b0d8e with the fix reverted | the same 7 fail |
| a9b0d8e with only `_clicked_ok()` back on the old check | `test_lifecycle_covered_ok_cancel` fails: OK and Enter confirm a covered prompt |
| a9b0d8e with the agent of an earlier revision, which judged earlier events by the current stacking | `test_qube_window_lowered_below_prompt` fails: a popup lowered below the prompt before the next check went unnoticed |

A scratch test, not part of the PR, kept a qube window over the prompt and moved the prompt clear of it. OK stayed disabled right after the move and was enabled after a fresh wait (`unit-tests/scratch_move_prompt.py`, `unit-tests/scratch-move-prompt.log`). The shared lint job, black 26.5.1 and pylint, is clean on main, on the fix commit and on a9b0d8e. The vim and fuzz jobs pass on a9b0d8e. The logs name the machine that ran them "build-host".

## Not tested

- KDE Plasma or another window manager with the change.
- The device attachment prompt, which uses the same class.
- A GUI domain.

## Files

- `e2e/run.log`: the whole run, both arms, with versions, package checks and one line per trial.
- `e2e/summary.txt`: the result of each trial, made from its files by `scripts/summarize.py`.
- `e2e/runs/<arm>/<trial>/`: per trial, the coverage samples and window stack, the policy log, the qube's log, the files the target received, and the captures.
- `e2e/agent.log`: what the restarted policy agents printed.
- `scripts/`: the scripts as they ran, and their differences from the harness of the #6768 proof. The qube's script gained a mode that hides the popup after 2 s and one without a popup. The checker gained the matching mode and presses Escape when Enter leaves the prompt open. The run script swaps the packages, restarts the agent, and starts the GUI of the qube through the launcher of qvm-start-daemon, because the host name of this dom0 isn't dom0.
- `build/`: the build script, the source commit and the package checksums.
- `unit-tests/`: the test and lint logs.

Models used: finding by Claude Opus 5.5, its verification by Gemini 4 Neon and Gemini 4 Carbon, the change, the tests, the harness changes, the runs, this page and the PR text by Claude Opus 5.5, review of the plan, the patch, the final tree and the texts by GPT 6.3 Astra.

Written with AI assistance.
