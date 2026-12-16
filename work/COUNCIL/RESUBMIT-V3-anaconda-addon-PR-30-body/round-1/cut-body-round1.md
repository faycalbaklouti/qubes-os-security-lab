A sys-usb compromised by a malicious USB device, for example, could type commands into dom0 through its USB keyboard. That stays possible even after the user unticks "Automatically accept USB keyboard" in initial setup. On a fresh Qubes OS 4.3.2 install with the box unticked, initial setup still wrote `qubes.InputKeyboard * sys-usb dom0 allow`. When sys-usb's keyboard connected, dom0's qrexec log recorded `allowed to dom0`.

This happens on a graphical first boot when a USB keyboard is detected and "Use a qube to hold all USB controllers" is ticked. That's the default unless the system booted from a USB disk. The keyboard box starts ticked. Unticking it is the screen's only way to block this path. The same setting controls how dom0 boots. It still uses `usbcore.authorized_default=0` instead of `rd.qubes.hide_all_usb`, and the keyboard keeps working at the disk passphrase prompt.

`apply()` skipped the keyboard box, so the Initial Setup service kept its default: on when a USB keyboard is detected. It now saves the keyboard choice like the mouse choice. The same omission made ticking the box ineffective when no USB keyboard was detected. The fix should cover that case too.

A greyed-out keyboard box now saves as off, like the mouse box. If the user unticks sys-usb, leaves the screen and returns to tick sys-usb again, they must also retick the keyboard box. #27 reworks greyed-out boxes and merges cleanly with this branch.

Systems already installed with the box unticked keep `allow` until someone changes the policy line by hand.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on fresh Qubes OS 4.3.2 installs from the signed ISO, in a nested KVM VM with an emulated USB keyboard, and checked dom0 after the next boot. With the box unticked, the ISO's qubes-anaconda-addon 4.3.4-1 wrote `allow`, but a package built from this branch wrote `deny`, booted dom0 with `rd.qubes.hide_all_usb`, and dom0 denied sys-usb's keyboard by policy. With the box left ticked, the branch still wrote `allow`, and in every run sys-usb started and dom0 reached the login screen. No keystrokes entered a dom0 window. I checked the reverse case only in code. Hardware, UEFI and newer dom0 packages were untested. The logs, scripts, package hashes and screenshots are at PROOF_URL.

</details>

<details><summary>Decisive log lines</summary>

```
# 4.3.4-1 from the ISO, box unticked
qubes.InputKeyboard * sys-usb dom0 allow
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0

# this branch, box unticked
qubes.InputKeyboard * sys-usb dom0 deny
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-3+3-627-1-111+68284-0000_00_04.0-3: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:2

# this branch, box left ticked
qubes.InputKeyboard * sys-usb dom0 allow
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
```

</details>

Fixes QubesOS/qubes-issues#11408

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a nested VM, with nothing checked by hand.
