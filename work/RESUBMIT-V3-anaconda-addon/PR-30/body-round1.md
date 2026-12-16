A compromised sys-usb, for example one taken over through a malicious USB device, could type commands into dom0 through its USB keyboard. That stays possible even after the user unticks "Automatically accept USB keyboard" in initial setup. On a fresh Qubes OS 4.3.2 install with the box unticked, initial setup still wrote `qubes.InputKeyboard * sys-usb dom0 allow`. When sys-usb's keyboard connected, dom0's qrexec log showed it allowed to dom0.

This happens on a graphical first boot when a USB keyboard is detected and "Use a qube to hold all USB controllers" is ticked. That box is ticked by default unless the system booted from a USB disk. The keyboard box then starts ticked, and unticking it is the only way this screen offers to turn the path off. The same option also picks dom0's boot option. So the system still boots with `usbcore.authorized_default=0` instead of `rd.qubes.hide_all_usb`, and the keyboard keeps working at the disk passphrase prompt.

`apply()` saved every box on the Qubes OS screen except this one. So the Initial Setup service kept the box's start value, which is on when a USB keyboard is detected. This commit saves the box the same way as the mouse box above it. The reverse case was ignored for the same reason: ticking the box when no USB keyboard was detected had no effect. It should work now too, but I only checked that case in the code and did not run it.

Saving the box as shown has one side effect: a greyed-out keyboard box now saves as off, as the mouse box already does. Say the user unticks sys-usb, leaves the screen, comes back and ticks sys-usb again. The keyboard box is then unticked and has to be ticked again. #27 reworks greyed-out boxes, and it merges cleanly with this branch.

Systems already installed with the box unticked keep `allow` until someone changes the policy line by hand.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on fresh Qubes OS 4.3.2 installs from the signed ISO, in a nested KVM VM with an emulated USB keyboard, and checked dom0 after the next boot. With the box unticked, the ISO's qubes-anaconda-addon 4.3.4-1 wrote `allow`, but a package built from this branch wrote `deny`, booted dom0 with `rd.qubes.hide_all_usb`, and dom0 denied sys-usb's keyboard by policy. With the box left ticked, the branch still wrote `allow`, and in every run sys-usb started and dom0 reached the login screen. No keystrokes were typed into a dom0 window, and I did not test real hardware, UEFI, or a dom0 updated past the ISO's packages. The logs, scripts, package hashes and screenshots are at PROOF_URL.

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
