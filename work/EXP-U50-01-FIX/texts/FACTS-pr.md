# Facts for the PR body (QubesOS/qubes-core-qrexec, new PR against main)

Title: Restart the prompt's wait when a qube window covers it [sec:mid]
(the first commit's subject plus the tag; the kind and priority are the ones judged for the finding on #6768)

Commits: 1) the fix (agent change, python3-xcffib in the RPM spec, Debian python3-qrexec, Arch depends, .gitlab-ci.yml and run-tests); 2) the tests. The commit messages are in the diff given to the writer.

## Visible text: security grounds, what breaks, cause, change

- Security grounds, first: a compromised qube can cover the dom0 qrexec confirmation prompt for its own call with an override-redirect popup, such as a menu, while the prompt keeps the keyboard focus. qubes-guid raises such popups above other windows. The user's next Enter then approves the call to the preselected target of a prompt they can't see, so the qube gets past the decision the user makes in dom0. It needs an `ask` rule with `default_target=` for a call the qube can make (installs with sys-usb have one for `qubes.InputMouse`, and Whonix ships three for `@dispvm`), and an Enter at least one second after the prompt took the focus. Shown on Qubes OS 4.3.2 with stock packages and a test rule for `qubes.Filecopy`: Enter approved the fully covered, focused prompt in 10 of 10 trials.
- Cause: the one-second wait in `FocusStealingHelper` starts again only when the prompt's focus changes, so a window stacked over the prompt doesn't count.
- Change: OK and Enter stay disabled while a qube window outside a window manager frame, such as a popup, covers any part of the prompt. The wait starts again once that window is gone, also when it came and went between two checks. Cancel and Escape keep only the focus wait, so a covered prompt can still be refused.
- Why this design: marmarek preferred it on QubesOS/qubes-issues#6768, since it "belongs to the protection the timer is already supposed to enforce".
- What a maintainer would weigh: the agent now follows the stack of top-level windows with xcffib, because GTK can't list override-redirect windows; dom0 and GUI domains already have python3-xcffib. A qube window that stays over the prompt keeps OK disabled until it goes away or the user moves the prompt.

## Testing and verification (the bold fold), plain sentences

- Where: bare-metal Qubes OS 4.3.2, Xfce, qubes-gui-daemon 4.3.20. The prompt code is the same in v4.3.15 and main, so the run compared the official signed qubes-core-qrexec-4.3.15-1.fc41 with a 4.3.15 build carrying the fix commit, which cherry-picks cleanly. The two packages differ only in the agent module, the generated man page and the python3-xcffib requirement.
- Before and after (21 trials per package, a qube popup over the screen centre, Enter 1.5 s after the prompt took the focus): official 4.3.15 approved all 10 covered prompts, and an Enter 0.4 s after the popup went away approved all 5 times. The patched build approved none of the 10 covered prompts, where Escape then refused the call; it ignored the Enter 0.4 s after the popup went away and approved with the Enter at 1.5 s, 5 of 5.
- Normal use: with no popup, Enter approved and Escape refused in both packages, 3 of 3 each. The agent's open file descriptors were the same before and after each package's trials.
- Unit tests: `xvfb-run ./run-tests` passes on main (404) and on this branch (411). The seven new tests fail on main and with the fix reverted. The shared lint job passes.
- Not tested: KDE Plasma and other window managers with this change, the device attachment prompt (it uses the same class), a GUI domain.
- Full logs and whole-screen captures: PROOF_URL

## Trace folds (decisive lines only; copy these three blocks verbatim below the Testing and verification fold, each in its own plain <details>)

Fold 1, summary "Before: official qubes-core-qrexec 4.3.15, one trial of each kind": a code block with the line `# in dom0: bash scripts/run.sh (e2e/summary.txt)` followed by the placeholder line FOLD_BEFORE_LINES

Fold 2, summary "After: 4.3.15 with this change, one trial of each kind": a code block with the same first line followed by the placeholder line FOLD_AFTER_LINES

Fold 3, summary "Unit tests": a code block with these lines:

```
$ xvfb-run ./run-tests   # Fedora 41, the .gitlab-ci.yml packages plus python3-xcffib
main:                         404 passed
this branch:                  411 passed
main + the tests commit:      7 failed
this branch, fix reverted:    7 failed
```

## Trailer

- QubesOS/qubes-issues#6768 (a bare line: the issue asks for more than the prompt)
- Written with AI assistance: Claude Opus 5.5 found the problem, wrote the change, the tests and the test harness and ran them on a bare-metal Qubes OS 4.3.2 system, Gemini 4 Neon and Gemini 4 Carbon verified the finding, WRITER_MODEL wrote this text, GPT 6.3 Astra reviewed the plan, the patch, the final tree and this text, and nothing was checked by hand.
