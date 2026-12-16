A sys-usb compromised by a malicious USB device, for example, could type commands into dom0 through its USB keyboard. That stays possible even after the user unticks "Automatically accept USB keyboard" in initial setup. On a fresh Qubes OS 4.3.2 install with the box unticked, initial setup still wrote `qubes.InputKeyboard * sys-usb dom0 allow`. When sys-usb's keyboard connected, dom0's qrexec log recorded `allowed to dom0`.

This happens on a graphical first boot when a USB keyboard is detected and "Use a qube to hold all USB controllers" is ticked. That's the default unless the system booted from a USB disk. The keyboard box starts ticked. Unticking it is the screen's only way to block this path. The same setting controls how dom0 boots. It still uses `usbcore.authorized_default=0` instead of `rd.qubes.hide_all_usb`, and the keyboard keeps working at the disk passphrase prompt.

`apply()` skipped the keyboard box, so the Initial Setup service kept its default: on when a USB keyboard is detected. It now saves the keyboard choice like the mouse choice. The same omission made ticking the box ineffective when no USB keyboard was detected. The fix should cover that case too.

A greyed-out keyboard box now saves as off, like the mouse box. If the user unticks sys-usb, leaves the screen and returns to tick sys-usb again, they must also retick the keyboard box. #27 reworks greyed-out boxes and merges cleanly with this branch.

Systems already installed with the box unticked keep `allow` until someone changes the policy line by hand.

[collapsed: Testing and verification]

[collapsed: Decisive log lines]

Fixes QubesOS/qubes-issues#11408

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a nested VM, with nothing checked by hand.
