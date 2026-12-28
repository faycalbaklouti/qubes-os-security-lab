# Proof: qubes-guid tells an unfocused qube which keys the user types elsewhere

Finding: a compromised qube can read which keys the user types in other qubes or in dom0. When the pointer enters one of its windows, qubes-guid reads the keys that are down on the whole X server and sends them to the qube. The qube doesn't need the focus. On a live Qubes OS 4.3.2 system an unfocused qube received the keycodes of `s e c r t` and `Shift+s` that the user typed in another qube.

Security grounds: the attacker is a compromised qube with a GUI agent, which can map and move windows like any qube. The boundary is the GUI isolation between qubes and dom0, where a qube should not see what the user types elsewhere. The precondition is a window of the qube under a stationary pointer while the user types, and nothing else. Shown: the keycodes of typed keys reaching an unfocused qube on a live system, and their absence with the patched `qubes-guid`. Not shown: typing in dom0 (the code reads the same X server and doesn't tell the two apart), a captured password, and a decoder from keycodes to letters. A keycode names a physical key. On the test system the keycodes are 39 for s, 26 for e, 54 for c, 27 for r, 28 for t and 50 for Shift.

Fix: [QubesOS/qubes-gui-daemon#PR_NUM](https://github.com/QubesOS/qubes-gui-daemon/pull/PR_NUM), for [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM). A search of both repositories before filing found no earlier report of this.

| Item | Value |
| --- | --- |
| Base | `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6`, `main` of qubes-gui-daemon |
| Commit 1, the fix | `7d6bf1ff55b2d78c0d2ebcf6a26727f3b56151f7`, `gui-daemon/xside.c` only, tree `7125faa6445c6252431863fa0071dc4be33c6854` |
| Commit 2, the tests | `5af77b969986bf3e03af52ba9c1546d624912494`, two files under `qubesguidaemon/tests/` |
| Reviewed tree | `8ef8e0af5a793b502a78eabbf32694080daa19d0`, both commits, unsigned |
| Patched binary | built from commit 1 on Fedora 41 with gcc 14.3.1, the same hash on two builds |
| Stock binary on the live system | `/usr/bin/qubes-guid` of `qubes-gui-dom0-4.3.18-1.fc41` |

SHA-256 of the two binaries, as printed at the start of the live log:

```text
9eb7fd934585c1495e18e7c419f86bfce5ca1a87b3f07c11577844bc4d0ce60e  /usr/bin/qubes-guid
af56600488f2656b2298c3c701ddd3e2acb56c8de7a6602a95445aff15a4bba1  /tmp/qubes-guid-patched
```

The tree is what was built, tested and reviewed. Signing the commits changes their hashes and leaves the tree as it is.

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Live Qubes OS 4.3.2, stock `qubes-guid`, [`logs/live-qubes-4.3.2.log`](logs/live-qubes-4.3.2.log) | an unfocused qube receives the keycodes of keys typed in another qube, one message each time a window of the qube comes under the pointer | typing in dom0, a real password |
| The same run with only that qube's `qubes-guid` swapped for the patched build | the qube gets no keymap on a crossing, only `Shift_L` when the focus comes, and an empty state when it leaves; the same 11 key messages arrive, so typing works | Alt+Tab under a live xfwm4, an HVM guest with the stubdomain GUI agent |
| Xvfb tests of the real `xside.c` handlers, Fedora 41 container | the same on a minimal setup, also under a keyboard grab and for docked windows, with the patch passing 6 of 6 and `origin/main` 0 of 6 | a real GUI agent |
| Xvfb with the real xfwm4 4.18.0 | Alt+Tab, also with events read late and with `events_max_delay` 20 ms, sends one empty state after the focus message | a live Qubes OS window manager |

## The live run

The system ran Qubes OS 4.3.2 with `qubes-gui-dom0-4.3.18-1.fc41`, `xfwm4-4.18.0-4.fc41` and Xen 4.19.5. KSM was off in dom0, which matters for timing and memory accounting and not for this test. The log starts from the date line and the package list. It has two phases on the same two qubes, `ta-km-victim` and `ta-km-attacker`, which are throwaway qubes the script created and removed. The names are the test's own, and `ta-km-attacker` stands in for the compromised qube.

1. The tap [`tests/vchan_tap.c`](tests/vchan_tap.c) sits in `ta-km-attacker` and wraps the vchan read of that qube's GUI agent. That agent is the Linux one, `/usr/bin/qubes-gui`. The tap writes one line per keymap, focus, crossing and key message from qubes-guid. A compromised qube sees the same messages without the tap.
2. Stock phase: a window of `ta-km-victim` has the focus, and the script types s, e, c, r, t and Shift+s there. The log shows one keymap message per key that lists the key held in the other qube. The log then shows `39,50` twice after the focus mark, once when the pointer enters and once when the focus arrives.
3. Patched phase: the script replaces only the qubes-guid of `ta-km-attacker`. It starts the patched binary with the arguments of the old process, and the log shows the running executable before and after. The same typing gives crossing messages and no keymap message. The focus gives `keycodes=50`, and the loss of focus gives `keycodes=NONE`.

The focus stayed on `ta-km-victim` in both phases (`FOCUSED_AFTER_ATTACK`). Both throwaway qubes are gone at the end of the log (`POST_CLEAN_TA_VMS=NONE`). The log contains the terminal's color escape codes as the script printed them, and the driver script that moved the window of `ta-km-attacker` under the pointer is not in the folder. The log shows its effect, two `VCHAN_MSG_CROSSING` lines for every typed key.

In this copy of the log, neutral text stands in for the script's internal job label: the patched binary is `/tmp/qubes-guid-patched` and the end marker is `LIVE_RUN_COMPLETE`. Six lines differ from the original, and nothing else changed.

## Xvfb tests

Commit 2 adds a C harness that includes the real `xside.c` and replaces only the vchan write with a printer. A Python test drives it on Xvfb with XTest key events and compares every message sent to the qube. The Fedora 41 container had gcc 14.3.1, Xvfb and libasan. The tests skip themselves when Xvfb, gcc or the X development files are missing. Full output: [branch](logs/xvfb-tests-branch.log), [branch with sanitizers](logs/xvfb-tests-branch-asan-ubsan.log) and [`origin/main` with the new tests](logs/xvfb-tests-origin-main.log).

| Tree | 000 hover | 001 grab | 002 modifiers, loss | 003 destroyed window | 004 xembed | 005 grab, late events |
| --- | --- | --- | --- | --- | --- | --- |
| Branch, fix and tests | ok | ok | ok | ok | ok | ok |
| Branch with `-Wall -Wextra -Werror -fsanitize=address,undefined` | ok | ok | ok | ok | ok | ok |
| `origin/main` and the new tests | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL |
| Fix reverted on the branch, tests kept | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL |

There were 0 sanitizer reports. Ten mutants of the fix each fail between one and four tests. Examples are a keymap sent again on enter, all held keys sent at focus in, a release at a grab, and no release after focus out. The existing Python suite passes (9 of 9) and `black -l80 --check qubesguidaemon` is clean. A full RPM build of the spec at the branch tip made all eight packages.

## Residuals

If the user releases a key during a keyboard grab that ends on the same qube window, the key stays down in the qube until the next focus change or until it is typed again. Before the patch, the next enter event released it. A modifier held across a round trip to another window is released at focus loss. The stubdomain agent restores it at the focus message, and the Linux agent at the next key press. A stubdomain agent no longer presses held modifiers when the pointer enters an unfocused window. With a buffer delay set, a buffered focus event reads the modifiers when it runs, and never other keys. Key, button and motion events still carry the modifier mask to the qube under the pointer, so an unfocused qube can tell whether Shift, Control, Alt or Super is down. The same `EnterNotify` block is on `release4.3` at another line, and the patch was not tried there.

## Models used

<details><summary>Per-step model table</summary>

| Step | Model |
| --- | --- |
| Finding | Gemini 4 Carbon, in a GUI and window-manager audit |
| Triage | Gemini 4 Neon, then Gemini 4 Carbon after a content-filter error stopped Neon's provider. Carbon wrote the triage notes. |
| Patch and tests, two rounds | Claude Sonnet 5.6 read the code and the notes at the start of each round. Two provider errors ended its turns in each round, and Claude Sonnet 5.5 wrote all the code and tests. |
| Review of the patch | The patch went through four versions. GPT 6.3 Astra reviewed the first and the third and returned no review of the second. Gemini 4 Neon reviewed the second, the third and the final one, which it passed. |
| Live run on Qubes OS 4.3.2 and the keymap tap | An AI session, outside the steps above. Its model is not recorded in their transcripts. |
| This page, the issue and the pull request text | Claude Sonnet 5.6 read the sources and checked the facts, with four refusals in the first round and two provider errors in the second. Claude Sonnet 5.5 wrote and revised every file. |
| Review of the text | Gemini 4 Neon, of the first version. This text applies its findings. |

</details>

Written with AI assistance: Gemini 4 Carbon and Neon, Claude Sonnet 5.6/5.5 and GPT 6.3 Astra did the finding, triage, patch, review and text, an AI session ran the live check, unchecked by hand.
