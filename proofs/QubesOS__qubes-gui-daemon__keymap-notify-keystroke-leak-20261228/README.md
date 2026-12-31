# Proof: qubes-guid tells an unfocused qube which keys the user types elsewhere

Finding: a compromised qube can read which keys the user types in other qubes or in dom0. When the pointer enters one of its windows, qubes-guid reads the keys that are down on the whole X server and sends them to the qube. The qube doesn't need the focus. On a live Qubes OS 4.3.2 system an unfocused qube received the keycodes of `s e c r t` typed in another qube. It also received `s` and `Shift+e` typed while a dom0 client held a keyboard grab.

Security grounds: the attacker is a compromised qube with a GUI agent, which can map and move windows like any qube. The boundary is the GUI isolation between qubes and dom0, where a qube should not see what the user types elsewhere. The precondition is that the pointer enters a window of the qube while the user types. The qube can cause that itself, because the X server also sends `EnterNotify` when a window moves under a stationary pointer. The first live run, with the first version of the patch, used such a window. The run on this branch moved the pointer into the window of the observer qube instead. Shown: the keycodes of typed keys reaching an unfocused qube on a live system, also under a keyboard grab, and their absence with the patched `qubes-guid`. Not shown: typing in dom0 (the code reads the same X server and doesn't tell the two apart), a captured password, and a decoder from keycodes to letters. A keycode names a physical key. On the test system the keycodes are 39 for s, 26 for e, 54 for c, 27 for r, 28 for t and 50 for Shift.

Fix: [QubesOS/qubes-gui-daemon#209](https://github.com/QubesOS/qubes-gui-daemon/pull/209), for [QubesOS/qubes-issues#11508](https://github.com/QubesOS/qubes-issues/issues/11508). A search of both repositories before filing found no earlier report of this.

The fix sends a qube every held key only while one of its windows is the X focus window and no other client grabs the keyboard. Otherwise the qube gets only the modifiers, as it did before. `FocusOut` and `XEMBED_FOCUS_OUT` send no key state, so nothing is released when the pointer or the focus leaves a window. This is the design that marmarek asked for [in the review](https://github.com/QubesOS/qubes-gui-daemon/pull/209#discussion_r5108720389).

| Item | Value |
| --- | --- |
| Base | `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6`, `main` of qubes-gui-daemon |
| Commit 1, the fix | `e63003593e280249552cea769c6841027aff4afe`, `gui-daemon/xside.c` and `gui-daemon/xside.h`, tree `da4f9f8989cf89116c0b033f0296aec2106723fd`, [patch](patches/0001-xside-limit-MSG_KEYMAP_NOTIFY-to-modifiers-without-f.patch) |
| Commit 2, the tests | `06adf2dd0acfa381a7f15622db639ee8a2f0d4cd`, two files under `qubesguidaemon/tests/`, [patch](patches/0002-xside-test-which-keys-qubes-guid-reports-to-a-qube.patch) |
| Tree of both commits | `95ecdd7dbf058f206cd6557b26542b8c3a6c861a`, the tree that was tested and reviewed |
| Signing | both commits carry an OpenPGP signature of key `C639016166787AC6` |
| Patched binary | built from the tree of commit 1 (commit 2 doesn't touch `gui-daemon/`) in a Fedora 41 container with gcc 14.3.1 and `-Wall -Wextra -Werror` |
| Stock binary on the live system | `/usr/bin/qubes-guid` of `qubes-gui-dom0-4.3.18-1.fc41` |

Both patches apply to the base and give exactly these two trees. SHA-256 of the two binaries, as printed at the start of the live log:

```text
9eb7fd934585c1495e18e7c419f86bfce5ca1a87b3f07c11577844bc4d0ce60e  /usr/bin/qubes-guid
a8e89d5c90399f46e1108694671b473c90addba7412ee81608acc63915e24966  /tmp/qubes-guid-patched
```

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Live Qubes OS 4.3.2, stock and patched `qubes-guid`, [`logs/live-qubes-4.3.2.log`](logs/live-qubes-4.3.2.log) | the stock binary sends an unfocused qube the keys typed elsewhere, also under a keyboard grab; the patched one sends only modifiers (`Shift_L` in the run), and a focused qube still gets every held key | typing in a dom0 window, a real screen locker, Alt+Tab under the live xfwm4, an application seeing `Shift` on a click, an HVM guest with the stubdomain GUI agent, Windows guests |
| Xvfb tests of the real `xside.c` handlers, [`logs/xvfb-tests.log`](logs/xvfb-tests.log) | the same rules on a minimal setup, also for `XEMBED_FOCUS_IN` and late events, with identical sources and only the fix changed | a real GUI agent, a tray icon docked by one |
| First live run, with the first version of the patch, [`logs/live-qubes-4.3.2-v1-20261228.log`](logs/live-qubes-4.3.2-v1-20261228.log) | the same leak with the stock binary, caused by a window that the qube moved under the pointer | anything about the patch on the branch |

## The live run

The system ran Qubes OS 4.3.2 with `qubes-gui-dom0-4.3.18-1.fc41`, `xfwm4-4.18.0-4.fc41` and Xen 4.19.5. KSM was off in dom0 (`DOM0_KSM=0`), which matters for timing and memory accounting and not for this test.

[`tests/dom0_live_test.py`](tests/dom0_live_test.py) ran in dom0 and printed the log. It is the script of a disposable lab. It unlocks the sessions, turns off the screen saver, grabs the keyboard, and types and clicks on the live display. Before the run and at the end it force-removes qubes by fixed name (`ta-km-*`), whether or not it created them. Don't run it on a real user's dom0. This page keeps it as the record of what ran.

The script created two throwaway qubes without network. The focused qube is the one the user types in, and its one window is `foc-main`. The observer qube stands in for a compromised qube, and its two windows are W1 and W2. The log calls them `ta-km-foc` and `ta-km-obs`. Both use the default template (`fedora-44-xfce`). In dom0 the three windows stand side by side, with `foc-main` between W1 and W2. The script presses keys and moves the pointer through XTest. The run needed an X session with xfwm4 in dom0, the tools `wmctrl` and `xdotool`, and gcc in the template.

The log has three kinds of lines. `VCHAN_MSG_*` lines come from the tap, [`tests/vchan_tap.c`](tests/vchan_tap.c). The tap is a preloaded library in the GUI agent of the observer. It prints one line for every keymap, focus, crossing, key and button message that qubes-guid sends. A keymap line lists the keycodes in the message, or `NONE`. A compromised qube reads the same messages without the tap.

`GUEST_*` lines come from an X client in the observer that owns W1 and W2. It prints key, button and enter events. On button and enter events it also prints whether Shift is down in the guest X server, and on enter events whether `a` is down. Both come from `XQueryKeymap`. `MARK` lines come from the script, which writes one before each step. The guest log has none. The script embeds the tap, the guest client and the focus window as base64 strings, and `base64 -d` shows them.

The stock phase runs five scenarios with the shipped `/usr/bin/qubes-guid`. The script then stops the GUI agent in the observer qube and ends its `qubes-guid`. It starts the patched build with the arguments of the old process, except that it drops `-q` and adds `-f`. The option `-q` lowers the log verbosity, and `-f` keeps the process in the foreground. The script then starts the agent again and runs the same five scenarios. `VERIFIED_PATCHED_PID` and `END_PATCHED_ALIVE` show that the patched build was the running executable after the swap and at the end. `CLEANUP_VERIFIED_TA_KM=NONE` and `RPM_V=CLEAN` show that both throwaway qubes are gone and that the system binary is unchanged.

Scenarios 2 and 3 are the two cases from the review. Each cell shows the first keymap message after the marker.

| # | Scenario | Stock `qubes-guid` | Patched `qubes-guid` |
| --- | --- | --- | --- |
| 1 | `foc-main` has the focus. The user holds `s`, `e`, `c`, `r`, `t` and `Shift+s` in turn while the pointer enters W1, which has no focus | `39`, `26`, `54`, `27`, `28`, then `39,50` | `NONE` five times, then `50` |
| 2 | `foc-main` has the focus. `Shift` goes down, the pointer enters W1, a click follows, `Shift` goes up | `50` | `50` |
| 3 | W1 has the focus and `Shift` goes down. The pointer moves into `foc-main`, which takes the focus, and on into W2. No mouse button is held | `50` when the pointer enters W2, and the guest shows `Shift` down there (`guest_keymap_shift_down=1`) | the same |
| 4 | W1 has the focus, then a dom0 client grabs the keyboard and the X server still reports W1 as the focus window. The user holds `s`, then `Shift+e`, while the pointer enters W1 | `39`, then `26,50` | `NONE`, then `50` |
| 5 | W1 has the focus. `a` is held while the pointer enters W2, then `b` and `x` are typed | `38`, and the guest shows `a` down in W2 (`guest_keymap_a_down=1`); `b` and `x` arrive as key events | the same |

A step can cause more than one keymap message. In scenario 2 the pointer entering W1 sends one, and the click that moves the focus to W1 sends another. Both are `50` in both phases. Apart from the keymap messages, the vchan logs of the two phases are identical, and so are the guest logs. The leak therefore shows in what qubes-guid writes to the vchan, not in what the Linux guest does with it. In scenario 2 the guest X server shows no `Shift` state at the click (`shift_mask=0 guest_keymap_shift_down=0`) with either binary, because the Linux GUI agent only releases keys from a keymap message. That scenario shows what qubes-guid sends, not an effect in a guest application. In scenario 3 a `Shift` that was already down in the qube stays down into W2 (`guest_keymap_shift_down=1`).

The stock binary is the shipped 4.3.18-1 build. The patched binary is built from the branch, which is based on `main`. The command `git log v4.3.18..04fa479dd3b6 -- gui-daemon` lists 13 commits that the shipped build doesn't have. The vchan logs show no difference outside the keymap messages, but only the Xvfb tests compare identical sources with and without the fix.

## Xvfb tests

The tests commit adds a C harness that includes the real `xside.c` and replaces only the vchan write with a printer. A Python test drives it on Xvfb with XTest key events and compares every message sent to the qube. The tests skip themselves when `xvfb-run`, gcc or `pkg-config` is missing. Test 004 sends `XEMBED_FOCUS_IN` to a plain test window, first without and then with the focus. It doesn't dock a real tray icon. The Fedora 41 container had gcc 14.3.1, Xvfb and libasan. Each arm ran `VCHAN_PKG=vchan-xen python3 -m unittest -v qubesguidaemon.tests.test_keymap_notify` there. The KSM state of the container host wasn't recorded, and the tests don't depend on it. All arms are in [`logs/xvfb-tests.log`](logs/xvfb-tests.log).

| Tree | 000 hover | 001 modifiers kept | 002 grab | 003 focused qube | 004 `XEMBED_FOCUS_IN` | 005 late focus event |
| --- | --- | --- | --- | --- | --- | --- |
| Branch, fix and tests | ok | ok | ok | ok | ok | ok |
| Branch with `-Wall -Wextra -Werror -fsanitize=address,undefined` | ok | ok | ok | ok | ok | ok |
| `origin/main` and the new tests | FAIL | ok | FAIL | ok | FAIL | FAIL |
| Fix reverted on the branch, tests kept | FAIL | ok | FAIL | ok | FAIL | FAIL |
| First version of the fix and the new tests | FAIL | FAIL | FAIL | FAIL | FAIL | FAIL |
| Mutant `ma`, no grab check | ok | ok | FAIL | ok | ok | ok |
| Mutant `mb`, no focus-window check | FAIL | ok | ok | ok | FAIL | FAIL |
| Mutant `mc`, grab flag never cleared | ok | ok | FAIL | ok | ok | ok |
| Mutant `md`, no modifiers sent | FAIL | FAIL | FAIL | ok | ok | ok |
| Mutant `me`, `NotifyWhileGrabbed` not counted | ok | ok | FAIL | ok | ok | ok |

On `origin/main` the two passing tests check what has to stay. Modifiers survive leaving a window and the focus loss. A focused qube gets every held key, also when the pointer enters another of its windows.

The sanitizer arm builds with `-Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all`. It runs with `ASAN_OPTIONS=detect_leaks=0`, because the harness exits without freeing its windows, and gave 0 sanitizer reports. Each of the five mutants fails between one and three tests. `black -l80 --check qubesguidaemon` is clean and `git diff --check` finds nothing.

## Residuals

A grab that starts after the pointer enters a window and before qubes-guid handles that event isn't seen, because qubes-guid handles X events later than the server sends them. A key held in the qube when a grab starts stays down in the qube until a later keymap message or a key release clears it, as before the fix. Pointer events still carry the modifier mask, so an unfocused qube can tell whether Shift, Control, Alt or Super is down. With a buffer delay set, qubes-guid reads the focus and the keys when it handles an event, not when the event happened. In the source of the stubdomain agent, a keymap message presses only simple modifiers and releases keys that are absent from it. The fix was not tried with either agent or on `release4.3`.

## Models used

<details><summary>Per-step model table</summary>

| Step | Model |
| --- | --- |
| Finding | Gemini 4 Carbon, in a GUI and window-manager audit |
| Triage | Gemini 4 Neon, then Gemini 4 Carbon after a content-filter error stopped Neon's provider. Carbon wrote the triage notes. |
| First version of the patch and tests | Claude Sonnet 5.6 read the code and the notes at the start of each of two rounds. Two provider errors ended its turns in each round, and Claude Sonnet 5.5 wrote all the code and tests. |
| Review of the first version | The patch went through four versions. GPT 6.3 Astra reviewed the first and the third and returned no review of the second. Gemini 4 Neon reviewed the second, the third and the final one, which it passed. |
| Second version of the patch and tests, after the maintainer's review | Claude Sonnet 5.5 wrote the code and the tests. |
| Review of the second version | GPT 6.3 Astra, in three rounds: the plan, the patch and a final review of the exact tree. The first pass of the final review said shrink with two points, both applied, and the pass on the shipped tree said ship. |
| Live run on Qubes OS 4.3.2 and the keymap tap | An AI session, outside the steps above. Its model is not recorded. |
| The pull request text, the reply, the status note and this page | Claude Sonnet 5.5 wrote them. |
| Review of the text before the live results | Gemini 4 Neon reviewed the first version of the texts. GPT 6.3 Astra reviewed the pull request text, as it stood before the live results were filled in, and the reply, in two rounds that both came back clean. |
| Review of the final texts | GPT 6.3 Astra reviewed this page, the pull request text, the reply and the status note against the logs, the patches and the source. Round 1 caught six precision issues, and Claude Sonnet 5.5 fixed them. Round 2 caught a wrong sentence about the Windows agent, a rationale in the first commit message and the placement of an internal tracking file. Claude Sonnet 5.5 fixed these in Round 3, and GPT 6.3 Astra re-reviewed the result. |

</details>

Written with AI assistance: Gemini 4 Carbon and Neon, Claude Sonnet 5.6/5.5 and GPT 6.3 Astra did the finding, patches, reviews and text, an AI session ran the live checks, with nothing checked by hand.
