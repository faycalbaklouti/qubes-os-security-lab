# Audit of input diversion in dom0, 18 December 2026

This audit checked whether a qube can divert keyboard or pointer input from the intended window. It covered four areas: the GUI daemon's keyboard, pointer and focus routing, the window managers in dom0, dom0 tools such as the qrexec prompt and the tray tools, and Xorg with X11 input. A second model family checked the window managers and dom0 tools. In these areas the audit confirmed two `bug:low` bugs and no security issue. Xfce's opt-in focus stealing prevention doesn't hold against new qube windows in three cases (WM-01 and WM-02, one entry because both come from the same code). The device attachment prompt reads device names as markup (INPDIV-01). The [GUI daemon and Xorg findings](#not-verified-by-a-second-model-family) lack that check, so they are only listed.

## Findings

| Finding | What breaks | Verdict | Tag | Where it went | Record |
|---|---|---|---|---|---|
| WM-01 | With Xfce's focus stealing prevention on, a new qube window takes the focus from the second window of another qube, or from a qube that closed one of its windows | confirmed live on two bare-metal machines: 5 of 5 in each case on each machine, and no change of focus in the controls | `bug:low` | this tracker, with WM-02 | [proof][wm] |
| WM-02 | With the prevention on, a new window of a qube that has had no click or key press yet takes the focus | confirmed live on two machines: 5 of 5 on each, 0 of 5 once the qube was clicked | `bug:low` | this tracker, with WM-01 | [proof][wm] |
| WM-03 | With the default settings, every new qube window takes the focus, even from a qrexec prompt; the first run also said that the Qubes `xfwm4.xml` names the wrong settings channel | refuted as new: this is the intended default, open as [qubes-issues#9767][i9767]; the channel claim is refuted, because xfconfd ignores that name | no tag | this tracker | [proof][wm-default] |
| WM-04 | In Xfce, a click on a qube's tray icon leaves the X keyboard focus on the icon | duplicate of the open [qubes-issues#10206][i10206], reported there for i3 | `bug:low` | this tracker | [proof][wm-tray] |
| WM-05 | A qube's popup can appear above the open App Menu and the devices menu | duplicate of the open feature request [qubes-issues#6768][i6768] | no tag | nothing new to send | [proof][wm-popups] |
| INPDIV-01 | The device attachment prompt reads the device name as Pango markup: a name with `&` shows `qubes.MyOperation`, and markup tags render, including a working link | confirmed, with two corrections from the second run | `bug:low` | this tracker; the one-line change fits our open [qubes-desktop-linux-manager#366][pr366] | [proof][dt] |

A separate priority review assigned the WM-01 and WM-02 tags. The checkers assigned the WM-04 and INPDIV-01 tags.

## Focus stealing prevention in Xfce

For each qube, the GUI daemon keeps one hidden window that records the user's last key or button press in that qube. All windows of the qube share it, but xfwm4 expects one per application window. It then refreshes the time of only the first window, and it stops reading the time for all of them once any window closes. Until the first click or key press, the qube has no user time, so xfwm4 skips the check. The [proof][wm-why] links the code on both sides.

This isn't a security issue under the Qubes threat model. With the default settings, every new qube window gets the focus by design. marmarek [explained][pr20-marmarek] why in xfwm4 PR #20, and the request to change that default is still open as [qubes-issues#9767][i9767]. In the same pull request HW42 [wrote][pr20-hw42] that a focus stealing setting "is a convenience feature not a security feature". Only users who turned the setting on lose a protection they may rely on. It stays in this tracker, because non-security reports are paused and no maintainer asked for one.

### The fix needs a design choice

Setting a first user time when the daemon starts would fix WM-02. But the newer App Menu click would also push back windows opened from that menu in a qube the user hasn't clicked yet. That is the problem maintainers described in xfwm4 PR #20. One time window per qube window, or the time set on each window directly, would probably fix WM-01 without that side effect. New windows still need a starting value, so both cases need one design. The second run thinks that [qubes-issues#8672][i8672], where tray menus of sys-whonix close until a window of that qube opens, is WM-02 seen from the user side. That wasn't tested.

## The device attachment prompt

dom0 shows this prompt when a device appears that the user assigned to a qube in ask mode. It passes the device name to GTK as markup. The USB backend gets the name from the device's own vendor and model strings. A name with `&`, such as "CHERRY Wireless Mouse & Keyboard", fails to parse, and the prompt shows a placeholder. Markup tags change how the name looks: the second run drew large red text and a link, and the link opened a file manager on dom0's `/tmp`.

The second run rated it `bug:low`, not a security issue. The device already chooses its own name. The Source and Target fields and the user's decision stay unchanged. The second run also checked dom0's link handlers. A `file:` link only opens an existing path, in the file manager, the certificate viewer or the launcher dialog of the panel. No browser or mail client is set up in dom0 for web or mail links. That review isn't part of the logs. Our related issue about device names in the devices widget, [qubes-issues#11384][i11384], is open as a minor bug.

The second run made two corrections:

- The prompt also opens for a single qube with an ask assignment, not only when two or more qubes want the device.
- Markup does render. The first run put it in the product name, which `qubes-usb-proxy-dom0` 4.3.6 overwrites with the serial number. In the manufacturer field it reached the prompt.

An earlier [source note][tcb-note] listed this `set_markup()` call. This audit adds the live result and a tested one-line change.

## Not verified by a second model family

One model reported the GUI daemon and Xorg findings below. The audit requires verification by another model family before describing them. The safety filters of both other providers declined or stopped every verifier before a verdict, so this page gives no details and claims no impact. The tags are the finder's proposals, not verdicts.

| Finding | Tag proposed by the finder | Evidence the finder reports | Status |
|---|---|---|---|
| GUID-01 | `sec:mid` | live test on bare metal, and source reading | not verified by a second model family: provider safety filters declined the verifiers four times and stopped one more |
| GUID-02 | `bug:low` | live test on bare metal, and source reading | as for GUID-01 |
| GUID-03 | `bug:low` | live test on bare metal, and source reading | as for GUID-01 |
| XORG-X11-01 | `sec:mid` | live test on bare metal | not verified by a second model family: a provider safety filter declined the verifier twice |
| XORG-X11-02 | `bug:low` | source reading only | as for XORG-X11-01 |

The [mirror of the working data][work] holds the finder's notes, in folders whose names contain `INPUT-DIV-GUID` and `INPUT-DIV-XORG-X11`. No second model family has reviewed them.

## Checked and found clean

| Area | How it was checked | Result | Record |
|---|---|---|---|
| Window requests from a qube: activation, its own user time, focus hints, the urgency flag, modal, above-others and fullscreen states, raising by a configure request, transient-for, client leader and window class | live, first run only | each was dropped, rewritten or had no effect, and none of them moved the focus from dom0 | [proof][wm-clean] |
| Popups over the top panel, transparent, shaped and zero-opacity popups, and a 1x1 popup under a click | live, first run only | popups stayed below the panel and were drawn opaque without a shape; the click didn't move the keyboard focus | [proof][wm-clean] |
| The Xfce screensaver lock | live, first run only | no qube window got the focus, and no popup appeared above the locker | [proof][wm-clean] |
| Focus stealing prevention against a qrexec prompt | live, first run only | the prompt kept the focus, 3 of 3 | [proof][wm-results] |
| The qrexec prompt's one-second guard and its key paths, without a cover | live, both runs; the second run repeated the two-prompt test that the first had mistimed | keys meant for another window can approve only a target the policy offers, and only after the guard | [proof][dt-prompt] |
| Mouse and tablet input from a qube | live, both runs | only pointer events reached dom0; keyboard, switch and LED events were dropped, and held buttons were released when the stream ended | [proof][dt-input] |
| Other dom0 tools, and the Wayland and VirtIO-GPU code for Qubes OS 4.4 | source, first run; spot-checked by the second | none of them moves the focus or routes input between qubes in a way a qube can trigger | [proof][dt-other] |
| Qubes' xfwm4 patches and `qubes-xfdesktop` | source, first run; this page's author checked the xfwm4 patches again | they don't change the focus, stacking or user-time code | [proof][wm-why] |
| A check in the GUI daemon's `force_on_screen()` that reads `w + h` where `y + h` was probably meant | source, first run; this page's author read the line in 4.3.20 and on `main` | it fails safe: a popup above the top edge is always moved onto the screen ([line 2190 on `main`][gd-force]) | none |

## Not covered

- i3, AwesomeWM and KWin live: the first run only read their source.
- A second run of the tray icon, popup and window request checks.
- A real USB device, `qubes-usb-proxy-dom0` 4.3.8, and the Global Config page that also passes device descriptions to `set_markup()`.
- A fix for WM-01 and WM-02.
- A live Wayland session (the 4.4 Wayland code was only read), a GUI domain, and other Qubes OS versions.
- Any check of the GUI daemon and Xorg findings by a second model family.

## What was audited, and how

| Component | Version |
|---|---|
| Qubes OS | 4.3.2; Xen 4.19.6 and dom0 kernel 6.18.66-2 on the second machine |
| GUI daemon | `qubes-gui-daemon-4.3.20-1.fc41`; source at 4.3.20 and on `main` at [cd07ead][gd-main] |
| Window manager | `xfwm4-4.18.0-4.fc41` with Qubes' patches; `xfce4-settings-qubes-4.2.5-1.fc41`; source of xfwm4 4.18.0 and xfconf 4.18.3 |
| dom0 tools | `qubes-desktop-linux-manager-4.3.26-1.fc41`, `qubes-core-qrexec-4.3.15-1.fc41`, `qubes-usb-proxy-dom0-4.3.6-1.fc41`, `qubes-input-proxy-receiver-1.0.47-1.fc41`, `qubes-desktop-linux-menu-1.2.11-1.fc41`, `qubes-manager-4.3.25-1.fc41`, `xfce4-screensaver-4.18.4-5.fc41`, `gtk3-3.24.43-2.fc41` |
| Test qubes | `fedora-44-xfce` template, without network |

| Test level | KSM | Used for |
|---|---|---|
| bare-metal Intel machine, Qubes OS 4.3.2 | off | the window manager track's first run |
| a second bare-metal Intel machine, Qubes OS 4.3.2 | off | the window manager track's second run, and both runs of the dom0 tools track |
| source reading at the versions above | not applicable | the causes, the fix design and the "found clean" rows marked source |

KSM merges identical memory pages and can change timing, for example around the prompt's one-second guard. It was off on both machines.

[wm]: ../../proofs/QubesOS__qubes-gui-daemon__xfwm4-focus-stealing-prevention/README.md
[wm-results]: ../../proofs/QubesOS__qubes-gui-daemon__xfwm4-focus-stealing-prevention/README.md#results
[wm-why]: ../../proofs/QubesOS__qubes-gui-daemon__xfwm4-focus-stealing-prevention/README.md#why-it-happens
[wm-default]: ../../proofs/QubesOS__qubes-gui-daemon__xfwm4-focus-stealing-prevention/README.md#default-settings
[wm-tray]: ../../proofs/QubesOS__qubes-gui-daemon__xfwm4-focus-stealing-prevention/README.md#tray-icon-click
[wm-popups]: ../../proofs/QubesOS__qubes-gui-daemon__xfwm4-focus-stealing-prevention/README.md#popups-over-the-app-menu-and-the-devices-menu
[wm-clean]: ../../proofs/QubesOS__qubes-gui-daemon__xfwm4-focus-stealing-prevention/README.md#checks-that-held-up
[dt]: ../../proofs/QubesOS__qubes-desktop-linux-manager__device-attachment-prompt-markup/README.md
[dt-prompt]: ../../proofs/QubesOS__qubes-desktop-linux-manager__device-attachment-prompt-markup/README.md#the-qrexec-prompt-without-a-cover
[dt-input]: ../../proofs/QubesOS__qubes-desktop-linux-manager__device-attachment-prompt-markup/README.md#mouse-and-tablet-input-from-a-qube
[dt-other]: ../../proofs/QubesOS__qubes-desktop-linux-manager__device-attachment-prompt-markup/README.md#other-dom0-tools-and-the-44-wayland-code
[tcb-note]: ../../audit/tcb/historical-qsb-gap-components.md
[work]: ../../work/README.md
[gd-main]: https://github.com/QubesOS/qubes-gui-daemon/tree/cd07eadd039f2108985020fb8c28769a92d650f3
[gd-force]: https://github.com/QubesOS/qubes-gui-daemon/blob/cd07eadd039f2108985020fb8c28769a92d650f3/gui-daemon/xside.c#L2190
[i6768]: https://github.com/QubesOS/qubes-issues/issues/6768
[i8672]: https://github.com/QubesOS/qubes-issues/issues/8672
[i9767]: https://github.com/QubesOS/qubes-issues/issues/9767
[i10206]: https://github.com/QubesOS/qubes-issues/issues/10206
[i11384]: https://github.com/QubesOS/qubes-issues/issues/11384
[pr366]: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366
[pr20-hw42]: https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/20#issuecomment-2668275079
[pr20-marmarek]: https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/20#issuecomment-2671675676

Models used: window manager finding by Gemini 4 Neon with Gemini 4 Carbon for some scripts, its verification by Claude Opus 5.5, its priority review by Gemini 4 Neon, dom0 tools finding by Claude Opus 5.5, its verification by Gemini 4 Neon with Gemini 4 Carbon, GUI daemon and Xorg findings by Gemini 4 Neon, their verification declined for Claude Opus 5.5 and stopped for GPT 6.3 Astra, this text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
