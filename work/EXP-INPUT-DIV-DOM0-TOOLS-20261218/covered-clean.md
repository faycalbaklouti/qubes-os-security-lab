# EXP-INPUT-DIV-DOM0-TOOLS-20261218: what was checked and held up

Live runs: bare-metal Qubes OS 4.3.2 on perf2bm (Xen 4.19.6, kernel 6.18.66-2, KSM off, boot_id `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, Xfce with xfwm4 `focus_new=true`, `prevent_focus_stealing=false`, screen 1024x768), run under `/root/e2e/LOCK` and `LOCK.display`. Packages: qubes-core-qrexec-4.3.15-1, qubes-desktop-linux-manager-4.3.26-1, qubes-input-proxy-receiver-1.0.47-1, qubes-core-dom0-4.3.53-1, qubes-usb-proxy-dom0-4.3.6-1, python3-qubesadmin-4.3.36-1, xfwm4-4.18.0-4, xfce4-notifyd-0.9.6-1, gtk3-3.24.43-2, qubes-gui-daemon-4.3.20-1 (all fc41). Throwaway qubes `e2e-inpdiv-att` (plays the compromised qube and the device backend), `e2e-inpdiv-vault` and `e2e-inpdiv-work`, from fedora-44-xfce, no network, all removed afterwards. Input came from xdotool (XTEST) in the user's real session. Full log: `evidence/run.log`.

Source: upstream main of qubes-core-qrexec `af10573` (2026-12-07), qubes-desktop-linux-manager `5c645d0` (2026-12-16), qubes-manager `a12e503` (2026-12-16), qubes-disk-password-gui `c04aa92` (master, 2024-07-20), qubes-app-linux-input-proxy `6a517c4` (2026-10-27), qubes-gui-agent-wayland `f1d8c10` (for-review, 2023-10-16), qubes-gui-rust `d5fa72c` (2023-09-27), qubes-virtgpu-host `b81683f` (2026-08-12), qubes-core-admin `qubes/ext/utils.py`, qubes-app-linux-usb-proxy `core3ext.py`.

## qrexec-policy-agent prompt (no overlay)

`FocusStealingHelper` (`qrexec_policy_agent.py`) keeps OK insensitive for 1 s after the window gains focus and resets on every focus change. `_clicked_ok`, `_clicked_cancel`, Escape and Enter in the target entry (`_entry_activate` -> `_clicked_ok`) all check `_can_perform_action()`, so no key path skips the guard. The prompt took the focus 0.26 to 0.42 s after the qube's call in every run.

| Test (rule with `default_target=vault` unless noted) | Result |
|---|---|
| D1 Enter 0.3 s after focus | ignored, then denied by Escape |
| D2 Enter at +1.3 s | allowed to vault (the known Enter-after-guard behaviour, EXP-U50) |
| D3 Space at +1.3 s | not allowed (the space goes into the entry and breaks the preselection) |
| D4 Alt+O at +1.3 s | allowed (OK is the stock gtk-ok button with mnemonic) |
| D5 Tab, Enter / D6 Tab, Space at +1.3 s | not allowed; Tab moves to the dropdown, which opens |
| D7 `x`, Enter | not allowed |
| D8 keypad Enter at +1.3 s | allowed |
| N1 no default: `e2e-inpdiv-vault` typed and Enter within 0.45 s, second Enter at +1.6 s | first Enter ignored; text kept; second Enter allowed to vault |
| N2 no default: prefix `e2e-inpdiv-v` at +1.2 s, Enter | inline completion filled the name; allowed to vault |
| N3 no default: substring `vau`, Enter | not allowed (popup match only, no completion) |
| N4 prompt appears while typing 54 characters into a dom0 terminal | 22 reached the terminal, 32 went into the prompt's Target field and stayed in dom0; denied |
| R1 second genuine prompt B over prompt A | B opens at exactly A's position and size and takes the focus; Enter at +0.3 ignored, Enter at +1.3 allowed B; A got the focus back and its guard restarted; Enter 1.17 s later allowed A |
| F six concurrent prompts from one qube | all six opened, no limit; each needed its own 1 s wait before Escape |

Verdict: no new finding. Keystrokes meant for another window can only approve a target when they happen to spell (or prefix-complete) a qube name that the policy already offers, followed by Enter after the guard. The qube can't choose what the user types, learns only allow or deny, and keystrokes that land in the prompt stay in dom0. Stacked genuine prompts each show their own source and operation, and the guard restarts on each focus change. Prompt flooding is a nuisance only, and denial of service is outside the Qubes security model. The override-redirect cover over the prompt is QubesOS/qubes-issues#6768 (advisories 90 and 91) and was not retested.

## qubes-device-agent prompt

Inherits `RPCConfirmationWindow`, so it has the same focus guard and key handling. qubesd calls it only when two or more running qubes have an assignment for the device that appears (`resolve_conflicts_and_attach`). It accepts only `allow:<name>` with a name from the frontend list. Source and target names go through `sanitize_domain_name()`. The device name goes through `DeviceSerializer.sanitize_str()`, which allows all ASCII punctuation, and then into `set_markup()`: see the finding in SUMMARY.md. With the shipped build and with the `set_text` edit, Escape after the guard denied the attachment in all six runs, and dom0 listed no attachment afterwards.

## Other dom0 UI tools

| Surface | Why it holds |
|---|---|
| qrexec-policy-agent `policy.Notify` | Gio notification; rpc, source and target escaped with `GLib.markup_escape_text()` |
| qui-devices notifications and menu | qube-set names into markup; fixed by our open PR QubesOS/qubes-desktop-linux-manager#366 |
| qui-domains dialogs (`show_error`, `show_shutdown_dialog`) | only after a user action (start, shutdown, kill); qube names are dom0-validated |
| qui/utils.py crash dialog | exception text escaped with `html.escape()` |
| qui-updates, qui-disk-space, qui-clipboard | Gio notifications only; updater window is user-started (`present()` only on activation) |
| qubes-manager admin-event handlers (`on_domain_added`, `_changed`, `_removed`, `_status_changed`, `_updates_available`) | update table rows only; none opens a dialog or raises a window |
| qubes-disk-password-gui | started by the user; grabs focus only in its own entry at start |

## qubes-app-linux-input-proxy (`input-proxy-receiver --mouse`)

Source (same commit EXP-U10 tested with an ASan harness): `long_test_bit()` and `long_set_bit()` bounds-check every index, so a 16-bit type or code can't index past the bitmaps. The remote caps are ANDed with the mode's allow-list before `UI_SET_*BIT`. Events of a type not in `evbit`, or a code not in its bitmap, are dropped. `EV_REP`, `EV_FF` and `EV_PWR` end the stream.

Live (`evidence/logs/H-*.log`): the qube called `qubes.InputMouse` (temporary allow rule) and advertised EV_KEY, EV_REL, EV_MSC, EV_SW and EV_LED with KEY_A, KEY_B, KEY_F13, BTN_LEFT and BTN_SIDE. The dom0 uinput device `e2e-inpdiv-att: e2e-inpdiv-fake-mouse` came up with `EV=7` (SYN, KEY, REL), `KEY=90000 0 0 0 0` (BTN_LEFT and BTN_SIDE only) and `REL=3`. Of the 13 events sent, the device delivered only REL_X +5, REL_X -5 and BTN_SIDE press. KEY_A, KEY_B, KEY_F13, MSC_SCAN, SW_HEADPHONE_INSERT and LED_CAPSL were dropped, and the focused dom0 terminal received no characters. The device disappeared when the stream closed. Clicks, including middle-click paste and BTN_SIDE/EXTRA (X buttons 8 and 9), are what a mouse grant gives by design. Whether the kernel sent a BTN_SIDE release on removal was not captured: libinput's window ended with the press.

## R4.4 Wayland / VirtIO-GPU

| Repository | Result |
|---|---|
| qubes-gui-agent-wayland `cbits/qubes_input.c` | runs in the qube; keyboard focus moves only between that qube's own surfaces on the daemon's FocusIn/FocusOut, and FocusOut clears the seat focus and destroys a focused popup. Which qube gets input is decided in dom0's gui-daemon, so this code can't send input across qubes |
| qubes-gui-rust | message length checks covered by EXP-U10; no input-routing state |
| qubes-virtgpu-host (`vhost-device-gpu`) | GPU protocol and renderer only; no input, focus or seat code to review |

## Limits of this run

The focus logger wrote nothing, because it ran as `user` and the log directory belonged to root, so focus times come from xdotool polling (about 20 ms steps). Only Xfce was tested live. The first run was stopped after four tests because of a quoting bug in the script (`evidence/run1-aborted.log`). It changed nothing, its cleanup ran, and the corrected run repeated every test.
