Exporting the public key to a USB drive fails when the drive's label has a space, such as "USB DISK". The command says "Selected folder is not on a USB drive" and asks for another folder. The leading quote that `shlex.quote()` adds to paths with spaces broke the prefix check. Every successful export printed "Failed to unmount drive" even though the drive was unmounted.

The script now checks for `/media/` or `/run/media/` before quoting the path for shell commands. As deeplow suggested, the script now decodes the path from vault's folder dialog as strict ASCII and rejects control characters. Ignoring decoding errors turned `CLÉ` into `CL`. The export reported success but wrote the key to a folder in vault off the drive. Control characters in a folder name were printed raw into the dom0 terminal. After a successful unmount, the script now prints "USB drive unmounted".

The whole selected folder path must now be printable ASCII.

## Test plan
<!-- Delete this section if not applicable (e.g., some docs-only changes) -->
- [ ] in dom0, run `securedrop-submission-key export --target usb`, attach a drive labeled "USB DISK" to vault and pick it: the export succeeds and prints "USB drive unmounted"
- [ ] run it again and pick a folder with a non-ASCII path: "Error: selected folder path is not ASCII", and nothing is written

<details><summary><strong>Testing and verification</strong></summary>

I built the dom0 RPMs from main (b7f8edbd553f) and from this branch, installed each on bare-metal Qubes OS 4.3.2 and picked each folder in vault's folder dialog. On main, "USB DISK" was refused, `CLÉ` was exported to `/run/media/user/CL` in vault, and a folder name with an escape sequence turned the dom0 terminal red. On this branch, "USB DISK" exports, the other two stop with an error before anything is written, and `USBDISK` and `/home/user/Documents` behave as on main apart from the unmount message. I used loop images mounted in vault instead of USB drives from sys-usb. I didn't test export to sd-admin. Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/freedomofpress__securedrop-workstation__2071-split/README.md) and the [live run page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/freedomofpress__securedrop-workstation__2071-revision/README.md).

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

<details><summary>Regression: normal use on this branch</summary>

```
dom0$ securedrop-submission-key export --target usb
# /run/media/user/USBDISK
Public key successfully exported to USB device
USB drive unmounted
04cb2d51eb7eefd4cfea8044ecba84b8545b98ea3b291c9f6ec08fba569961d5  /run/media/user/USBDISK/SecureDrop.asc
# /home/user/Documents
Selected folder is not on a USB drive: /home/user/Documents
Pick another folder? [Y/n] n
Error: export cancelled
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

`make lint` and `make test-local` pass on both commits.

</details>

## Checklist

<!-- If you leave any box below unchecked, please clarify where you may need support.
     If you're unsure, that's fine — a reviewer can help you out. -->

This change accounts for:
- [x] any necessary RPM packaging updates (e.g., added/removed files, see `rpm-build/SPECS/securedrop-workstation-dom0-config.spec`): no files are added or removed
- [ ] any required documentation: document that the whole selected folder path must be printable ASCII

Fixes #2070

Written with AI assistance: AI agents found the bug, wrote the patch around deeplow's suggested checks, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a Fedora 41 container, with nothing checked by hand.
