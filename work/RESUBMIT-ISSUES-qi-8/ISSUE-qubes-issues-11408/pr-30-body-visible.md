Body of QubesOS/qubes-anaconda-addon#30 as of the snapshot of 14 Dec 15:59 UTC (visible part).

Unticking "Automatically accept USB keyboard" in initial setup had no effect. `apply()` saved every option of the Qubes OS screen except this one, so when a USB keyboard was detected, `pillar.qvm.usb-keyboard` was still enabled and sys-usb could send keystrokes to dom0 without a prompt. Ticking the box with no USB keyboard detected was ignored too.

Keystrokes from sys-usb reach dom0 as if the user typed them, so a compromised sys-usb (for example one taken over through a malicious USB device) could run commands in dom0; unticking the box is how the user turns that off. The tests below show the stock addon still writing the `allow` policy and dom0 allowing sys-usb's keyboard with the box unticked.

This adds the missing line, written the same way as the mouse line above it.

With sys-usb unticked, the keyboard box is greyed out and is now saved as off, like the mouse box. One sequence changes for a detected keyboard: untick sys-usb, leave the screen, come back and tick sys-usb again. The keyboard box then shows unticked (with the INFO text) and has to be ticked again. #27 reworks greyed-out boxes; the two merge cleanly.

Tested end to end on a fresh install from the signed Qubes OS 4.3.2 ISO, in a nested KVM VM with an emulated USB keyboard on xHCI. Before the first boot I made copies of the installed disk. One kept the ISO's qubes-anaconda-addon-4.3.4-1; the others got an RPM built from `d19b7de` plus this commit. In initial setup I kept "Use a qube to hold all USB controllers" ticked, set the keyboard box, and checked dom0 after the next boot:

| | `qubes.InputKeyboard` policy | dom0 `/proc/cmdline` | sys-usb's USB keyboard (dom0 qrexec log) |
|---|---|---|---|
| 4.3.4-1 (ISO), box unticked | `allow` | `usbcore.authorized_default=0` | `sys-usb -> dom0: allowed to dom0` |
| this PR, box unticked | `deny` | `rd.qubes.hide_all_usb` | `sys-usb -> dom0: denied: denied by policy` |
| this PR, box left ticked | `allow` | `usbcore.authorized_default=0` | `sys-usb -> dom0: allowed to dom0` |

In all three runs sys-usb was created with the USB controller and started on the next boot, and dom0 reached the login screen. The first-boot VM had no emulated IOMMU, so the later "Setup networking" step failed the same way in all three runs; the reboot checks ran with one. pylint reports the same 66 messages on `qubes_os.py` with and without this commit, and black leaves the new lines alone.

Not tested: real hardware, UEFI, a real YubiKey, dom0 updated past the ISO packages, and the kickstart `%addon` path (this line only runs when the screen is left in the GUI). No keystrokes were typed into a dom0 window; the proof is dom0's qrexec decision. Logs, package hashes, scripts and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md

[folded traces and trailer lines left out of this copy]
