## Description

`securedrop-submission-key export --target usb` rejects USB folders with spaces in the mount path.  After a successful export it falsely reports that the drive failed to unmount.

I think `copy_pub_key_to_usb` checks the path after `shlex.quote()` runs. When the path needs quoting, the leading quote hides the `/media/` or `/run/media/` prefix. The unmount block reports failure on success instead of in the `except`.

https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/files/securedrop-submission-key.py#L221-L251

## Steps to Reproduce

dom0 packages: 1.10.0~rc1 (built from b7f8edbd553f).

1. Attach a drive labelled `USB DISK` to the vault qube and mount it there.
2. In dom0, run `securedrop-submission-key export --target usb`, press Enter, and pick `/run/media/user/USB DISK` in the folder dialog.
3. Repeat with a drive labelled `USBDISK`.

## Expected Behavior

Both exports write `SecureDrop.asc` to the drive and unmount it, with no error message.

## Actual Behavior

`USB DISK` is refused with "Selected folder is not on a USB drive: '/run/media/user/USB DISK'" and "Pick another folder? [Y/n]"; answering n ends with "Error: export cancelled", exit 1, and nothing is written. The export to `USBDISK` succeeds, but the command reports "Failed to unmount drive" despite unmounting it.

## Comments

Workaround: use a drive label without spaces.

Proposed fix in #2071: check the raw path prefix, quote the path only for shell commands and report unmount failure only in the `except`.

<details><summary><strong>Testing and verification</strong></summary>

I tested in dom0 on Qubes OS 4.3.2 with the 1.10.0~rc1 packages.  The drives were loop devices mounted with `udisksctl` inside the vault qube, not USB drives passed through from sys-usb. Full transcripts and the vault qube check: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2354e66956ce9fe7770f576b1ccb7ade4e7b1967/proofs/freedomofpress__securedrop-workstation__2071-revision/README.md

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

The last line is from the vault qube check.

</details>

Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
