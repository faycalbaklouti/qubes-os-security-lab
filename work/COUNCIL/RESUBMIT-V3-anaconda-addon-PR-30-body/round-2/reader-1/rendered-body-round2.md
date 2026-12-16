A sys-usb compromised by a malicious USB device, for example, could type commands into dom0 through its USB keyboard. This works even after the user unticks "Automatically accept USB keyboard" in initial setup. With the box unticked, Qubes OS 4.3.2 still wrote `qubes.InputKeyboard * sys-usb dom0 allow`. When sys-usb's keyboard connected, dom0's qrexec log recorded `allowed to dom0`.

This happens on a graphical first boot when a USB keyboard is detected and "Use a qube to hold all USB controllers" is ticked. That's the default unless the system booted from a USB disk. The keyboard box starts ticked. Ignoring the choice also leaves dom0 booting with `usbcore.authorized_default=0` instead of `rd.qubes.hide_all_usb`, and the keyboard keeps working at the disk passphrase prompt.

`apply()` skipped the keyboard box, so the Initial Setup service kept its default: on when a USB keyboard is detected. It now saves the keyboard choice. When no USB keyboard was detected, ticking the box also had no effect. The fix should cover both cases.

A greyed-out keyboard box now saves as off, like the mouse box. Users who untick sys-usb, leave the screen and return to retick sys-usb must also retick the keyboard box.

Existing installs with the box unticked keep `allow` until the policy line is changed by hand.

[collapsed: Testing and verification]

[collapsed: Decisive log lines]

Fixes QubesOS/qubes-issues#11408

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a nested VM, with nothing checked by hand.
