# i-3: initial setup ignores the "Automatically accept USB keyboard" checkbox (DOM0-REM-01)

Recommendation: **SUBMIT the issue. Open the PR as a draft, or hold it, until one nested first-boot run is done.** `[low priority]` tag: **no** (the final call is the judge's). The bug is real, it is still present on current upstream, and it silently weakens a security choice that the user made on purpose. Under the 2026-12-12 end-to-end rule, the PR is not fully proven yet. Every link up to `qubesctl` was run live in dom0 with the installed code, but no real first boot was run. The blocker is disk, not the user: a nested install needs about 15 GB per run and two runs (stock and patched), while the lane budget is 3 GB and AWS has 26 GB free. That decision belongs to the orchestrator. The plan is at the end.

## What happens, exactly

Component: `QubesOS/qubes-anaconda-addon`, graphical Qubes OS screen of initial setup (firstboot). The text-mode screen has no keyboard option at all.

- `service/qubes.py:116`: `_allow_usb_keyboard = bool(self.usb_keyboards_detected)`. Detection (`utils.usb_keyboard_present`) counts any USB input device with `ID_INPUT_KEYBOARD=1` that isn't on a controller listed in `rd.qubes.dom0_usb`. That includes YubiKeys (OTP), wireless receivers and docks.
- `gui/spokes/qubes_os.py` `refresh()` ticks the box from that value. The INFO label under it says "If you disable the option above, they will not function in Qubes."
- `apply()` (lines 728-777 on `d19b7de`) saves `allow_usb_mouse` but never `allow_usb_keyboard`, so the detected value always wins.
- `service/tasks.py:262`: `ConfigureDefaultQubesTask` adds `pillar.qvm.usb-keyboard`, which turns into `qubesctl top.enable qvm.usb-keyboard pillar=True`. That pillar sets `qvm:sys-usb:keyboard-action: allow`.
- `qubes-mgmt-salt-dom0-virtual-machines` (`v4.3.19` = the version installed in dom0, and these four files are identical on `main` `e0836d5`):
  - `qvm/sys-usb.sls` writes `qubes.InputKeyboard * sys-usb dom0 allow` to `/etc/qubes/policy.d/50-config-input.policy`. With `deny`, the line says `deny`.
  - `qvm/hide-usb-from-dom0.sls` adds `usbcore.authorized_default=0` instead of `rd.qubes.hide_all_usb`. So the dom0 kernel still enumerates USB controllers until sys-usb takes them. With `deny`, they are hidden in the initramfs.
  - `qvm/sys-usb-prioritize-autostart` is included.
  - sys-usb is created either way, as long as "Use a qube to hold all USB controllers" is ticked.

| Case | User sees | Saved | Result |
|---|---|---|---|
| USB keyboard detected, box left ticked | ticked | True | allow (intended default) |
| USB keyboard detected, **user unticks** | unticked | **True** | **allow: sys-usb can type into dom0 without a prompt, against the user's choice** |
| No USB keyboard detected, box left unticked | unticked | False | deny (intended) |
| No USB keyboard detected, **user ticks** | ticked | **False** | **deny: a USB keyboard later plugged in will not work in dom0 (functional)** |

So the user's dom0 is not left without a keyboard in the main case. The opposite happens: a USB keyboard (or any device that claims to be one, through a compromised sys-usb) can type into dom0 although the user turned that off.

## Threat model

Attacker: a malicious USB device that compromises sys-usb, or a compromised sys-usb. With `allow`, sys-usb can inject keystrokes into dom0 (full system compromise). Qubes documents this risk and offers the checkbox exactly to avoid it.

Affected setup: graphical initial setup with "Use a qube to hold all USB controllers" ticked, where a USB keyboard-class device is detected and the user unticks the keyboard option. Typical example: a laptop with a built-in keyboard plus a YubiKey or a wireless receiver plugged in. Users who keep the default are not affected, because their result is what upstream intends.

Rating: a real security-relevant configuration bug for that subset of installs (the advisory says MEDIUM). It is not demonstrated on a live first boot.

## Freshness, duplicates, design

- Upstream `QubesOS/qubes-anaconda-addon` `main` = `d19b7de1a14db30e59918a16077499faa7c2bb16` ("version 4.3.4", 2026-09-10). This is the same commit as the audit base, and dom0 has `qubes-anaconda-addon-4.3.4-1.fc41`. No upstream commit has touched the file since.
- Searched qubes-issues and the addon's issues and PRs (keyword searches: "USB keyboard" initial setup / firstboot, `allow_usb_keyboard`, "Automatically accept USB keyboard"). Nobody has reported this.
  - Related, but not a duplicate: qubes-issues#10337 (closed not planned, 4.2). With both boxes ticked, the mouse and keyboard didn't work on a machine without VT-d. marmarek: hardware without VT-d is unsupported. That reporter had a USB keyboard, so their keyboard box was saved as True anyway.
  - qubes-issues#10156 (kickstart `%addon` not applied) is a different path.
- Open PRs on the same file: #27 (hippalectryon-0, "Uncheck choices whose dependencies are unchecked", Fixes qubes-issues#9956) and #29 (tooltips). Both merge cleanly with this commit (`git merge-tree`). Tests pass on #27 + this commit (`logs/03-postfix-on-pr27.log`).
- Design intent: the checkbox, its label and its INFO text exist to let the user choose. Ignoring the choice is not intended.

## Patch

`patch/0001-Save-the-USB-keyboard-choice-in-initial-setup.patch`: one line (wrapped by black to 3), on `d19b7de`, author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned.

I kept `get_selected()` so the line matches the mouse line next to it. The older tracker patch used `widget.get_active()` to keep a ticked box ticked while greyed out. That is a subtler, non-obvious change, so I left it out. With `get_selected()`, there is one sequence that drops a detected keyboard: untick sys-usb, leave the screen, come back and re-tick sys-usb. When that happens, the keyboard box visibly shows unticked under the INFO warning. The mouse box already behaves the same way, and #27 reworks greyed-out boxes anyway. I mention this in the PR text.

## Live checks in the lab dom0 (Qubes OS 4.3.2; qubes-anaconda-addon-4.3.4-1, anaconda-gui-41.35-3, qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1). Nothing on the system was changed.

- `tests/l2spoke.py` (driver `tests/spoke.sh`, run as the GUI user on `:0`) loads the **installed** spoke file (before) or a copy with the one-line fix (after), the way anaconda does (by path, with `NormalSpoke` and the real glade file). It uses a stub D-Bus service that reports "Yubico YubiKey OTP+FIDO+CCID" as a detected USB keyboard, which is the same value `service/qubes.py` would produce. It unticks the keyboard box with a real `Gtk.CheckButton.clicked()` and calls `apply()`. Then it runs the **installed** `ConfigureDefaultQubesTask.run()` on the saved values, with `run_command` recorded instead of executed. Log: `logs/04-live-dom0-real-gtk-spoke.log`. The log keeps only the last 25 lines per mode, so the "shown ticked" line of the before run is cut. The after run shows the starting state: ticked, sensitive.

  | | box after click | `AllowUsbKeyboard` saved | `qubesctl top.enable qvm.usb-keyboard pillar=True` |
  |---|---|---|---|
  | installed 4.3.4 | unticked | **True** | **queued** |
  | with the fix | unticked | False | not queued |

  Screenshot (real GTK on the dom0 display, inspected by eye; the screen is identical in both runs, because the bug is in what `apply()` saves): `screenshots/live-dom0-initial-setup-screen-keyboard-unticked.png`.
- `qubesctl state.show_sls qvm.sys-usb,qvm.hide-usb-from-dom0` with `pillar={"qvm":{"sys-usb":{"keyboard-action":...}}}` (rendering only, nothing applied; `logs/05-live-dom0-salt-render.log`): `allow` renders `qubes.InputKeyboard * sys-usb dom0 allow` plus `usbcore.authorized_default=0`. `deny` renders `... deny` plus `rd.qubes.hide_all_usb`.

## Harness verification (real spoke code with stub GTK)

- `tests/test_qubes_os_spoke.py` (7 cases) loads the real `gui/spokes/qubes_os.py` and its real `QubesButtonChoice` classes with fake GTK, anaconda, dasbus and pyudev modules. It calls `refresh()`, clicks like a user and calls `apply()`. Run it with `ADDON_REPO=<checkout> python3 -m pytest tests/test_qubes_os_spoke.py`.
  - Pre-fix on `d19b7de`: 3 failed, 4 passed (`logs/01-prefix-upstream-d19b7de.log`: unticked saved as True, ticked with no keyboard saved as False).
  - Post-fix: 7 passed (`logs/02-postfix.log`). On PR #27 + fix: 7 passed (`logs/03-postfix-on-pr27.log`).
- black 26.12 reports nothing on the new lines (the file has pre-existing black diffs elsewhere). Upstream CI only builds RPMs and has no lint or test job.
- Not tested: a real first boot. Running initial setup on the shared lab dom0 would reconfigure it, so it isn't allowed. The text-mode screen has no such option.

## Plan for the missing end-to-end run (needs about 30 GB of AWS disk for two runs, so it needs the orchestrator's approval)

1. Make a fresh qcow2 (60 G thin, about 15 G used), install `Qubes-R4.3.2-x86_64.iso` (already on AWS) under KVM with `-device qemu-xhci -device usb-kbd` (gives a USB device with `ID_INPUT_KEYBOARD=1`) plus a PS/2 keyboard, and an OEM kickstart that installs only one template and keeps `firstboot --enable`.
2. Run 1, stock: at the firstboot Qubes OS screen (over VNC), untick "Automatically accept USB keyboard" and finish. Then `cat /etc/qubes/policy.d/50-config-input.policy` and `cat /proc/cmdline` after a reboot. Expected: `allow`, `usbcore.authorized_default=0`.
3. Run 2, same, but with a `%post` step that copies the patched `qubes_os.py` into `/usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/`. Expected: `deny`, `rd.qubes.hide_all_usb`. Regression check: leave the box ticked, expect `allow`.
4. Take VNC screenshots of the screen and the resulting policy. Delete the images afterwards.

## Upstream texts

`issue.md` (qubes-issues bug template), `pr.md`, `commit-msg.txt`. Replace `<PR>` and `<ISSUE>` at submission time.
