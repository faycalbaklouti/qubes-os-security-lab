# Facts for QubesOS/qubes-issues#11408 (body rewrite)

Title (unchanged): Initial setup ignores unticking "Automatically accept USB keyboard" [sec:mid]

- What the user sees: in graphical initial setup, unticking "Automatically accept USB keyboard" has no effect. The installed system still lets sys-usb pass keyboard input to dom0 without a prompt, the same as with the box ticked.
- Who hits it and when: users of graphical initial setup on a machine where a USB keyboard is detected (the box then starts ticked) who untick the box. The box label is "Automatically accept USB keyboard (discouraged if non-USB keyboard is available)". The text-mode initial setup has no keyboard option.
- Security grounds (kind sec, priority mid; confirmed, no kind change): attacker = whoever compromises sys-usb, the qube that handles untrusted USB devices (for example through a malicious USB device). What they control: the input sys-usb sends. Boundary: sys-usb to dom0; the policy line gives sys-usb permission to pass keyboard input to dom0, so keystrokes from sys-usb reach dom0 as if the user typed them. Precondition: graphical install, USB keyboard detected, user unticked the box (the user's explicit choice to turn this off). What was shown: on a fresh Qubes OS 4.3.2 install in a VM with an emulated USB keyboard, with the box unticked, the policy said allow and dom0's qrexec policy daemon logged the sys-usb keyboard connection as allowed. Not shown: keystrokes typed from sys-usb into a dom0 window.
- Release: Qubes OS 4.3.2, qubes-anaconda-addon 4.3.4-1 (same code on current main).
- Steps a maintainer can follow:
  1. Install Qubes OS 4.3.2 on a machine with a USB keyboard attached (the test used a VM with a PS/2 keyboard plus QEMU's emulated USB keyboard).
  2. In graphical initial setup, on the Qubes OS screen, keep "Use a qube to hold all USB controllers" ticked and untick "Automatically accept USB keyboard". Screenshot of that screen with the box unticked (full VM screen, checked): https://github.com/faycalbaklouti/qubes-os-security-lab/raw/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/screenshots/02-stock-spoke-box-unticked.png
  3. Finish setup, reboot, and run in dom0: `grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy` and `cat /proc/cmdline`.
- Expected (observation from the run with the fix, and the screen's own text): `qubes.InputKeyboard * sys-usb dom0 deny`, and `rd.qubes.hide_all_usb` on the dom0 kernel command line. The setup screen says of the detected USB keyboards: "If you disable the option above, they will not function in Qubes."
- Actual (stock run, box unticked), decisive lines:
  qubes.InputKeyboard * sys-usb dom0 allow
  ... rhgb quiet usbcore.authorized_default=0
  and when sys-usb starts, dom0 logs:
  qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
- Cause pointer: initial setup's apply step saves the mouse choice but has no line for the keyboard choice, so the value set at startup (true whenever a USB keyboard is detected) always wins. Missing since the option was added in QubesOS/qubes-anaconda-addon#15. The open fix PR explains it in full.
- Fix: QubesOS/qubes-anaconda-addon#30 (open). It carries the explanation and the before/after test.
- Limitation that matters: the fix changes initial setup only. Systems already installed with the box unticked keep the allow line and kernel options until changed by hand (initial setup doesn't run again).
- Workaround on an affected system: change the line in /etc/qubes/policy.d/50-config-input.policy to `qubes.InputKeyboard * sys-usb dom0 deny` (this is the value the fixed setup writes).
- Proof page (logs, scripts, screenshots, the model for each step): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md
- Decisive trace for the fold (stock install, box unticked):
  $ rpm -q qubes-anaconda-addon
  qubes-anaconda-addon-4.3.4-1.fc41.noarch
  $ grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy
  qubes.InputKeyboard * sys-usb dom0 allow
  $ journalctl -b | grep qubes.InputKeyboard
  qrexec-policy-daemon[8492]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
- Dropped on purpose (true or untested, but not needed): YubiKey-style devices being detected as keyboards (not tested), re-running the Salt state later (read from code, not run), the reverse case (ticking the box with no USB keyboard), nested-VM details.
- Disclosure sentence facts: an AI agent ran the install tests and wrote this text; nothing was checked by hand by a person.

Format: QubesOS/qubes-issues, an edit in place of our own open issue. Use the six template headings exactly, nothing else: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information. Expected and Actual are observations, one line each plus the decisive output lines. Additional information points (cause, fix link, proof, workaround, limitation), it doesn't narrate. At most one <details> fold with the decisive lines of the observed trace; full logs stay on the proof page. No mentions (the issue is already open). No lab host or lab qube names, no lane or audit IDs, no model names except in the last line. The body ends with exactly one line of the form `Written with AI assistance: <what the AI did and what was checked by hand>.` and has no other model line; the proof page lists the model for each step.
