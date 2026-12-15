# Tracker note (not submitted): the keyboard pillar when initial setup doesn't create sys-usb

Status: from the code, not run. Not part of the PR text (council round 3, Gemini 4 Carbon B1: an edge case outside the patch's scope belongs in the tracker, not the PR body).

What the code does on `main` (d19b7de):

- `service/tasks.py` lines 262-263 enable the `qvm.usb-keyboard` pillar whenever `allow_usb_keyboard` is true, whether or not sys-usb is created: https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/service/tasks.py#L262-L263
- Lines 286-293 disable the applied non-pillar states and `post_disabled_pillars` (only `qvm.disposable-preload`) after the highstate, so the keyboard pillar stays enabled: https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/service/tasks.py#L286-L293
- `qvm/sys-usb.sls` in qubes-mgmt-salt-dom0-virtual-machines writes the keyboard policy from `qvm:sys-usb:keyboard-action`, which that pillar sets to `allow`: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/qvm/sys-usb.sls#L107-L121

So without the fix, when the user unticks sys-usb in the graphical Qubes OS screen and a USB keyboard was detected, the keyboard pillar is still enabled and stays enabled. A sys-usb created later with Salt would then accept the USB keyboard. With the fix (PR #30), the greyed-out keyboard box saves as off, so the graphical screen no longer enables that pillar in this case, as for the mouse.

Not changed by the fix: the text-mode setup (no keyboard box; the service default stays) and a run that never opens the Qubes OS screen (`apply()` doesn't run). In both, the default `bool(usb_keyboards_detected)` still enables the pillar when a USB keyboard is detected, even if sys-usb isn't created.

To confirm: a first boot with a detected USB keyboard and sys-usb unticked, then `ls /srv/pillar/_tops/base/` in dom0 (stock: `qvm.usb-keyboard.top` present; with the fix: absent).
