# SecureDrop export: a drive label with " at " sends the export to the wrong place

When the label of an encrypted export drive contains " at ", the export tool of SecureDrop Workstation takes the text after the last " at " as the place where the drive is mounted. With `USB at .`, the export went into the home folder of `sd-devices`. The drive stayed empty, and the tool reported success. With the label `Work at Home`, the export failed with an error. Changing the parsing pattern sent the export to the drive. Reverting the change brought the bug back.

This is a reliability bug without a security impact, as the [audit notes][notes] explain. It affects journalists whose drive labels end with " at " and the name of a folder that exists in `sd-devices`, such as "." or "Documents". The copy in `sd-devices` disappears when the disposable shuts down.

## Cause

The export tool reads the mount point from the output of `udisksctl mount`, with the pattern `"Mounted .* at (.*)"` ([cli.py line 336][l336]). The first `.*` is greedy, so the match runs to the last " at " on the line. The text after it becomes the mount point ([line 369][l369]). The tool then copies the files into a new folder there ([line 413][l413]).

udisks mounts the drive at `/media/user/<label>`. So the label `USB at .` gives the relative mount point `.`. The tool runs in `/home/user`.

## Results

All four runs used an encrypted LUKS2 drive with ext4.

| Run | Drive label | Mount point the tool used | Reported | Where the export was found | Log lines |
|---|---|---|---|---|---|
| As installed | `USB at .` | `.` | `SUCCESS_EXPORT` | `/home/user/sd-export-20261215-060831` in `sd-devices`, not on the drive | [export log][log] 249 to 283, [disk check][disk] 25 to 32 |
| Test change | `USB at .` | `/media/user/USB at .` | `SUCCESS_EXPORT` | on the drive, with the expected SHA-256, and nothing in `sd-devices` | export log 289 to 318, disk check 28 to 32 |
| Change undone | `USB at .` | `.` | `SUCCESS_EXPORT` | `/home/user/sd-export-20261215-061005` in `sd-devices`, not on the drive | export log 322 to 356, disk check 25 to 32 |
| As installed | `Work at Home` | `Home` | `ERROR_EXPORT` | nowhere: `mkdir` failed for `Home/sd-export-20261215-061050` | export log 360 to 395 |

After the three `USB at .` runs, only the test change had left an export folder on the drive image: `sd-export-20261215-060920` (export log, line 310).

The test change replaced the pattern with `"Mounted /dev/\S+ at (/[^\r\n]+)[\r\n]"`. Python warned about it with `SyntaxWarning: invalid escape sequence '\S'` (export log, line 295), so a real fix needs a raw string.

A second review tested the same `udisksctl` output with pexpect and the patterns from `main`. It got the full path for the label `SDEXPORT`, and only the text after " at " for three labels that contain it ([parse check][parse], lines 2 to 5).

## What a fix has to do

Take the mount point from the end of a line that starts with `Mounted /dev/<device> at /`, require an absolute path, and write the pattern as a raw string.

## How to check it

Without a SecureDrop Workstation, run the parse check on a checkout of `securedrop-client`, with pexpect installed:

```console
$ python3 scripts/check_f01_mount_parse.py securedrop-client/export/securedrop_export/disk/cli.py
[...]
label='USB at .'             index=0 parsed_mountpoint='.' absolute=False
label='Work at Home'         index=0 parsed_mountpoint='Home' absolute=False
```

On a SecureDrop Workstation, give an encrypted export drive the file system label `USB at .` and export a file to it. Then, before `sd-devices` shuts down, list the export folders in its home folder from dom0:

```console
$ qvm-run -p sd-devices 'ls -d /home/user/sd-export-*'
```

An affected version lists the export folder there, and the drive has none.

## Normal exports in the same run

Export log line 15 gives the expected SHA-256.

| Drive | Result | Log lines |
|---|---|---|
| Unencrypted ext4 | refused with `INVALID_DEVICE_DETECTED` | export log 17 to 45 |
| LUKS2 with ext4, label `SDEXPORT` | `DEVICE_LOCKED`, then `ERROR_UNLOCK_LUKS` with a wrong passphrase, then `SUCCESS_EXPORT`, and the file on the drive has the expected SHA-256 | export log 48 to 115, disk check 2 to 9 |
| LUKS2 with FAT32, label `SDVFAT` | `SUCCESS_EXPORT` to `/media/user/SDVFAT`, the drive unmounted and closed afterwards, and the expected SHA-256 on the drive | export log 119 to 159, disk check 10 to 16 |
| VeraCrypt, locked | refused with `INVALID_DEVICE_DETECTED` | export log 169 to 172 |
| VeraCrypt, unlocked in `sd-devices` | `DEVICE_WRITABLE`, then `SUCCESS_EXPORT`, and the expected SHA-256 on the drive | export log 174 to 241, disk check 17 to 24 |

## Setup

| | |
|---|---|
| System | SecureDrop Workstation on Qubes OS 4.3 in a KVM virtual machine, with the versions in the [live checks][setup] |
| `sd-devices` | template `sd-viewer-debian-13` with `securedrop-export` 1.9.0~alpha.dev20261214061615, `udisks2` 2.10.1-12.1+deb13u2 and kernel 6.18.59-1-grsec-workstation |
| Code | `securedrop-client` `main` at [`72630be6`][sc] |
| Drives | disk images in `sys-usb`, offered as a USB storage device by the Linux USB gadget driver |
| Exports | archives sent from `sd-app` to `sd-devices` with `qubes.OpenInVM` by the script |

KSM was on at the KVM host and off in dom0. No result here depends on timing or memory.

## Not covered

- A real USB drive, and Qubes OS on real hardware.
- An export started from the window of the SecureDrop Inbox.
- A container check of the first run, whose output wasn't saved.

## Files

| File | What it holds |
|---|---|
| [logs/02-usb-export.log][log] | every export of the run, with the export tool's log for each |
| [logs/02b-usb-disk-hashes.log][disk] | the drive images read in dom0 after the run: their files and SHA-256 |
| [logs/check-f01-mount-parse.log][parse] | the parse check of the second review |
| [scripts/u58_usb_and_f04.py][script] | the script of the run. It also ran the USB check of the [live checks][usb]. |
| [scripts/check_f01_mount_parse.py][check] | the parse check |

The scripts are kept as they ran on a throwaway test system. Don't run them on a system you use: they create disk images, attach devices, and change and restore files in dom0 and `sd-devices`.

## How the logs were prepared

The logs are as the scripts printed them, with these replacements:

| In the run | Here |
|---|---|
| the work folder in dom0, in the script | `/root/test/` |
| the path of the second review's checkout, in the parse check log | `securedrop-client/` |

Names with `u58` or `U58`, such as the disk images, the mount folder in dom0, the test passphrases and the device serial, come from the internal name of the audit and stay as they were.

[notes]: ../../docs/audits/exp-u58-2026-12-15.md#why-none-of-the-findings-is-a-security-issue
[setup]: ../freedomofpress__securedrop-workstation__live-checks-2026-12-15/README.md#setup
[usb]: ../freedomofpress__securedrop-workstation__live-checks-2026-12-15/README.md#repeat-a-usb-device-with-storage-and-keyboard-functions
[log]: logs/02-usb-export.log
[disk]: logs/02b-usb-disk-hashes.log
[parse]: logs/check-f01-mount-parse.log
[script]: scripts/u58_usb_and_f04.py
[check]: scripts/check_f01_mount_parse.py
[sc]: https://github.com/freedomofpress/securedrop-client/tree/72630be6f5c6b82df7a14c21273e08b33e7db009
[l336]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/export/securedrop_export/disk/cli.py#L336
[l369]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/export/securedrop_export/disk/cli.py#L369
[l413]: https://github.com/freedomofpress/securedrop-client/blob/72630be6f5c6b82df7a14c21273e08b33e7db009/export/securedrop_export/disk/cli.py#L413

Models used: finding and live run by Gemini 4 Neon, second review by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
