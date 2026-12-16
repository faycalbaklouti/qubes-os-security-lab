A sys-usb compromised by a malicious USB device, for example, could type commands into dom0 through its USB keyboard. That stays possible even after the user unticks "Automatically accept USB keyboard" in initial setup. With the box unticked, Qubes OS 4.3.2 still wrote `qubes.InputKeyboard * sys-usb dom0 allow`. When sys-usb's keyboard connected, dom0's qrexec log showed it allowed to dom0.

This happens on a graphical first boot when a USB keyboard is detected and "Use a qube to hold all USB controllers" is ticked. That's the default unless the system booted from a USB disk. Ignoring the choice also leaves dom0 booting with `usbcore.authorized_default=0` instead of `rd.qubes.hide_all_usb`, and the keyboard keeps working at the disk passphrase prompt.

`apply()` skipped the keyboard box, so the Initial Setup service kept its default: on when a USB keyboard is detected. It now saves the keyboard choice. When no USB keyboard was detected, ticking the box also had no effect.

A greyed-out keyboard box now saves as off, like the mouse box. Users who untick sys-usb, leave the screen and return to retick sys-usb must also retick the keyboard box.

Existing installs with the box unticked keep `allow` until the policy line is changed by hand.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on fresh Qubes OS 4.3.2 installs from the signed ISO, in a nested KVM VM with an emulated USB keyboard, and checked dom0 after the next boot. With the box unticked, the ISO's qubes-anaconda-addon 4.3.4-1 wrote `allow`, but a package built from this branch wrote `deny`, booted dom0 with `rd.qubes.hide_all_usb`, and dom0 denied sys-usb's keyboard by policy. With the box left ticked, the branch still wrote `allow`, and in every run sys-usb started and dom0 reached the login screen. I didn't type keys into a dom0 window, run the reverse case, or test real hardware, UEFI or newer dom0 packages. The logs, scripts, package hashes and screenshots are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/03021317d3860b313dcf6cf8de0c866aaa9fde6d/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md.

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
