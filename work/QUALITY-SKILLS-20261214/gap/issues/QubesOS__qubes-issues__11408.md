Target: https://github.com/QubesOS/qubes-issues/issues/11408 (no comments, nothing quoted; checked 14 Dec 2026)
Current visible words: 440. Proposed: see the count in GAP-REPORT.md.
What changes: the grounds paragraph comes right after a one-sentence summary. The qrexec log line is dropped, because the policy line already proves the claim. The YubiKey, text-mode and Salt-pillar notes are cut to one clause, or left to the PR. The screenshot stays, because it shows the user's action.

--- TITLE ---
Initial setup ignores unticking "Automatically accept USB keyboard" [sec:mid]

--- BODY ---
### Qubes OS release

Qubes OS 4.3.2 (qubes-anaconda-addon 4.3.4, same code as `main`).

### Brief summary

In graphical initial setup, unticking "Automatically accept USB keyboard" has no effect. The installed system still lets sys-usb send keystrokes to dom0 without a prompt.

Security grounds: keystrokes from sys-usb reach dom0 as if the user typed them, so a compromised sys-usb (for example through a malicious USB device) can run commands in dom0. Unticking the box is how a user turns that off. In the stock run the policy stayed `allow` and dom0 accepted sys-usb's keyboard.

### Steps to reproduce

1. Install Qubes OS 4.3.2 on a machine with a USB keyboard attached.
2. In initial setup, keep "Use a qube to hold all USB controllers" ticked and untick "Automatically accept USB keyboard":
   ![Initial setup, Qubes OS screen with the USB keyboard box unticked](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/screenshots/02-stock-spoke-box-unticked.png)
3. Finish setup, reboot, and run in dom0: `grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy; cat /proc/cmdline`

### Expected behavior

`qubes.InputKeyboard * sys-usb dom0 deny`, and `rd.qubes.hide_all_usb` on the kernel command line.

### Actual behavior

`qubes.InputKeyboard * sys-usb dom0 allow`, and no `rd.qubes.hide_all_usb`: the same as with the box ticked.

### Additional information

`QubesOsSpoke.apply()` saves the mouse box but not `allow_usb_keyboard`, so the value set at startup (true whenever a USB keyboard is detected) always wins. Ticking the box without a detected keyboard is ignored too. Existing installs keep `allow` until the line is changed by hand. Fix and test: QubesOS/qubes-anaconda-addon#30. Record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md

Written with AI assistance.
