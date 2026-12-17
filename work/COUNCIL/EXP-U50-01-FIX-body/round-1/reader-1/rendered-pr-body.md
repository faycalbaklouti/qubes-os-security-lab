A compromised qube can cover the dom0 confirmation prompt for its own qrexec call with an override-redirect popup and bypass dom0 confirmation. On stock Qubes OS 4.3.2 with a test `ask` rule for `qubes.Filecopy`, Enter approved the fully covered, focused prompt in all 10 trials.

qubes-guid raises such popups above other windows, while the prompt keeps the keyboard focus. Only a focus change restarts the one-second wait. The user's next Enter approves the call to the preselected target without them seeing the prompt. The qube needs an `ask` rule with `default_target=` for a call it can make. Installs with sys-usb have one for `qubes.InputMouse`, and Whonix ships three for `@dispvm`. Enter must come at least one second after the prompt gains focus.

OK and Enter now stay disabled while a qube window outside a window manager frame covers any part of the prompt. The wait restarts when the window is gone, even if it came and went between checks. Cancel and Escape keep only the focus wait, so a covered prompt can still be refused. marmarek preferred this approach on QubesOS/qubes-issues#6768.

GTK can't list override-redirect windows, so the agent now follows the stack of top-level windows with xcffib. dom0 and GUI domains already have python3-xcffib. The user can move the prompt clear of a persistent qube window.

[collapsed: Testing and verification]

[collapsed: Before: official qubes-core-qrexec 4.3.15, one trial of each kind]

[collapsed: After: 4.3.15 with this change, one trial of each kind]

[collapsed: Unit tests]

QubesOS/qubes-issues#6768

Written with AI assistance: Claude Opus 5.5 found the problem, wrote the change, the tests, the test harness and this text and ran the tests on a bare-metal Qubes OS 4.3.2 system, Gemini 4 Neon and Gemini 4 Carbon verified the finding, GPT 6.3 Astra reviewed the plan, the patch, the final tree and this text, and nothing was checked by hand.
