# Context for the patch review (EXP-U50-01-FIX, round 2)

Base: QubesOS/qubes-core-qrexec main af105736920a. Branch fix/prompt-wait-while-covered, head 7cfc55601d49e6c64b34dc0aecb6946a5526d41b, tree f201191d2d0bdb4faef18eac5b441e851fa0eea5 (two commits: the fix, then the tests).

## What the maintainer asked for

marmarek on QubesOS/qubes-issues#6768 (comment 7802721912, 17 Dec 10:18 UTC), quoting our proposal "qrexec-policy-agent could restart its one-second wait whenever a qube window covers any part of the prompt":

> If anything, this probably would be a better approach, as it kinda belongs to the protection the timer is already supposed to enforce (to ensure confirmation was intended to that prompt, not something else the user have just seen on the screen).

## Decisions from the plan round (round 1, GPT 6.3 Astra; answered in round-1/RESPONSES.md)

- Option A, scope S1: the check looks at top-level windows (children of the root window) above the prompt's top-level window that carry _QUBES_VMNAME, which qubes-guid sets on every window it creates; override-redirect popups stay root children. Reparented (window-manager framed) qube windows are not checked.
- A popup that is mapped or moved over the prompt and gone again before the next check still restarts the wait (MapNotify and ConfigureNotify events of override-redirect windows; a window already destroyed counts as a possible cover).
- The approval path (can_confirm(), used by _clicked_ok() for OK and Enter) drains the pending events and checks the stack synchronously, so it does not depend on the order of GLib sources; if the check raises, nothing is approved.
- Cancel and Escape keep only the existing focus wait (can_perform_action(), unchanged), so a covered prompt can still be refused.
- Dependency python3-xcffib: GDK can't list override-redirect windows (Gdk.Screen.get_window_stack() reads _NET_CLIENT_LIST_STACKING, managed windows only) and visibility-notify-event is unreliable under compositing. xcffib is what qvm-start-daemon (qubes-core-admin-client) and the idle watcher (qubes-app-shutdown-idle) use for root-window watches; dom0 has it through qubes-core-admin-client and GuiVMs through qubes-gui-daemon. Added to the RPM spec, Debian python3-qrexec, Arch depends, .gitlab-ci.yml and run-tests.

## Test results (Fedora 41 container with the .gitlab-ci.yml packages plus python3-xcffib, xvfb-run ./run-tests)

| tree | result |
|---|---|
| main af105736 | 404 passed |
| commit 1 (fix only) | 404 passed |
| head (fix + tests) | 407 passed |
| main + tests commit only (arm 1) | 3 failed, 26 passed in gtkhelpers.py: test_qube_window_over_prompt and test_qube_window_gone_before_check fail with "AssertionError: True is not false" (OK stays enabled while covered); test_other_windows_over_prompt fails with AttributeError (no can_confirm on main) |
| head with the fix reverted (arm 3) | same 3 failures |

Lint (shared .lint job: black -l80 --check, pylint-3): main, commit 1 and head all exit 0. env TERM=dumb ./run-vim-tests and make -C fuzz test pass on head.

## Package check

A 4.3.15 build with the same fix commit (for the R4.3 end-to-end run) differs from the official signed qubes-core-qrexec-4.3.15-1.fc41 in two files (qrexec_policy_agent.py and the generated man page: build date and Sphinx markup) and one requirement (python3-xcffib). The prompt code is identical in 4.3.15 and main.
