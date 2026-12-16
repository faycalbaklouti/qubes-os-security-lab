# FACTS: freedomofpress/securedrop-workstation#2070 (bug:low)

- Form: the repository's bug template headings exactly: "## Description", "## Steps to Reproduce", "## Expected Behavior", "## Actual Behavior", "## Comments". Leave out the duplicate-search checkbox. One plain <details> fold under Comments.
- What the user sees: exporting the Submission public key to USB refuses a folder on the USB drive when the folder path has a space, as on a drive labelled `USB DISK`: "Selected folder is not on a USB drive: '/run/media/user/USB DISK'". After a successful export it prints "Failed to unmount drive" although the drive was unmounted.
- Who and when: admins running `securedrop-submission-key export --target usb` in dom0 with a drive whose label (so its mount path) contains a space; the unmount message on every successful export.
- Cause: the `/media/` / `/run/media/` prefix check runs on the `shlex.quote()` output, whose leading quote hides the prefix; the success path prints the failure message. Permalink: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/files/securedrop-submission-key.py#L221-L251
- Steps (tested with dom0 packages 1.10.0~rc1 built from b7f8edbd553f):
  1. Attach a drive labelled `USB DISK` to the vault qube and mount it there.
  2. In dom0, run `securedrop-submission-key export --target usb`, press Enter, and pick `/run/media/user/USB DISK` in the folder dialog.
  3. Repeat with a drive labelled `USBDISK`.
- Expected: both exports write `SecureDrop.asc` to the drive and unmount it, with no error message.
- Actual: `USB DISK` is refused ("Selected folder is not on a USB drive: '/run/media/user/USB DISK'", "Pick another folder? [Y/n]"; answering n ends with "Error: export cancelled", exit 1, nothing written). `USBDISK` is exported, then "Failed to unmount drive" is printed, although the drive was unmounted.
- Decisive lines (verbatim; typescripts/main-usb-disk.ts, typescripts/main-usbdisk.ts and live.log of the proof):
  ```
  Selected folder is not on a USB drive: '/run/media/user/USB DISK'
  Pick another folder? [Y/n] n
  Error: export cancelled
  ---
  Public key successfully exported to USB device
  Failed to unmount drive
  You can now remove the USB drive.
  /run/media/user/USBDISK: unmounted after the export
  ```
  The last line is the check run in the vault qube after the export.
- Test limit: the drives were loop devices mounted with udisksctl inside the vault qube, not USB drives passed through from sys-usb.
- Workaround: use a drive label without spaces.
- Proposed fix: our open PR #2071 (legoktm asked for a PR on 11 Dec; it was revised after deeplow's review). Say "proposed". The extra path checks #2071 added after review are not part of this issue; don't mention them.
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2354e66956ce9fe7770f576b1ccb7ade4e7b1967/proofs/freedomofpress__securedrop-workstation__2071-revision/README.md
- Kind bug:low, no security claim.
- Disclosure (last line, exactly): Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
