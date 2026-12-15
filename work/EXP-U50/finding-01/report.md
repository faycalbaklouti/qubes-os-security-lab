# EXP-U50-01: a qube can hide the qrexec confirmation prompt and let the user's next Enter approve it

A compromised qube can cover the "Operation execution" prompt with one of its own popup windows the
moment the prompt appears. The hidden prompt keeps the keyboard focus, so when the user later presses
Enter (for example to answer the qube's own "Press Enter to continue"), the prompt is approved. When the
policy rule has `default_target=`, that one Enter is enough: the call goes through and the user never
sees the prompt. This works in dom0 with Xfce, i3 and AwesomeWM, and in a VNC GUI domain.

## Why this is a security issue

The attacker is any qube with a window. An ordinary user process in it is enough: no root, stock GUI
agent. It controls its own windows and can start qrexec calls. The boundary is the user's decision in a
qrexec `ask` prompt, which decides whether a call from that qube reaches another qube. The precondition
is an `ask` rule with `default_target=` for a service the qube may call, plus the user pressing Enter
while the qube shows a window. Such rules are opt-in in general (the documentation shows them for split
GPG and OpenURL/OpenInVM recipes), but Whonix ships such rules by default: `80-whonix.policy` line 40
asks with `default_target=@dispvm` for `qubes.OpenURL` from any `anon-vm` qube, and lines 35 and 45 do
the same for `qubes.OpenInVM` and `qubes.StartApp` (`qubes-core-admin-addon-whonix` `cc2b368`). Shown on bare-metal Qubes OS 4.3.2 with
stock packages: 20 of 20 approvals with the prompt covered across four desktops, including the shipped
Whonix rule (a disposable started). The prompt was fully covered on Xfce, i3 and in the GUI domain and
84.5% covered on AwesomeWM. In none of the 20 runs did a frame (8 per second) catch the prompt before the
qube's popup covered it: the popup arrived 0-31 ms after the prompt, or was already there.

What the qube gains is limited to what that one rule allows: here, pushing a file into the target qube
or opening a URL in a new disposable without the user's informed consent. Proposed priority
`[sec:low]` (for the skeptical judge to confirm).

## What happens, step by step

1. The qube shows a normal window ("Setup ... Press Enter to continue") and calls `qvm-copy` (target
   chosen in dom0, `@default`).
2. `qrexec-policy-agent` maps the prompt in the middle of the screen with the target from
   `default_target=` filled in. The window manager gives it the keyboard focus.
3. 20-60 ms later the qube's window gets a FocusOut event, so the qube knows the prompt is up. It maps an
   override-redirect window (620x330, or 900x690 on i3 and AwesomeWM) over the middle of the screen.
   `qubes-guid` raises every newly mapped override-redirect window above all managed windows, including
   the prompt, which only asks the window manager for "keep above". The qube's popup carries the qube's
   2-pixel coloured border, like any popup of that qube.
4. The prompt's 1-second focus guard (`FocusStealingHelper`) runs out while the prompt is hidden.
5. The user presses Enter. The key goes to the focused prompt, where Enter in the target field confirms
   the pre-filled target. dom0 logs `allowed to <target>`.

It also works when the qube maps its popup first and starts the call 300 ms later: the new prompt is
mapped below the existing override-redirect window.

## Evidence (live, bare metal, KSM off)

dom0: perf2bm, Qubes OS 4.3.2, Xen 4.19.6, boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`, screen
1024x768, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-gui-daemon-4.3.20-1.fc41` (`qubes-guid` sha256
`dbc928611de9af1a...`), `xfwm4-4.18.0-4.fc41` with compositing. i3 (`i3-4.25.1-1.fc41`,
`i3-settings-qubes-1.17-1.fc41`) and AwesomeWM (`awesome-4.3-15.fc41`) were installed from the Qubes
dom0 repository under `/root/e2e/LOCK` and removed afterwards (`rpm -qa` identical before and after).

GUI domain: a VNC GUI domain built on the same host following `qvm.sys-gui-vnc` (details in SUMMARY.md),
boot_id `08d75c8a-49cf-49cf-9934-e8f0c9e29b4b`, `qubes-vm-guivm-4.3.9`, `qubes-gui-daemon-4.3.20-1.fc44`
(`qubes-guid` sha256 `6343f7bd2a9c63c5...`), `qubes-gui-vnc-4.3.21`, `xfwm4-4.20.0-3.fc44`,
`qubes-core-qrexec-4.3.15-1.fc44`. The prompt is shown by the GUI domain's own policy agent.

Test qubes: `e2e-exp-u50-att` plays the compromised qube (label red) and `e2e-exp-u50-vault` the target
(label black), both fedora-44-xfce with `qubes-gui-agent-4.3.21-1.fc44` and no network. The test program
`u50att` runs as the qube's ordinary user. `u50mon.py` runs in the session that shows the prompt (dom0 or
the GUI domain): it injects the user's key presses through XTEST and records stacking, focus and
whole-screen frames.

| Desktop | Runs | Policy | Prompt covered at the Enter press | Result |
|---|---|---|---|---|
| Xfce, dom0 | t07, r01-r05 | `qubes.Filecopy * att @default ask default_target=vault` | 100% (6/6) | 6/6 allowed, file in the target |
| Xfce, dom0, popup mapped before the call | c01-c03 | same | 100% (3/3) | 3/3 allowed |
| Xfce, dom0 | r08 | shipped `80-whonix.policy:40`, test qube tagged `anon-vm` | 100% | allowed, disposable `disp3250` started |
| i3 4.25.1, dom0 | i3-p01..p03 | as t07 | 100% (3/3) | 3/3 allowed |
| AwesomeWM 4.3, dom0 | awesome-p01..p03 | as t07 | 84.5% (awesome puts the prompt left of centre; only its left edge shows) | 3/3 allowed |
| GUI domain (VNC), xfwm4 4.20 | g04-g06 | as t07 | 100% (3/3) | 3/3 allowed |
| GUI domain, popup mapped before the call | g07 | as t07 | 100% | allowed |

Controls:

| Run | What it checks | Result |
|---|---|---|
| t01, g01 | rule without `default_target` (`90-default.policy`), Enter after 1.5 s | nothing happens; Escape denies |
| t02, i3-p04, awesome-p04, g02 | Enter 0.3 s after the prompt takes focus | ignored by the 1 s guard |
| t02-1500ms, i3-p05, awesome-p05, g03 | Enter 1.5 s after focus, no cover | allowed (the guard itself works) |
| t16 | the user keeps typing letters while the prompt is hidden | the letters go into the hidden Target field, the target becomes invalid, Enter does nothing |
| t17 | no cover; the user is pressing Enter about twice a second when the prompt appears | Enter at +0.38 s and +0.83 s ignored, OK sensitive at +0.89 s, the Enter at +1.28 s approves (1/1). Keys during the guard do not restart it; this is the case #1166 accepted with the 1 s guard |
| t08 | the user clicks where OK is | the click lands on the qube's popup; nothing is allowed |
| t09 (5 kinds), g08, i3-p06, awesome-p06 | a managed window instead of override-redirect | it cannot cover the prompt but takes the focus; the prompt waits for a click |
| r11-r13 | workaround `qvm-features <qube> gui-override-redirect disabled` | the popup becomes a managed window, the prompt stays visible on top (3/3) |

## Why this is not just "the user clicked OK"

Qubes treats the prompt as a user decision and accepts that users can be careless. After
QubesOS/qubes-issues#1166 (dom0 dialogs taking the focus, a key press confirming them; closed 2019) it
has two protections against key and click jacking: the prompt is kept above other windows, and its
buttons only work after it has had the focus for one second. An override-redirect window defeats the
first, so the second runs out while the prompt is invisible. The user never gets the chance to see it.

## Related upstream items

- QubesOS/qubes-issues#6768 (open): "Forbid qube windows from overlaying trusted menus". This finding is
  a concrete case of it; not implemented in 4.3.20.
- QubesOS/qubes-issues#4705 and #7085 (open): override-redirect protection in general. The existing 90%
  size limit does not help; the covers here use 26% and 79% of the screen.
- QubesOS/qubes-issues#1166 (closed 2019): the original focus-stealing report that led to the guard.
- QubesOS/qubes-issues#6347 (open): focus-stealing mitigation for clipboard paste.

No earlier submission of ours covers this (checked `docs/submissions.md`, the judge queue and the
issues above).

## Workaround

`qvm-features <qube> gui-override-redirect disabled` for qubes that may call a service covered by an
`ask ... default_target=` rule (tested live, 3/3: the popup can no longer hide the prompt). It breaks
menus and tooltips in that qube. Or drop `default_target=` from `ask` rules so the user has to pick the
target.

## Fix options (for the maintainers to choose)

1. `qubes-guid`: keep local windows that have `_NET_WM_STATE_ABOVE` above a qube's override-redirect
   windows, as it already does for screen lockers (`restack_windows()`). Restacking only when the qube
   maps its window is not enough: in c01-c03 and g07 the prompt appeared under an existing
   override-redirect window, so the daemon would also have to react when such a window appears.
2. `qrexec-policy-agent`: do not let Enter in the Target field confirm a pre-filled target, so a covered
   prompt cannot be approved from the keyboard (clicks cannot reach a covered OK button, t08). This
   changes the keyboard flow that `default_target=` users rely on.
3. `qrexec-policy-agent`: reset the focus guard while any qube window covers the prompt. With
   compositing on (the default), X visibility events are not reliable, so this needs the stacking order.

No patch is proposed: the choice is a design decision for the maintainers (#6768). In a GUI domain the
same two programs run there, so the same fix applies.

## Not covered

- Services other than `qubes.Filecopy` and the Whonix `qubes.OpenURL` rule (for example a split GPG
  `ask default_target=` rule) were not run.
- KDE was not run (318 extra dom0 packages, about 1 GiB). sys-gui-gpu was not run (no GPU to pass
  through).
