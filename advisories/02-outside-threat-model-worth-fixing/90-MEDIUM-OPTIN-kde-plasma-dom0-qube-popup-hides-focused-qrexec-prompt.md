# KDE Plasma in dom0: a qube's popup can hide the focused qrexec prompt, and Enter still approves it

Security grounds: the attacker is a qube that makes a qrexec call which dom0 asks the user to confirm, under a rule that preselects the target. Such rules use `ask` with `default_target=`. The qube controls its own windows, including override-redirect popups such as menus, and it may place them above every other window unless its `gui-override-redirect` feature is `disabled`. With KDE Plasma on X11 as the dom0 desktop, KWin gives the confirmation prompt the keyboard focus in two cases. One is the first prompt since the policy agent, the dom0 program that shows the prompts, started. The other is a prompt that opens right after the user allowed another one, and, by the second run's diagnostics, probably also one after a denied prompt. The qube can then cover the whole prompt with a popup while the prompt keeps the focus, and an Enter that the user meant for the qube approves the call with the default target. That defeats the prompt, which is how dom0 asks the user whether one qube may use a service in another. Precondition: KDE Plasma in dom0 instead of the default Xfce, a matching rule, popups allowed for that qube (the default), and the user pressing Enter while the popup is up. In tests on Qubes OS 4.3.2 in a virtual machine, Enter approved the hidden prompt in 10 of 10 runs when KWin had focused it. When KWin had not focused it, Enter approved it in 0 of 5 runs.

| | |
|---|---|
| **Classification** | Folder `02`, MEDIUM (`sec:mid`): KDE in dom0 is opt-in, and the qube needs a matching rule and a key press from the user. The second run widened the trigger and raised the rating from `sec:low` to `sec:mid`. |
| **Affected version** | Qubes OS 4.3.2 with KDE Plasma 6.4.4 on X11 (`kwin-x11`, `plasma-workspace-x11`), `kde-settings-qubes` 6.2.0-3, `qubes-gui-daemon` 4.3.20 and `qubes-core-qrexec-dom0` 4.3.15. Other versions were not tested. |
| **How it was proven** | Live on a Qubes OS 4.3.2 test system in a KVM virtual machine, with KDE installed in dom0 as the Qubes KDE guide describes: 33 scripted prompt runs, with the dom0 screen captured 8 times a second. A second run on another such system checked focus and stacking with X11 and GTK3 diagnostics and re-read the first run's logs and frames. |
| **Verified fix** | None. Turning popups off for the qube kept the prompt in view in 2 of 2 runs (see [Workaround](#workaround)). |
| **Upstream** | Not reported separately. It is one case of the open feature request [qubes-issues#6768][i6768], "Forbid qube windows from overlaying trusted menus". |

See the [proof][proof] for logs, scripts and screenshots, and the [audit notes][notes] for other findings.

## Impact

An approval runs the call as if the user had picked the default target and clicked OK. What the qube gains depends on the rule:

| Rule | Where it comes from | What an approval gives |
|---|---|---|
| `qubes.InputMouse * sys-usb dom0 ask default_target=dom0` | written by the `sys-usb` Salt state when the mouse action is left at its default, `ask`; the second run found it on its test system | a mouse from `sys-usb` in dom0 |
| `qubes.OpenInVM`, `qubes.OpenURL` and `qubes.StartApp` from `@tag:anon-vm` to `@dispvm`, `ask default_target=@dispvm` | the Whonix policy file `80-whonix.policy` | a new disposable that opens the Whonix qube's file, link or program |
| `qubes.Filecopy * untrusted @default ask default_target=vault` | the rule used in the test; users write such rules themselves | in the test, the file from `untrusted` arrived in `vault` |

No run tested a call from `sys-usb` or from a Whonix qube.

The user may never see the prompt. Of the 10 hidden approvals, 7 have no captured frame that shows it. In the other 3, one frame shows it before the popup covers it. In the second run's diagnostics, a popup that was already on screen before the prompt opened stayed above it, so even that one frame need not appear.

| Case | Runs | Approved by Enter |
|---|---|---|
| First prompt since the policy agent started, popup over it | 5 | 5 |
| Prompt right after the user allowed another prompt, popup over it | 5 | 5 |
| Later prompt, focus left on the qube's window, with or without a popup | 5 | 0 |
| Prompt in view, no popup | 1 | 1, as intended |
| Rule without `default_target=`, Enter pressed | 2 | 0, the prompt waited for a choice |

The second run tested GTK3 windows in place of real prompts. Closing a first window with Escape, Cancel or the title-bar close button updated the X11 user time just as OK did. So a prompt that follows a denied prompt should get the focus too, but no run tried this with real prompts.

Of the window types tested, only override-redirect windows hid the prompt. A normal window of the qube, a window that asks to stay above others and a fullscreen window all stayed below it (3 of 3 runs). A click on the covered OK button lands on the popup and leaves the prompt waiting (1 run). The prompt also keeps OK off until it has had the focus for one second, and starts that second again whenever the focus changes. That guard stopped an Enter 0.3 s after the focus (1 run). In the 10 hidden approvals, the Enter came 2.5 s after the focus, while the prompt was still hidden and focused.

## Am I affected?

In a dom0 terminal:

```sh
pgrep -a kwin_x11
grep -rn 'default_target=' /etc/qubes/policy.d/
```

You may be affected if KWin is running and the second command lists a rule that asks with a default target. Then check each qube that such a rule lets call, and the default for all qubes:

```sh
qvm-features <qube> gui-override-redirect
qvm-features dom0 gui-default-override-redirect
```

Popups are allowed unless the qube's own setting, or the default when the qube has none, is `disabled`.

## Workaround

The first two stopped it in tests with the real prompt. The third was tested only with test windows.

1. Turn popups off for each qube that such a rule names as a caller, then restart the qube: `qvm-features <qube> gui-override-redirect disabled`. The prompt stayed in view in 2 of 2 runs. The qube's own menus and tooltips are popups too, so they become normal windows and may misbehave. The runs didn't check them. `qvm-features dom0 gui-default-override-redirect disabled` sets the default for all qubes, a form that wasn't tested.
2. Remove `default_target=` from `ask` rules. The prompt then waits until the user picks a target, and Enter alone doesn't approve it (2 of 2 runs, without a popup).
3. Set KWin's focus stealing prevention to High (System Settings, Window Management, Window Behavior, Focus). In the second run's diagnostics, High kept the focus away from new test windows in 4 of 4 cases, and Medium didn't.

## Verify

```sh
qvm-features <qube> gui-override-redirect
grep -rn 'default_target=' /etc/qubes/policy.d/
kreadconfig6 --file kwinrc --group Windows --key FocusStealingPreventionLevel
```

Expect `disabled` from the first command for each qube you changed, only rules you accept from the second, and `3` from the third if you set High in KWin.

## Fix state

No fix exists. [qubes-issues#6768][i6768] asks for the general protection, that qube windows never cover trusted dom0 windows, so nothing was filed again.

## Technical details

| What happens | Code |
|---|---|
| `default_target=` selects the target when the prompt opens, so OK is ready as soon as the guard ends | `_set_initial_target()` in [`qrexec_policy_agent.py`][agent-target], qubes-core-qrexec 4.3.15 |
| OK stays off until the prompt has had the focus for one second, and the wait starts again on each focus change | [`FocusStealingHelper`][agent-guard], created with one second [here][agent-guard-use] |
| The window's own key handler acts only on Escape; OK is declared `can_default` and `receives_default` | [`_key_pressed()`][agent-keys], [`RPCConfirmationWindow.glade`][glade] |
| The GUI daemon keeps a qube's override-redirect flag unless popups are disabled for that qube or the window would cover most of the screen | [`validate_override_redirect()`][xside], qubes-gui-daemon 4.3.20 |
| `gui-override-redirect` on the qube, or else `gui-default-override-redirect` on dom0, selects `allow` or `disabled` | [`retrieve_gui_daemon_options()`][startd] and the [option list][startd-opts], qubes-core-admin-client 4.3.36 |
| The `sys-usb` Salt state writes the mouse rule with `ask default_target=dom0` when the mouse action is `ask`, its default | [`qvm/sys-usb.sls`][sysusb], qubes-mgmt-salt-dom0-virtual-machines 4.3.19 |
| The Whonix policy asks with `default_target=@dispvm` | [`80-whonix.policy`][whonix], qubes-core-admin-addon-whonix 4.3.7 |

## What was not tested

- KWin's focus stealing prevention at High with the real prompt.
- A prompt that follows a denied prompt, with real prompts.
- A call from `sys-usb` or from a Whonix qube through the rules above.
- Turning popups off for all qubes at once, and the qube's own menus with popups off.
- KDE Plasma on Wayland, real hardware, and other KDE or Qubes versions.
- Xfce, the default desktop, which a separate audit covers.

[proof]: ../../proofs/QubesOS__qubes-desktop-linux-kde__kde-plasma-dom0-checks/README.md
[notes]: ../../docs/audits/exp-u65-2026-12-15.md
[i6768]: https://github.com/QubesOS/qubes-issues/issues/6768
[agent-target]: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/qrexec/tools/qrexec_policy_agent.py#L420-L441
[agent-guard]: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/qrexec/tools/qrexec_policy_agent.py#L304-L345
[agent-guard-use]: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/qrexec/tools/qrexec_policy_agent.py#L539
[agent-keys]: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/qrexec/tools/qrexec_policy_agent.py#L386-L394
[glade]: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/qrexec/glade/RPCConfirmationWindow.glade#L117-L123
[xside]: https://github.com/QubesOS/qubes-gui-daemon/blob/0542143e1bafbab52230feb8bed8433d86672ff2/gui-daemon/xside.c#L1993-L2056
[startd]: https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/tools/qvm_start_daemon.py#L198-L213
[startd-opts]: https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/tools/qvm_start_daemon.py#L114
[sysusb]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/823040c351e11457354cc77341d99be059f5213c/qvm/sys-usb.sls#L99-L121
[whonix]: https://github.com/QubesOS/qubes-core-admin-addon-whonix/blob/a844012ac47819f9f3315cd72e5e8da3f4eb357a/qubes-rpc-policy/80-whonix.policy#L35-L45

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
