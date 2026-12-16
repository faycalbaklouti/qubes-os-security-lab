`securedrop-submission-key export --target usb` refuses a folder on a USB drive whose label has a space, such as "USB DISK". It says "Selected folder is not on a USB drive" and asks for another folder, so users with such a label can't export the public key to USB. The prefix check ran on the `shlex.quote()` output, and quoting a path with a space adds a leading quote. Separately, every successful export printed "Failed to unmount drive" even though the drive was unmounted.

This change checks the `/media/` or `/run/media/` prefix on the unquoted path. The shell commands still get the quoted path. As deeplow suggested in review, the path from vault's folder dialog is now also decoded as strict ASCII, and anything outside printable ASCII is refused. Before this, decoding ignored errors, so a folder named `CLÉ` became `CL`. The key then went to a folder in vault that isn't on the drive, and the export still reported success. Control characters in a folder name were printed raw into the dom0 terminal. After a successful unmount, the script now prints "USB drive unmounted".

One limitation: the whole selected folder path must now be printable ASCII.

The tests are in a second commit because they fail without the fix.

## Test plan
<!-- Delete this section if not applicable (e.g., some docs-only changes) -->
- [ ] in dom0, run `securedrop-submission-key export --target usb`, attach a drive labeled "USB DISK" to vault and pick it: the export succeeds and prints "USB drive unmounted"
- [ ] run it again and pick a folder whose path has a non-ASCII character: "Error: selected folder path is not ASCII", and nothing is written

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2. I tested the dom0 RPMs built from main (b7f8edbd553f) and from this branch, and picked each folder in vault's folder dialog. On main, "USB DISK" was refused, `CLÉ` was exported to `/run/media/user/CL` in vault, and a folder name with an escape sequence turned the dom0 terminal red. On this branch, "USB DISK" exports and the other two are refused with an error before anything is written. `USBDISK` still exports and unmounts, `/home/user/Documents` is still refused, and every exported key matched the dom0 public key. The drives were loop images mounted in vault, not USB drives from sys-usb, and I didn't test export to sd-admin. Full logs are on the [proof page](PROOF_URL) and the [live run page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/freedomofpress__securedrop-workstation__2071-revision/README.md).

</details>

<details><summary>Before and after</summary>

main (b7f8edbd553f):
```
dom0$ securedrop-submission-key export --target usb
# /run/media/user/USB DISK
Selected folder is not on a USB drive: '/run/media/user/USB DISK'
Pick another folder? [Y/n] n
Error: export cancelled
# /run/media/user/CLÉ
Public key successfully exported to USB device
04cb2d51eb7eefd4cfea8044ecba84b8545b98ea3b291c9f6ec08fba569961d5  /run/media/user/CL/SecureDrop.asc
# /run/media/user/USBDISK
Public key successfully exported to USB device
Failed to unmount drive
```

This branch:
```
dom0$ securedrop-submission-key export --target usb
# /run/media/user/USB DISK
Public key successfully exported to USB device
USB drive unmounted
04cb2d51eb7eefd4cfea8044ecba84b8545b98ea3b291c9f6ec08fba569961d5  /run/media/user/USB DISK/SecureDrop.asc
# /run/media/user/CLÉ
Error: selected folder path is not ASCII
# /run/media/user/EXTDISK/a<ESC>[1;31mRED
Error: selected folder path has control characters
```

</details>

<details><summary>Unit tests</summary>

```
$ python3 -m pytest -v --tb=short tests/test_submission_key.py
============================== 6 passed in 4.84s ===============================
$ git show b7f8edbd553f:files/securedrop-submission-key.py > files/securedrop-submission-key.py
$ python3 -m pytest -v --tb=short tests/test_submission_key.py
FAILED tests/test_submission_key.py::test_exports_to_usb_path_with_space - se...
FAILED tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[non-ascii]
FAILED tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[control-character]
========================= 3 failed, 3 passed in 3.25s ==========================
```

`make lint` and `make test-local` pass on each of the two commits.

</details>

## Checklist

<!-- If you leave any box below unchecked, please clarify where you may need support.
     If you're unsure, that's fine — a reviewer can help you out. -->

This change accounts for:
- [x] any necessary RPM packaging updates (e.g., added/removed files, see `rpm-build/SPECS/securedrop-workstation-dom0-config.spec`): no files are added or removed
- [ ] any required documentation: deeplow said the documentation will say drive names must be ASCII (CC @nathandyer)

Fixes #2070
