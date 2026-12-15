# Tracker notes found while reviewing QubesOS/qubes-anaconda-addon#30

These are outside the PR's scope. Both are non-security notes, so they stay in the tracker (no issue, PR or comment). Written by Claude Opus 5.5 on 15 Dec 2026.

## 1. The text-mode initial setup has no "Automatically accept USB keyboard" option

The graphical Qubes OS screen offers the keyboard box under "Use a qube to hold all USB controllers". The text-mode screen (`tui/spokes/qubes_os.py`) offers the sys-usb, "use sys-net for USB" and mouse boxes, but no keyboard box. Its `apply()` writes every boolean option back through one loop over `QubesData.bool_options`, so `allow_usb_keyboard` keeps the service's start value: on when a USB keyboard is detected, off otherwise. A text-mode user can't refuse the USB keyboard at first boot. That may be deliberate: in text mode the detected USB keyboard is often the only keyboard. Kickstart `%addon org_qubes_os_initial_setup` can still set the option.

How to see it: read `refresh()` in `tui/spokes/qubes_os.py` at `main` `d19b7de`, which has no keyboard checkbox. Not run live.

Status: design question (feature parity), no user report found. Tracker only, per marmarek's qubes-devel request to put user-reported problems first.

## 2. Systems installed before the fix keep sys-usb's keyboard allowed

The fix only acts at first boot. A Qubes OS 4.3 system set up in the graphical initial setup with a USB keyboard detected, sys-usb created and the keyboard box unticked still has the stock result:

```
$ grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy
qubes.InputKeyboard * sys-usb dom0 allow
```

A user who meant to refuse the USB keyboard can check that line in dom0 and change `allow` to `deny` (or `ask`). From reading the states, not run: the `qvm.usb-keyboard` Salt pillar also stays enabled after initial setup, so a later run of the `qvm.sys-usb` state would write `allow` again unless the pillar is disabled (`sudo qubesctl top.disable qvm.usb-keyboard pillar=True`). Hiding USB from dom0 at boot (`rd.qubes.hide_all_usb` instead of `usbcore.authorized_default=0`) is a separate kernel-option change; see the Qubes OS USB qube documentation.

Status: a candidate line for WORKAROUNDS once the PR is merged or reviewed. A writer lane must check it end to end before it is published. Nothing here has been run.
