Exporting the public key to a USB drive fails when the drive's label has a space, such as "USB DISK". The command says "Selected folder is not on a USB drive" and asks for another folder. The leading quote that `shlex.quote()` adds to paths with spaces broke the prefix check. every successful export printed "Failed to unmount drive" even though the drive was unmounted.

The script now checks for `/media/` or `/run/media/` before quoting the path for shell commands. As deeplow suggested, the script now decodes the path from vault's folder dialog as strict ASCII and rejects control characters. Ignoring decoding errors turned `CLÉ` into `CL`. The export reported success but wrote the key to a folder in vault off the drive. Control characters in a folder name were printed raw into the dom0 terminal. After a successful unmount, the script now prints "USB drive unmounted".

the whole selected folder path must now be printable ASCII.

The tests follow the fix because they fail without it.

## Test plan
<!-- Delete this section if not applicable (e.g., some docs-only changes) -->
- [ ] in dom0, run `securedrop-submission-key export --target usb`, attach a drive labeled "USB DISK" to vault and pick it: the export succeeds and prints "USB drive unmounted"
- [ ] run it again and pick a folder with a non-ASCII path: "Error: selected folder path is not ASCII", and nothing is written

[collapsed: Testing and verification]

[collapsed: Before and after]

[collapsed: Regression: normal use on this branch]

[collapsed: Unit tests]

## Checklist

<!-- If you leave any box below unchecked, please clarify where you may need support.
     If you're unsure, that's fine — a reviewer can help you out. -->

This change accounts for:
- [x] any necessary RPM packaging updates (e.g., added/removed files, see `rpm-build/SPECS/securedrop-workstation-dom0-config.spec`): no files are added or removed
- [ ] any required documentation: document that the whole selected folder path must be printable ASCII

Fixes #2070

Written with AI assistance: AI agents found the bug, wrote the patch around deeplow's suggested checks, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a Fedora 41 container, with nothing checked by hand.
