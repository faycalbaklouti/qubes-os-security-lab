A compromised sys-usb can type into dom0 even after the user turned its USB keyboard off in initial setup. On a graphical first boot with a USB keyboard detected and sys-usb ticked, unticking "Automatically accept USB keyboard" has no effect, and `qubes.InputKeyboard` from sys-usb to dom0 stays at `allow`. On a fresh 4.3.2 install with the box unticked, dom0's qrexec log showed sys-usb's keyboard allowed to dom0.

`apply()` saved every option of the Qubes OS screen except this one. The service therefore kept its start value, which is on when a USB keyboard is detected and off otherwise. The same value also picks dom0's boot option. With the box unticked, the system still boots with `usbcore.authorized_default=0` instead of `rd.qubes.hide_all_usb`. In the other direction, ticking the box when no USB keyboard was detected was ignored too.

This commit saves the box the same way as the mouse box above it. Because the saved value is the box as shown, a greyed-out box (sys-usb unticked) now saves as off, as the mouse box already does. So if the user unticks sys-usb, leaves the screen, comes back and ticks sys-usb again, they have to tick the keyboard box again.

Systems already installed with the box unticked keep `allow` until someone changes the policy line by hand. This branch and #27 merge cleanly.

<details><summary><strong>Testing and verification</strong></summary>

I installed Qubes OS 4.3.2 from the signed ISO in a nested KVM VM with an emulated USB keyboard on xHCI. Before the first boot I copied the disk, so I could compare the ISO's qubes-anaconda-addon 4.3.4-1 with a build of `main` plus this commit. With the keyboard box unticked, the stock package wrote `allow` and dom0 allowed sys-usb's keyboard, while this branch wrote `deny`, booted with `rd.qubes.hide_all_usb` and denied the keyboard by policy. With the box left ticked, this branch still wrote `allow`, and in every run sys-usb started and dom0 reached the login screen. I did not test real hardware, UEFI, or a dom0 updated past the ISO's packages. All logs, scripts, package hashes and screenshots are at PROOF_URL

</details>

<details><summary>Decisive log lines</summary>

```
# 4.3.4-1 from the ISO, box unticked
qubes.InputKeyboard * sys-usb dom0 allow
2026-12-12T19:24:55+00:00 dom0 qrexec-policy-daemon[8492]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0

# this branch, box unticked
qubes.InputKeyboard * sys-usb dom0 deny
2026-12-12T19:43:46+00:00 dom0 qrexec-policy-daemon[6333]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-3+3-627-1-111+68284-0000_00_04.0-3: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:2

# this branch, box left ticked
qubes.InputKeyboard * sys-usb dom0 allow
2026-12-12T20:20:17+00:00 dom0 qrexec-policy-daemon[5731]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
```

</details>

Fixes QubesOS/qubes-issues#11408
