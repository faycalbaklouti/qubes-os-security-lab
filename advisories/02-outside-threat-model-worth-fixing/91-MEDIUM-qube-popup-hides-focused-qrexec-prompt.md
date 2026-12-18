# Xfce in dom0: a qube's popup can hide the focused qrexec prompt, and Enter still approves it

Security grounds: the attacker is a compromised qube that starts a qrexec call, which dom0 asks the user to confirm under a rule that preselects the target. Such rules use `ask` with `default_target=`, and some ship with Qubes OS, such as the mouse rule for sys-usb and three Whonix rules. The qube controls its own windows, including override-redirect popups such as menus, which the GUI daemon shows above other windows unless the qube's `gui-override-redirect` feature is `disabled`. On Xfce in dom0, such a popup can cover the whole prompt while the prompt keeps the keyboard focus. The user's next Enter then approves the call with the preselected target, if it comes at least one second after the prompt took the focus and nothing was typed before it. So the qube gets past the user's decision in the prompt. The published test used stock Qubes OS 4.3.2 packages and a test rule for `qubes.Filecopy`. In the virtual machine, Enter approved the fully covered, focused prompt in 10 of 10 trials, and the file reached the target qube.

| | |
|---|---|
| **Classification** | Tracker: folder `02`, MEDIUM (`sec:mid`), below this tracker's QSB bar: the qube needs a rule that preselects a target, and the user must press Enter at the right moment. Of the rules that ship with Qubes OS, the sys-usb rules weren't tested, and the one run through a Whonix rule isn't published. |
| **Affected version** | Qubes OS 4.3.2 with Xfce, the default desktop, with `qubes-gui-daemon` 4.3.20, `qubes-core-qrexec-dom0` 4.3.15 and `xfwm4` 4.18.0 in dom0. KDE Plasma has its own [advisory 90][adv90], and the [audit notes][notes] cover i3, AwesomeWM and an interface qube. Other versions were not tested. |
| **How it was proven** | Live: the same scripted test ran on Qubes OS 4.3.2 on bare metal and in a KVM virtual machine. The [proof][proof] has the per-trial logs, two full-screen captures and the scripts. |
| **Verified fix** | None. Turning popups off for the qube kept the prompt in view in 10 of 10 trials (see [Workaround](#workaround)). |
| **Upstream** | Reported on 17 December 2026 as a [comment][c6768-report] on the open feature request [qubes-issues#6768][i6768], "Forbid qube windows from overlaying trusted menus". The same day marmarek [answered][c6768-answer] that restarting the prompt's one-second wait whenever a qube window covers it "probably would be a better approach". |

## Impact

An approval runs the call as if the user had picked the preselected target and clicked OK. The rule determines what the qube gains:

| Rule | Source | Effect of approval |
|---|---|---|
| `qubes.InputMouse * sys-usb dom0 ask default_target=dom0` | the sys-usb Salt state, when the mouse action is left at its default, `ask` | a mouse from sys-usb in dom0 |
| `qubes.InputKeyboard * sys-usb dom0 ask default_target=dom0` | the same state, when the keyboard action is set to `ask`; its default is `deny` | a keyboard from sys-usb in dom0 |
| `qubes.OpenInVM`, `qubes.OpenURL` and `qubes.StartApp` from `@tag:anon-vm` to `@dispvm`, with `default_target=@dispvm` | the Whonix policy file `80-whonix.policy` | a new disposable that opens the Whonix qube's file, link or program |
| `ask` rules with `default_target=@adminvm` for a USB keyboard, mouse or tablet | Qubes Global Config, when the user sets that device to ask | that device from the USB qube in dom0 |
| `qubes.Filecopy * untrusted-test @default ask default_target=vault-test` | a user-written rule for the published test | in the test, the file reached the target qube |

The device attachment prompt uses the same window and preselects the only eligible qube. It wasn't tested.

The user may not see the prompt at all. In the captures taken at the Enter press, one thing shows that the prompt is there: its taskbar entry, "Operation execution". A popup shown before the call stayed above the prompt when the prompt opened. A popup shown right after the prompt took the focus covered it as well.

| Setting | Popup shown | Prompt fully covered at Enter | Prompt focused at Enter | Call approved |
|---|---|---|---|---|
| stock | before the call | 5 of 5 | 5 of 5 | 5 of 5 |
| stock | after the prompt took the focus | 5 of 5 | 5 of 5 | 5 of 5 |
| popups disabled | before the call | 0 of 5 | 5 of 5 | 5 of 5 |
| popups disabled | after the prompt took the focus | 0 of 5 | 0 of 5 | 0 of 5 |

The table shows the virtual machine run. Enter was pressed 1.4 s after the prompt took focus. With popups disabled, the third row shows approvals of a visible prompt. The bare-metal run approved all 10 copies. Its checker measured the prompt fully covered and focused in 8 trials and crashed in the other 2, whose policy logs still show the approval.

## Am I affected?

In dom0, list rules that preselect a target:

```sh
grep -rnE '^[^#]*default_target=' /etc/qubes/policy.d/
```

You may be affected if it lists an `ask` rule. Each qube that such a rule names as a caller can try this. Then check whether popups are allowed for such a qube, and the default for all qubes:

```sh
qvm-features <qube> gui-override-redirect
qvm-features dom0 gui-default-override-redirect
```

Popups are allowed unless the qube's own setting, or the default when the qube has none, is `disabled`. The grep doesn't show device attachment prompts, which preselect the qube as described above.

## Workaround

Disable popups for each caller named by such a rule, then restart that qube:

```sh
qvm-features <qube> gui-override-redirect disabled
qvm-shutdown --wait <qube>
qvm-start <qube>
```

On Xfce, the prompt stayed visible in all 10 trials. When the popup came first, it was a normal window, and the prompt opened above it with the focus, in plain view. When the popup came after the prompt, it took the focus, and Enter went to the qube instead of the prompt. The qube's menus and tooltips also open as normal windows. Their behaviour wasn't tested. This workaround was tested on Xfce only.

Removing `default_target=` from an `ask` rule also stops it. The prompt then waits until the user picks a target, and Enter alone doesn't approve it, as with the rules behind qvm-copy and qvm-open-in-vm. The sys-usb Salt state rewrites the input rules each time it runs.

## Verify

```sh
qvm-features <qube> gui-override-redirect
grep override_redirect /var/run/qubes/guid-conf.$(qvm-prefs <qube> xid)
```

After the restart, expect `disabled` from the first command and `override_redirect = "disabled";` from the second.

## Fix state

In [qubes-issues#6768][i6768], Demi Marie Obenour proposed in 2021 that app qube windows must not overlay trusted windows that ask to stay above others. Marek Marczykowski-Górecki called it "a good idea", since the GUI daemon already keeps qube popups below screen lockers. The [audit notes][notes-prs] explain why the open pull requests qubes-gui-daemon#193 and #201 don't change this case.

## Technical details

| What happens | Code |
|---|---|
| `default_target=` selects the target when the prompt opens, so OK is ready as soon as the guard ends | [`_set_initial_target()`][agent-target] in the policy agent |
| OK stays off until the prompt has had the focus for one second. The wait starts again only when the focus changes, not on key presses | [`FocusStealingHelper`][agent-guard] and its [focus handler][agent-focus], created with one second [here][agent-guard-use] |
| The prompt asks the window manager to keep it above other windows. A popup isn't managed by the window manager, so this doesn't put the prompt over it | [`set_keep_above(True)`][agent-above] |
| The GUI daemon raises each new popup of a qube to the top, unless a screen locker it knows by name is on screen | [`handle_map()`][xside-map] and [`should_keep_on_top()`][xside-top] in `xside.c` |
| With `gui-override-redirect` set to `disabled`, the daemon makes every window of the qube a normal window | [`validate_override_redirect()`][xside-or] |
| The sys-usb Salt state writes the input rules with `ask default_target=dom0` for each action set to `ask` | [`qvm/sys-usb.sls`][sysusb] |
| The Whonix policy asks with `default_target=@dispvm` | [`80-whonix.policy`][whonix] |
| Qubes Global Config writes `ask` rules with `default_target=@adminvm` for USB input devices | [`RuleTargetedAdminVM`][gc-admin], used for [these services][gc-usb] |
| The device attachment prompt is a subclass of the qrexec prompt, and it preselects the only qube that can take the device | [`AttachmentConfirmationWindow`][devagent] and [`default_target`][devtarget] |

Upstream commits checked on 17 December 2026.

## What was not tested

- A call from sys-usb through its input rules, a call through the Global Config rules, and the device attachment prompt.
- How the menus and tooltips of the qube behave with the workaround, and the default for all qubes, `gui-default-override-redirect`.
- Wayland, and other Qubes versions.
- KDE Plasma, which [advisory 90][adv90] covers.

The audit also ran the test on i3, AwesomeWM and an interface qube, and once through the Whonix rule for `qubes.OpenURL`. The [audit notes][notes] report these unpublished results.

[proof]: ../../proofs/QubesOS__qubes-issues__6768-prompt-under-qube-popup/README.md
[notes]: ../../docs/audits/exp-u50-2026-12-14.md
[notes-prs]: ../../docs/audits/exp-u50-2026-12-14.md#what-the-second-check-changed
[adv90]: 90-MEDIUM-OPTIN-kde-plasma-dom0-qube-popup-hides-focused-qrexec-prompt.md
[i6768]: https://github.com/QubesOS/qubes-issues/issues/6768
[c6768-report]: https://github.com/QubesOS/qubes-issues/issues/6768#issuecomment-7793523233
[c6768-answer]: https://github.com/QubesOS/qubes-issues/issues/6768#issuecomment-7802721912
[agent-target]: https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qrexec/tools/qrexec_policy_agent.py#L420
[agent-guard]: https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qrexec/tools/qrexec_policy_agent.py#L304-L349
[agent-focus]: https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qrexec/tools/qrexec_policy_agent.py#L315-L322
[agent-guard-use]: https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qrexec/tools/qrexec_policy_agent.py#L539
[agent-above]: https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qrexec/tools/qrexec_policy_agent.py#L532
[xside-map]: https://github.com/QubesOS/qubes-gui-daemon/blob/4d8c2519ec7037d4cf7199404505418d343e401d/gui-daemon/xside.c#L3865-L3873
[xside-top]: https://github.com/QubesOS/qubes-gui-daemon/blob/4d8c2519ec7037d4cf7199404505418d343e401d/gui-daemon/xside.c#L3727-L3757
[xside-or]: https://github.com/QubesOS/qubes-gui-daemon/blob/4d8c2519ec7037d4cf7199404505418d343e401d/gui-daemon/xside.c#L2268-L2270
[sysusb]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/qvm/sys-usb.sls#L99-L121
[whonix]: https://github.com/QubesOS/qubes-core-admin-addon-whonix/blob/cc2b3689c8e0b1f7776dd377043887e4b9302dff/qubes-rpc-policy/80-whonix.policy#L35-L45
[gc-admin]: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/5c645d07f79f9ec9066492085612fa9ce7ca7a82/qubes_config/global_config/policy_rules.py#L220-L247
[gc-usb]: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/5c645d07f79f9ec9066492085612fa9ce7ca7a82/qubes_config/global_config/usb_devices.py#L133-L137
[devagent]: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/5c645d07f79f9ec9066492085612fa9ce7ca7a82/qui/tools/qubes_device_agent.py#L104
[devtarget]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/ext/utils.py#L234-L241

Models used: finding and audit tests by Claude Opus 5.5, second check by Gemini 4 Neon and Gemini 4 Carbon, proof runs by Claude Opus 5.5 and GPT 6.3 Astra, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
