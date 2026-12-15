# Fact list for QubesOS/qubes-issues#11408 (D1.1, D1.2)

Written 14 Dec 2026 from the proof README and logs (tracker commit 608db4e1, folder `proofs/QubesOS__qubes-anaconda-addon__usb-keyboard`), the installer source (qubes-anaconda-addon `main` = `release4.3` = d19b7de1, version 4.3.4), the issue and PR as read from the snapshot of 15:59 UTC, and the qubes-doc page on USB qubes. Not from the earlier body.

Placement: V visible, F fold, P proof folder only, X dropped.

| # | Fact | Source | Place |
|---|---|---|---|
| 1 | With "Automatically accept USB keyboard" unticked in graphical initial setup, the installed system has `qubes.InputKeyboard * sys-usb dom0 allow` and `usbcore.authorized_default=0`, the same as with the box ticked | README result table; logs/30, 40, 44 | V |
| 2 | The box starts ticked when a USB keyboard is detected (`_allow_usb_keyboard = bool(self.usb_keyboards_detected)`, service/qubes.py line 116), so only a user who unticks it is affected | source at d19b7de1; screenshot 02 | V (one sentence) |
| 2a | The box's label is "Automatically accept USB keyboard (discouraged if non-USB keyboard is available)" (gui/spokes/qubes_os.py line 543); screenshot 02 shows the same label next to the unticked box | source at d19b7de1 (source-qubes_os-d19b7de1-excerpt.txt); screenshot 02 | V (added for round 4) |
| 2b | The fixed run used a qcow2 overlay of the same installed disk with the patched RPM installed before its first boot, so the fix was in place before initial setup ran. The networking step failed in all three runs, after the Salt step that writes the policy and kernel options | proof README Steps 2-3 and line 82 | V (added for round 4) |
| 3 | sys-usb is the qube that handles untrusted USB devices; the policy line gives it "permission to pass keyboard input to dom0" (qubes-doc, USB qubes, "Manual setup for USB keyboards") | https://doc.qubes-os.org/en/latest/user/advanced-topics/usb-qubes.html#manual-setup-for-usb-keyboards | V (grounds) |
| 4 | Shown: on the stock install with the box unticked, dom0 logged `qubes.InputKeyboard+usb-...: sys-usb -> dom0: allowed to dom0` when sys-usb's emulated USB keyboard connected | logs/44 | V |
| 5 | Not shown: keystrokes typed into a dom0 window ("the proof of the security-relevant behaviour is the qrexec policy decision") | README, "Not covered" | V (one short sentence) |
| 6 | The screen says of the detected keyboards: "If you disable the option above, they will not function in Qubes." | source lines 699-700; screenshot 02 | V (source of Expected) |
| 7 | An install with the fix gives `deny`, `rd.qubes.hide_all_usb` and `sys-usb -> dom0: denied: denied by policy` | README result table, row 2 | V (Expected values) |
| 8 | Cause: `QubesOsSpoke.apply()` saves the USB qube, sys-net-as-USB and mouse choices (lines 754-756) and has no line for the keyboard choice | source at d19b7de1 | X here; the PR carries it |
| 9 | Fix: QubesOS/qubes-anaconda-addon#30, open, one commit, three added lines; one review thread (ryrona2, about parentheses) ended with "Okay." | PR snapshot | V (link only) |
| 10 | The fix changes initial setup only; an installed system keeps the policy line and kernel option it got | follows from 1 and 9 | V (the one limitation) |
| 11 | The `qvm.usb-keyboard` top stays enabled after initial setup (seen in logs/30); re-running the `qvm.sys-usb` state would write `allow` again (read from the state, not run) | logs/30; reading | X (not run; not needed for the decision) |
| 12 | Ticking the box when no USB keyboard was detected is ignored too (read from the code, not run) | source | X here; the PR says it |
| 13 | A device with a keyboard interface such as a YubiKey is detected as a USB keyboard (not tested) | earlier body | X (not tested) |
| 14 | Test setup: fresh install from the signed 4.3.2 ISO in a KVM VM (PS/2 keyboard plus QEMU `usb-kbd` on xHCI); dom0 not updated; qubes-anaconda-addon 4.3.4-1 | README, Environment | V: "in a VM with an emulated USB keyboard"; rest P |
| 15 | Not tested: real hardware, UEFI, the kickstart `%addon` path | README | P (the PR lists it) |
| 16 | release4.2 (4.2.7) has the same three lines and no keyboard line (read, not run) | source | X (maintainers set `affects-4.3`; R4.2 not tested) |
| 17 | Screenshot 02: the Qubes OS screen with the box unticked, full 1280x800 VM framebuffer, looked at on 14 Dec (shows the unticked box and the INFO text of fact 6) | screenshots/02-stock-spoke-box-unticked.png | F |
| 18 | Stock-run log lines (initial setup journal, kernel command line, policy, sys-usb running, qrexec decisions) | logs/30, 40, 44 | F |
| 19 | Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md | tracker | V |
| 20 | Models (RESUBMIT-ATTRIB/attribution.json): finding unknown, verification Claude Opus 5.5, review Claude Opus 5.5; this text Claude Fable 5.2; critics of this text from the council record | attribution.json | V (model line) |

Thread state: no comment on the issue (live read 14 Dec 16:4x UTC, body sha256 1da485e8... equal to the snapshot). Labels: C: installer, P: default, needs diagnosis, pr submitted, affects-4.3. Nobody has quoted any sentence of the body.

Kind and priority: `[sec:mid]` stays. R/SEC-KIND-XFAM confirms no kind change for this issue or for its PR; the four grounds are filled from facts 1-5.
