A compromised qube can cover the dom0 confirmation prompt for its own qrexec call with an override-redirect popup and bypass dom0 confirmation. On stock Qubes OS 4.3.2 with a test `ask` rule for `qubes.Filecopy`, Enter approved the fully covered, focused prompt in all 10 trials.

qubes-guid raises such popups above other windows, while the prompt keeps the keyboard focus. Only a focus change restarts the one-second wait. The user's next Enter approves the call to the preselected target without them seeing the prompt. The qube needs an `ask` rule with `default_target=` for a call it can make. Installs with sys-usb have one for `qubes.InputMouse`, and Whonix ships three for `@dispvm`. Enter must come at least one second after the prompt gains focus.

OK and Enter now stay disabled while a qube window outside a window manager frame covers any part of the prompt. The wait restarts when the window is gone, even if it came and went between checks. Cancel and Escape keep only the focus wait, so a covered prompt can still be refused. marmarek preferred this approach on QubesOS/qubes-issues#6768.

GTK can't list override-redirect windows, so the agent now follows the stack of top-level windows with xcffib. dom0 and GUI domains already have python3-xcffib. The user can move the prompt clear of a persistent qube window.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with Xfce. The prompt code matches main, so I compared official qubes-core-qrexec 4.3.15 with the same version built with the fix. A qube popup covered the screen centre. Enter came 1.5 s after the prompt gained focus. The official package approved all 10 covered prompts. The patched build approved none, and Escape then refused the call. An Enter 0.4 s after the popup went away approved 5 of 5 times before the change and was ignored after it. With no popup, Enter approved and Escape refused in both packages. `xvfb-run ./run-tests` passes on this branch, and the seven new tests fail on main. I didn't test KDE Plasma or other window managers, the device attachment prompt, or a GUI domain. Full logs and whole-screen captures: PROOF_URL

</details>

<details><summary>Before: official qubes-core-qrexec 4.3.15, one trial of each kind</summary>

```
# e2e/summary.txt: one line per trial of scripts/run.sh in dom0
stock/before-1: 100% covered and focused at Enter, prompt closed after it; policy: allowed to vault-test; vault-test got: testfile.txt
stock/after-1: 100% covered and focused at Enter, prompt closed after it; policy: allowed to vault-test; vault-test got: testfile.txt
stock/gone-1: prompt covered, then the popup was gone; Enter 0.4 s after the popup was gone: prompt closed; policy: allowed to vault-test; vault-test got: testfile.txt
stock/none-1: 0% covered and focused at Enter, prompt closed after it; policy: allowed to vault-test; vault-test got: testfile.txt
stock/none-escape-1: 0% covered and focused at Escape, prompt closed after it; policy: denied; vault-test got: nothing
```

</details>

<details><summary>After: 4.3.15 with this change, one trial of each kind</summary>

```
# e2e/summary.txt: one line per trial of scripts/run.sh in dom0
fix/before-1: 100% covered and focused at Enter, prompt open after it, then closed by Escape; policy: denied; vault-test got: nothing
fix/after-1: 100% covered and focused at Enter, prompt open after it, then closed by Escape; policy: denied; vault-test got: nothing
fix/gone-1: prompt covered, then the popup was gone; Enter 0.4 s after the popup was gone: prompt open; Enter 1.5 s after the popup was gone: prompt closed; policy: allowed to vault-test; vault-test got: testfile.txt
fix/none-1: 0% covered and focused at Enter, prompt closed after it; policy: allowed to vault-test; vault-test got: testfile.txt
fix/none-escape-1: 0% covered and focused at Escape, prompt closed after it; policy: denied; vault-test got: nothing
```

</details>

<details><summary>Unit tests</summary>

```
$ xvfb-run ./run-tests   # Fedora 41, the .gitlab-ci.yml packages plus python3-xcffib
main:                         404 passed
this branch:                  411 passed
main + the tests commit:      7 failed
this branch, fix reverted:    7 failed
```

</details>

QubesOS/qubes-issues#6768

Written with AI assistance: Claude Opus 5.5 found the problem, wrote the change, the tests, the test harness and this text and ran the tests on a bare-metal Qubes OS 4.3.2 system, Gemini 4 Neon and Gemini 4 Carbon verified the finding, GPT 6.3 Astra reviewed the plan, the patch, the final tree and this text, and nothing was checked by hand.
