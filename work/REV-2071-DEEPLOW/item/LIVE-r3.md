# Verification of commit c0a15edb (tree a5cf1f56), REV-2071-DEEPLOW round 3

## Live run (15 Dec 22:11-22:45 UTC)

Bare-metal Qubes OS 4.3.2 (Xen 4.19.6, kernel 6.18.66-2.qubes.fc41, KSM off), qubes-core-dom0 4.3.53, python3-qubesadmin 4.3.36. RPMs securedrop-dom0-manager and securedrop-workstation-dom0-config 1.10.0~rc1 built with scripts/build-rpm.sh in quay.io/fedora/fedora:41, installed in dom0 with rpm --nodeps (the host lacks securedrop-workstation-keyring and grub2-xen-pvh) in turn from main b7f8edbd, the earlier PR head 9f77268 and this commit. Installed /usr/bin/securedrop-submission-key sha256: main c41718c7..., earlier head 2e9ea125..., this commit 1879d27e... (equal to files/securedrop-submission-key.py in tree a5cf1f56). Each case ran "securedrop-submission-key export --target usb" in a dom0 xfce4-terminal recorded with script(1); the folder was picked in vault's real qubes.SelectDirectory dialog (fedora-44-xfce, zenity 4.2.2, GTK 4.22.5) with xdotool. Drives: loop images inside vault mounted with udisksctl: "USB DISK" (vfat), "USBDISK" (vfat), "CLÉ" (ext4), "EXTDISK" (ext4) holding a folder named "a<ESC>[1;31mRED". dom0 sd-journalist.pub sha256 04cb2d51...

| Folder picked in vault | main b7f8edbd | earlier head 9f77268 | this commit |
|---|---|---|---|
| /run/media/user/USB DISK | "Selected folder is not on a USB drive: '/run/media/user/USB DISK'", re-prompt, n, "Error: export cancelled", exit 1, nothing written | (12 Dec proof: exported) | "Public key successfully exported to USB device", "USB drive unmounted", exit 0; drive unmounted; SecureDrop.asc sha256 04cb2d51... |
| /run/media/user/CLÉ | "Public key successfully exported to USB device", "WARNING: failed to unmount drive", exit 0; the key is at /run/media/user/CL/SecureDrop.asc on vault's /run tmpfs, nothing on the drive | exported to the drive, "USB drive unmounted", exit 0 | "Error: selected folder path is not ASCII", exit 1, no re-prompt, no SecureDrop.asc anywhere |
| /run/media/user/EXTDISK/a<ESC>[1;31mRED | "Selected folder is not on a USB drive: '/run/media/user/EXTDISK/a^[[1;31mRED'" printed raw (the dom0 terminal turns bold red), re-prompt, n, exit 1 | exported into that folder, "USB drive unmounted", exit 0 | "Error: selected folder path has control characters", exit 1, no re-prompt, nothing printed raw, nothing written |
| /run/media/user/USBDISK | exported, then "Failed to unmount drive" although the drive was unmounted, exit 0 | - | exported, "USB drive unmounted", exit 0; drive unmounted; sha256 04cb2d51... |
| /home/user/Documents | "Selected folder is not on a USB drive: /home/user/Documents", re-prompt, n, exit 1 | - | same as main |

Must keep working (checked on this commit): a plain ASCII label exports and unmounts (USBDISK); a label with a space exports (USB DISK); a folder outside /media is refused with the re-prompt and "n" cancels with exit 1 (Documents); every exported file matches dom0's sd-journalist.pub.
Not covered: drives passed through from sys-usb (loop devices stood in); the export to sd-admin. A first base attempt at CLÉ returned the drive's lost+found folder through GTK's location completion (key written to /run/media/user/CL/lost+found on tmpfs); it was repeated on the drive folder after removing lost+found, as recorded in the log.

## Unit tests and CI commands (quay.io/fedora/fedora:41, poetry)

| tree | test_exports_to_usb_path_with_space | ..._outside_printable_ascii[non-ascii] | [control-character] |
|---|---|---|---|
| this commit c0a15edb | PASSED | PASSED | PASSED |
| this commit, script reverted to b7f8edbd | FAILED (SubmissionKeyException: export cancelled) | FAILED (DID NOT RAISE) | FAILED (input called: 'Pick another folder? [Y/n] ') |
| current main c114b659 + new tests | FAILED | FAILED | FAILED |
| earlier head 9f77268 script + new tests | PASSED | FAILED (DID NOT RAISE) | FAILED (DID NOT RAISE) |

The three existing tests pass in every arm. make lint: exit 0 (ruff format, ruff check, mypy, shellcheck, zizmor, semgrep). make test-local: 293 passed, 238 skipped (main: 290 passed, 238 skipped). style-check --kind commit-msg: 0 failures, 0 warnings. style-check --kind shape: 0 failures, 2 same-stmt warnings (deeplow's two raises).
