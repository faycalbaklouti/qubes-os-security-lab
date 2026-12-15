Title: Initial setup ignores the "Automatically accept USB keyboard" checkbox

### Qubes OS release

Qubes OS 4.3 (qubes-anaconda-addon 4.3.4, also current `main`)

### Brief summary

The graphical initial setup never saves the "Automatically accept USB keyboard" checkbox. When a USB keyboard is detected the box starts ticked, and unticking it has no effect: sys-usb is still allowed to send keystrokes to dom0 without a prompt. A YubiKey or a wireless receiver plugged in during setup counts as a USB keyboard.

### Steps to reproduce

1. Install Qubes OS 4.3 with a USB keyboard (or a YubiKey) plugged in.
2. On the Qubes OS screen of initial setup, keep "Use a qube to hold all USB controllers" ticked and untick "Automatically accept USB keyboard".
3. Finish setup and run in dom0: `cat /etc/qubes/policy.d/50-config-input.policy`

### Expected behavior

`qubes.InputKeyboard * sys-usb dom0 deny`, and `rd.qubes.hide_all_usb` on the kernel command line.

### Actual behavior

`qubes.InputKeyboard * sys-usb dom0 allow`, and `usbcore.authorized_default=0` instead of `rd.qubes.hide_all_usb`, which is what you get with the box ticked.

### Additional information

`QubesOsSpoke.apply()` saves the mouse box (`allow_usb_mouse`) but has no line for `allow_usb_keyboard`. So the value from `service/qubes.py` (true when a USB keyboard was detected) always wins, and `ConfigureDefaultQubesTask` enables `pillar.qvm.usb-keyboard`. The opposite case is ignored too: ticking the box when no USB keyboard was detected leaves keyboard input from sys-usb denied.

Workaround: change `allow` to `deny` (or `ask default_target=dom0`) on the `qubes.InputKeyboard` line of `/etc/qubes/policy.d/50-config-input.policy`. Only do this if you have a keyboard that isn't connected to sys-usb.

I checked this in dom0 on Qubes OS 4.3. I loaded the installed spoke under real GTK with a stub service that reports a detected USB keyboard, unticked the box and called `apply()`. `AllowUsbKeyboard` stayed `True`, and the installed `ConfigureDefaultQubesTask` then queued `qubesctl top.enable qvm.usb-keyboard pillar=True`. `qubesctl state.show_sls` shows that pillar renders the `allow` line above. I did not run a full first boot. Fix: QubesOS/qubes-anaconda-addon#<PR>.

Written with AI assistance.
