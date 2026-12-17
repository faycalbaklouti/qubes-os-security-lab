# A qube popup can hide the qrexec confirmation prompt while the prompt keeps the focus

A compromised qube can hide the dom0 qrexec confirmation prompt under an override-redirect popup while the prompt keeps the keyboard focus. The user's next Enter then approves the call with the preselected target of the prompt, while the prompt is still hidden. I reproduced this on Qubes OS 4.3.2 with stock packages, Xfce and a test rule that preselects a target. A separate test showed the same on KDE Plasma. This page holds the evidence for the comment on [QubesOS/qubes-issues#6768](https://github.com/QubesOS/qubes-issues/issues/6768).

## Security grounds

The attacker is a compromised qube that can show windows. It needs no window open beforehand, and showing the popup needs no root in the qube. It gets past the user's decision in the dom0 prompt, which decides whether a qrexec call from that qube runs.

It works for `ask` rules with `default_target=` for a call the qube can make. The user also has to press Enter at least one second after the prompt took focus, without typing anything else first, because the prompt ignores its buttons for that first second.

Installs with sys-usb have this rule in `/etc/qubes/policy.d/50-config-input.policy`, and sys-usb can make the call at any time:

```
qubes.InputMouse * sys-usb dom0 ask default_target=dom0
```

The tests on this page didn't make that call, but approving it would let sys-usb send mouse events to dom0. Whonix adds three rules that preselect `@dispvm` for anon-vm qubes. The rules behind qvm-copy and qvm-open-in-vm don't preselect a target, so Enter does nothing there. The popup does carry the border colour of the qube.

## Am I affected?

List the rules with a preselected target in dom0:

```
grep -rnE '^[^#]*default_target=' /etc/qubes/policy.d/
```

For each `ask` rule it prints, a compromised qube in its source column can try this.

## Workaround

Turn the override-redirect windows of the qube into normal windows, then restart the qube:

```
qvm-features <qube> gui-override-redirect disabled
qvm-shutdown --wait <qube>
qvm-start <qube>
```

Check that the running GUI daemon took the setting:

```
grep override_redirect /var/run/qubes/guid-conf.$(qvm-prefs <qube> xid)
```

It prints `override_redirect = "disabled";`. Menus and tooltips of that qube then open as normal windows. This workaround was tested on Xfce only, in run 2 below.

On KDE Plasma, focus stealing prevention set to High kept new dialogs from getting the focus in a test with plain GTK dialogs. The setting is under System Settings, Window Management, Window Behavior. It wasn't tested with the real prompt.

## What was shown

### Xfce, stock packages (run 2)

Run 2 ran on stock Qubes OS 4.3.2 with Xfce, with qubes-gui-daemon-4.3.20-1.fc41, qubes-core-qrexec-dom0-4.3.15-1.fc41 and xfwm4-4.18.0-4.fc41 in dom0. It ran in a KVM virtual machine, with KSM off in dom0 and on in the KVM host, because both bare-metal test systems were busy with other tests. Memory deduplication doesn't change window stacking or focus. The popup was shown either before the call or right after the prompt took focus, in five trials each. The checker pressed Enter 1.4 s after the prompt took focus.

| Setting | Popup shown | Prompt fully covered at Enter | Prompt focused at Enter | Copy approved |
|---|---|---|---|---|
| stock | before the call | 5 of 5 | 5 of 5 | 5 of 5 |
| stock | after the prompt took focus | 5 of 5 | 5 of 5 | 5 of 5 |
| gui-override-redirect disabled | before the call | 0 of 5 | 5 of 5 | 5 of 5 |
| gui-override-redirect disabled | after the prompt took focus | 0 of 5 | 0 of 5 | 0 of 5 |

With stock packages, Enter approved the hidden prompt in every trial, and the file reached vault-test. With `gui-override-redirect disabled`, the prompt was never covered. When the popup came first, the prompt took the focus and stayed in view, so the user could see what Enter approved. When the popup came after the prompt, the popup took the focus as a normal window. Enter then went to the qube, and the prompt stayed open until the cleanup closed it with Escape.

`xfce/run-2/trials.txt` has one line per trial. `xfce/run-2/run.log` has the package versions, the shipped rules with a preselected target as read from this system, and the setup. The test system's desktop session had no GUI launcher running, so `run.sh` started the GUI daemon of untrusted-test itself with `qvm-start-daemon untrusted-test`, as the log shows.

### The same test on bare metal (run 1)

Run 1 ran the stock arm on a bare-metal Qubes OS 4.3.2 with the same dom0 packages and KSM off. All 10 copies were approved. In 8 trials the checker measured the prompt fully covered and focused at the Enter press. In the other 2, `before-3` and `before-4`, the checker of that run crashed, because it kept the window id the prompt had before xfwm4 framed it. Their `policy.log` shows the copies were still approved. The fixed checker in `scripts/` looks the prompt up again once it has the focus.

The workaround arm of run 1 stopped after one trial per mode. With the popup shown first, the prompt stayed visible and focused, and Enter approved it. With the popup shown after the prompt, the popup took the focus and the prompt stayed open. The script then waited for good on the copy command, which waited for the prompt. Run 2 closes a prompt left open with Escape. The `policy.log` files of run 1 also list other calls of the qube, such as `qubes.GetDate` after its restart.

Both captures below come from run 1 and show the whole screen at the Enter press. In the first, only the taskbar entry "Operation execution" shows that the prompt is there:

![Stock packages: the qube popup covers the prompt, and only its taskbar entry shows](media/stock-prompt-hidden-under-qube-popup-at-enter.png)

In the second, with `gui-override-redirect disabled`, the popup is a normal window and the prompt is on top of it:

![Workaround: the qube popup is a normal window and the prompt is on top](media/workaround-prompt-visible-above-qube-window-at-enter.png)

### KDE Plasma 6.4 on X11

A separate test ran on KDE Plasma 6.4.4 with KWin on X11, in a KVM virtual machine with KSM off in dom0 and on in the KVM host. It used a similar rule, `qubes.Filecopy * untrusted @default ask default_target=vault`. When KWin gave the prompt the focus, Enter approved the covered prompt in 10 of 10 trials. Three were the first prompt after the agent started, in trials f01 to f03. Two were the first prompt after the user had clicked the qube window, in f07 and f08. Five were a second prompt right after the user had approved the first one in plain view, in c01 to c05. When KWin marked the prompt as demanding attention instead of focusing it, Enter approved none of 5 trials (n01 to n05).

Three controls behaved as expected. Enter 0.3 s after the focus did nothing (f04). Enter approved an uncovered prompt normally (f05). With a rule that has no preselected target, Enter did nothing either (f06). Each line of the `kde/approvals-*.txt` files lists the prompt states, the keys, how much of the prompt was covered at each key, the policy decisions and the files that reached the target qube.

Two more checks on KDE used plain windows instead of the prompt. A qube override-redirect window stayed above a dom0 keep-above window whether it was mapped before or after it, while the dom0 window kept the focus. The data is in `kde/stacking-check.json`. With plain GTK dialogs, closing a first dialog gave the next dialog the focus at the focus stealing prevention levels Low, the default, and Medium. This held for Escape, Cancel and the close button of the title bar, but not when the user clicked another window in between. At High, no dialog got the focus. The data is in `kde/focus-check-gtk-dialogs.json`. So denying a first prompt probably hands the focus to a second prompt too, but that wasn't run with the real prompt.

### Where to look in the code

The prompt ignores Enter and its buttons until it has had the focus for one second. That is `FocusStealingHelper` in [qrexec_policy_agent.py](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qrexec/tools/qrexec_policy_agent.py#L304-L349). The prompt also asks the window manager to keep it above other windows ([line 532](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qrexec/tools/qrexec_policy_agent.py#L532)). An override-redirect window isn't managed by the window manager, so that request doesn't put the prompt over it.

qubes-guid handles a message from the qube once a full header has arrived ([xside.c](https://github.com/QubesOS/qubes-gui-daemon/blob/4d8c2519ec7037d4cf7199404505418d343e401d/gui-daemon/xside.c#L5403)). It then reads the body with `read_data()`, which waits on the vchan only until the whole body is there ([txrx-vchan.c](https://github.com/QubesOS/qubes-gui-daemon/blob/4d8c2519ec7037d4cf7199404505418d343e401d/gui-common/txrx-vchan.c#L94-L100)). X events wait meanwhile, so a qube with root could keep its qubes-guid from restacking anything by sending half a message. This comes from reading the source and wasn't tested.

## How to reproduce

The scripts in `scripts/` run as root in dom0 of a test system. `run.sh` creates two qubes without a netvm, adds a test rule, runs the trials and removes all of it at the end. The qubes are untrusted-test from fedora-44-xfce and vault-test from debian-13-xfce. The rule is `qubes.Filecopy * untrusted-test @default ask default_target=vault-test`. The script needs xfwm4 and, in dom0, the packages python3-xlib and xdotool. It drives the screen: the checker presses Enter in the prompt, and the cleanup closes a prompt left open with Escape.

`popup.py` runs in untrusted-test. It shows the popup before the call or right after the prompt took focus, then starts qvm-copy of a small file. `prompt_check.py` runs in dom0. It waits for the prompt to get the focus and samples how much of the prompt the qube windows cover. Then it presses Enter 1.4 s after the focus, and it saves full-screen captures and the window stack.

## Files

| Path | What it holds |
| --- | --- |
| `xfce/run-2/run.log` | Run 2: package versions, the shipped rules with a preselected target, one line per trial, teardown |
| `xfce/run-2/trials.txt` | The table above and one line per trial |
| `xfce/run-2/runs/` | Per trial: samples, window stacks and events (`check.json`), the policy decision (`policy.log`), the files in vault-test, the qube log and the whole screen at the Enter press |
| `xfce/run-1-bare-metal/` | The same files for run 1 |
| `kde/approvals-*.txt` | One line per KDE trial |
| `kde/stacking-check.json` | KDE stacking check with plain windows |
| `kde/focus-check-gtk-dialogs.json` | KDE focus check with plain GTK dialogs |
| `media/` | The two captures shown above |
| `scripts/` | The test scripts |

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, design analysis by Claude Fable 5.2 and Claude Opus 5.5, tests by Claude Opus 5.5 and GPT 6.3 Astra, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
