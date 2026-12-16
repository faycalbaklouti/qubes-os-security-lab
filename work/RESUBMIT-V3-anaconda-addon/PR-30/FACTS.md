# Facts for the description of QubesOS/qubes-anaconda-addon#30

How to use this sheet: write the PR description from these facts only. Describe the branch as it is now; say nothing about earlier versions of this PR or how the bug was found. Don't write an AI disclosure line; one is added after your text. End your text with the line `Fixes QubesOS/qubes-issues#11408`. Where the proof link goes, write PROOF_URL exactly.

Title (the judge keeps it; not part of the body): `Save the USB keyboard choice in initial setup [sec:mid]`

The branch has one commit on `main`, `Save the USB keyboard choice in initial setup`. It adds one statement, on one line like its neighbours since the 16 Dec amend that fepitre asked for, to `QubesOsSpoke.apply()` in `org_qubes_os_initial_setup/gui/spokes/qubes_os.py`. Its commit message:

```
apply() saved every option of the Qubes OS screen except "Automatically
accept USB keyboard". Unticking it after a USB keyboard was detected had
no effect: qubes.InputKeyboard from sys-usb to dom0 was still set to
allow. Ticking it when no USB keyboard was detected was ignored too.
```

## Security grounds (first lines of the body)

- Attacker: a compromised sys-usb, for example one taken over through a malicious USB device. Qubes OS treats sys-usb as untrusted.
- What it controls, and the boundary: sys-usb forwards its USB keyboard to dom0 through `qubes.InputKeyboard`. When that call is allowed, keystrokes from sys-usb reach dom0 as if the user typed them, so a compromised sys-usb could type commands into dom0.
- Precondition: a graphical first boot of Qubes OS 4.3 with a USB keyboard detected and "Use a qube to hold all USB controllers" ticked (the default, unless the system booted from a USB disk), where the user unticked "Automatically accept USB keyboard" to turn that path off. The box starts ticked when a USB keyboard is detected, and unticking it is the only way this screen offers to turn the path off.
- Shown: on a fresh Qubes OS 4.3.2 install from the signed ISO, with the box unticked, the stock package wrote `qubes.InputKeyboard * sys-usb dom0 allow`, and dom0's qrexec log showed `sys-usb -> dom0: allowed to dom0` when sys-usb's USB keyboard connected. No keystrokes were typed into a dom0 window; the proof is dom0's policy decision.

## What goes wrong for the user

- Unticking "Automatically accept USB keyboard" in the graphical initial setup has no effect. dom0 still accepts sys-usb's USB keyboard without a prompt.
- The same saved option also picks dom0's boot option: with the box unticked, the stock system still boots with `usbcore.authorized_default=0` instead of `rd.qubes.hide_all_usb`, so the USB keyboard keeps working in dom0 at the disk passphrase prompt.
- The reverse is ignored too: ticking the box when no USB keyboard was detected has no effect (from the code; not run).

## Cause

- When the user leaves the Qubes OS screen, `QubesOsSpoke.apply()` saves each check box into the Initial Setup service, one line per box. It had no line for this box, so the service kept its start value: on when a USB keyboard is detected, off otherwise.

## The change

- The commit adds the missing line, written like the mouse line above it.
- One user-visible difference beyond the fix, because the saved value is the box as shown: a greyed-out box (sys-usb unticked) now saves as off, as the mouse box already does. So with a USB keyboard detected, if the user unticks sys-usb, leaves the screen, comes back and ticks sys-usb again, the keyboard box shows unticked and has to be ticked again.
- Open PR #27 reworks greyed-out boxes; the two branches merge cleanly.

## Limits (one sentence in the body at most)

- Initial setup runs once, at first boot, from the package on the installation image. Systems already installed with the box unticked keep `allow` until the policy line is changed by hand; the fix reaches new installs through an image built with it.

## Verification (for the Testing and verification fold, three to five sentences)

- End to end on a fresh Qubes OS 4.3.2 install from the signed ISO, in a nested KVM VM with an emulated USB keyboard on xHCI.
- Before the first boot I made copies of the installed disk. One kept the ISO's qubes-anaconda-addon 4.3.4-1. The others got an RPM built from `main` plus this commit, whose spoke file is the branch's file byte for byte.
- In initial setup "Use a qube to hold all USB controllers" stayed ticked and the keyboard box was set as in the table; dom0 was checked after the next boot:

| | `qubes.InputKeyboard` policy | dom0 boot option | sys-usb's USB keyboard (dom0 qrexec log) |
|---|---|---|---|
| 4.3.4-1 from the ISO, box unticked | `allow` | `usbcore.authorized_default=0` | allowed to dom0 |
| this branch, box unticked | `deny` | `rd.qubes.hide_all_usb` | denied by policy |
| this branch, box left ticked (normal use) | `allow` | `usbcore.authorized_default=0` | allowed to dom0 |

- In all three runs sys-usb was created with the USB controller and started on the next boot, and dom0 reached the login screen.
- Not tested: real hardware, UEFI, and dom0 updated past the ISO's packages.
- The proof page has every log, the scripts, the package hashes and full-screen screenshots: PROOF_URL

## Decisive lines (one plain fold below the testing fold may quote these)

```
# 4.3.4-1 from the ISO, box unticked (logs/44-stock-reboot2-sysusb-input.txt)
qubes.InputKeyboard * sys-usb dom0 allow
2026-12-12T19:24:55+00:00 dom0 qrexec-policy-daemon[8492]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0

# this branch, box unticked (logs/45-patched-unticked-reboot2-sysusb-input.txt)
qubes.InputKeyboard * sys-usb dom0 deny
2026-12-12T19:43:46+00:00 dom0 qrexec-policy-daemon[6333]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-3+3-627-1-111+68284-0000_00_04.0-3: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:2

# this branch, box left ticked (logs/46-patched-ticked-reboot-sysusb-input.txt)
qubes.InputKeyboard * sys-usb dom0 allow
2026-12-12T20:20:17+00:00 dom0 qrexec-policy-daemon[5731]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
```

## References

- `Fixes QubesOS/qubes-issues#11408` (the last line of your text)
