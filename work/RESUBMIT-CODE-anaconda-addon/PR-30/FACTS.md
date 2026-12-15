# FACTS: QubesOS/qubes-anaconda-addon#30 (D1 fact list for the prose step)

Sources: the final diff (PR head `10761f1d`, tree `51f5b225`, unchanged since 12 Dec and kept, see DECISION.md), the proof README at tracker commit `608db4e1`, and this lane's checks (`logs/`). Each line ends with a placement hint (V visible, F fold, P proof folder only, X drop); the prose step decides. D2.1 allows a one-commit PR to reuse the commit body plus one verification sentence.

Proof link: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md

Title (unchanged): `Save the USB keyboard choice in initial setup [sec:mid]`. It is the commit subject plus the tag. QubesOS/qubes-issues#11408 carries the same tag.

## Symptom

- S1 In the graphical initial setup, unticking "Automatically accept USB keyboard" has no effect. The installed system still lets sys-usb's USB keyboard reach dom0 without a prompt: the policy is `qubes.InputKeyboard * sys-usb dom0 allow`, and dom0 boots with `usbcore.authorized_default=0` instead of `rd.qubes.hide_all_usb`. [V]
- S2 The reverse case is ignored too: ticking the box when no USB keyboard was detected leaves sys-usb's keyboard denied. This comes from reading the code and the internal stub harness, not from a live run. [V as one clause, or F]

## Who hits it, and when

- W1 A graphical first boot of Qubes OS 4.3 with "Use a qube to hold all USB controllers" ticked and a USB keyboard detected, so the keyboard box starts ticked, and the user unticks it. The sys-usb box is ticked by default unless the system booted from a USB disk. [V]
- W2 "USB keyboard" means any USB input device that udev marks `ID_INPUT_KEYBOARD=1` and that isn't on a controller kept in dom0 with `rd.qubes.dom0_usb=` (`usb_keyboard_present()` in `utils.py`). Devices with a keyboard interface, such as a YubiKey, count too. That is from the code; no real YubiKey was tested. [F]
- W3 The text-mode initial setup has no keyboard box. A kickstart `%addon` sets the option without this screen. Neither is affected. [V as one clause]
- W4 The box came with commit `5574ba8` (Marek Marczykowski-Górecki, 2023-01-25, "Allow enabling sys-usb even if USB keyboard is detected", for QubesOS/qubes-issues#7674). That commit added the box and its `refresh()` line but no save line, so every release with the box (R4.2.0 and later) has the bug. `release4.2` has the same code, but Qubes OS 4.2 has been unsupported since 2026-06-21, so only 4.3 matters and there is no backport. [F, or X]
- W5 Initial setup runs once at first boot, from the package on the installation image, before dom0 gets updates. Users get the fix from an image built with it. Systems already installed with the box unticked keep `allow` until the policy line is changed by hand. [V as one sentence, or F]

## Security grounds (D4.1; first lines of the body, before any code name)

- G1 Attacker: a compromised sys-usb, for example one taken over through a malicious USB device. Qubes OS treats sys-usb as untrusted. [V]
- G2 Boundary: keystrokes from sys-usb's USB keyboard reach dom0 as if the user typed them (`qubes.InputKeyboard`), so a compromised sys-usb could type commands into dom0. [V]
- G3 Precondition: a graphical first boot with a USB keyboard detected and sys-usb created, and the user unticked the box to turn this path off. Unticking is a non-default choice, but it is the only way this screen offers to turn the path off. [V]
- G4 Shown: on a fresh Qubes OS 4.3.2 install from the signed ISO with the box unticked, dom0's policy read `allow`, and dom0's qrexec log showed `sys-usb -> dom0: allowed to dom0` when sys-usb's keyboard connected. With the fix, the policy read `deny` and the log showed `denied by policy`. No keystrokes were typed into a dom0 window; the proof is dom0's policy decision. [V as one sentence; the detail lives in the table and folds]

## Cause

- C1 When the user leaves the Qubes OS screen, `QubesOsSpoke.apply()` saves every check box into the setup service. It had no line for this box, so the service kept its start value: on when a USB keyboard is detected, off otherwise. [V]

## The change

- X1 The PR adds the missing line to `apply()`, written like the mouse line above it. It is one statement; black's 88-column wrap makes it three lines. [V]
- X2 Behaviour change (D2.3): the saved value is the box's effective state, so a greyed-out box saves as off, as the mouse box already does. Users see one difference. With a keyboard detected: untick sys-usb, leave the screen, come back and tick sys-usb again. The keyboard box now shows unticked (with the INFO text) and has to be ticked again. The old body already said this. [V as one or two sentences]
- X3 A second effect of the same rule, from reading `service/tasks.py` (not run). When sys-usb isn't created at setup (its box unticked, or the system booted from a USB disk), the stock code still enables the `qvm.usb-keyboard` Salt pillar whenever a keyboard was detected, and leaves it enabled after setup. With the fix, that pillar is no longer enabled, so a sys-usb created later with Salt doesn't accept the USB keyboard unless the user enables the pillar, the same as for the mouse. [F, or X]

## Why this change (only if a maintainer would ask)

- Y1 `apply()` is the one place the GUI saves the screen's choices, and the new line uses the same helper as every other box. The repository has no test suite (CI builds, installs and checks reproducibility of the RPM), so the PR adds no test. [X, unless a maintainer asks]

## Verification

- V1 Tested end to end on a fresh Qubes OS 4.3.2 install from the signed ISO, in a nested KVM VM with an emulated USB keyboard on xHCI. Copies of the installed disk were made before the first boot: one kept the ISO's qubes-anaconda-addon-4.3.4-1, and the others got an RPM built from `d19b7de` plus this commit. "Use a qube to hold all USB controllers" stayed ticked, the keyboard box was set, and dom0 was checked after the next boot. [V, one or two sentences]
- V2 The one table (D1.3, three rows) [V]:

| | `qubes.InputKeyboard` policy | dom0 `/proc/cmdline` | sys-usb's USB keyboard (dom0 qrexec log) |
|---|---|---|---|
| 4.3.4-1 (ISO), box unticked | `allow` | `usbcore.authorized_default=0` | `sys-usb -> dom0: allowed to dom0` |
| this PR, box unticked | `deny` | `rd.qubes.hide_all_usb` | `sys-usb -> dom0: denied: denied by policy` |
| this PR, box left ticked | `allow` | `usbcore.authorized_default=0` | `sys-usb -> dom0: allowed to dom0` |

- V3 In all three runs sys-usb was created with the USB controller and started on the next boot, and dom0 reached the login screen. [V or F]
- V4 The first-boot VM had no emulated IOMMU, so the later "Setup networking" step failed the same way in all three runs. The reboot checks ran with an IOMMU. [F]
- V5 Packages: the ISO's `qubes-anaconda-addon-4.3.4-1.fc41` (its `qubes_os.py` is identical to `main`'s) and `4.3.4-1.1.usbkbd.fc41`, built with `rpmbuild` from the upstream spec in a `fedora:41` container, whose `qubes_os.py` is the PR head's file byte for byte (sha256 `b47816b7...`). [F or P]
- V6 CI: GitLab pipeline https://gitlab.com/QubesOS/qubes-anaconda-addon/-/pipelines/3190551200 (sources, build, install, repro for host-fc41) passed on the PR. [X; GitHub shows it]
- V7 The old body says "pylint reports the same 66 messages on `qubes_os.py` with and without this commit, and black leaves the new lines alone". This repository's CI runs neither, and D2.5 keeps local commands out of the visible text. This lane didn't re-run pylint. [X]
- V8 The internal stub harness (three arms) is lane evidence only, unpublished. [X]
- V9 Folds: the current body's three `<details>` blocks (before, after, box left ticked) hold the verbatim traces, and their lines match `logs/30`-`46` at `608db4e1`. D2.6 keeps one fold per run. [F]

## Limitations

- L1 Not tested: real hardware, UEFI, and the kickstart `%addon` path (`apply()` only runs when the user leaves the GUI screen). [V, one sentence]
- L2 Also not tested: a real YubiKey, dom0 updated past the ISO packages (the Salt states came from the ISO's qubes-mgmt-salt-dom0-virtual-machines-4.3.18), and typing into a dom0 window. [F or P]
- L3 Already installed systems aren't repaired (W5). [V or F]

## References

- `Fixes QubesOS/qubes-issues#11408` [V, trailer]
- The proof README link above [V]
- Commit `5574ba8` / QubesOS/qubes-issues#7674 [F or X]
- Open PRs #27 (unticks choices whose dependencies are unticked), #28 and #29 touch the same file. Each still merges cleanly with this PR (`git merge-tree`, 15 Dec). The old body names #27 because it reworks greyed-out boxes. [V as one clause for #27, or X]

## Models (for the `Models used:` line; from RESUBMIT-ATTRIB `attribution.json` and this lane)

- finding: unknown (the attribution record names no finder)
- verification: Claude Opus 5.5 (live first-boot runs, 12 Dec)
- patch: Claude Opus 5.5 (12 Dec). Claude Fable 5.2 wrote it again from `main` on 14 Dec, byte-identical, and the code is kept.
- review: the shape round in `COUNCIL/RESUBMIT-CODE-anaconda-addon-30/round-1` (critic models in its SUMMARY.md). The 14 Dec security-grounds edit was reviewed by Claude Opus 5.5.
- text: the prose step's model. The body now on the PR is by Claude Opus 5.5.

## Keep out (X)

- Lab details: AWS, KSM, host and lab names, lane and item IDs, our tool names.
- How the runs were driven (VNC, QMP, hot-removing the emulated USB keyboard to type the LUKS passphrase): P only.
- The resolved parentheses thread with ryrona2.
