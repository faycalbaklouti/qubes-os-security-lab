# EXP-U58-01: securedrop-export parses USB mountpoints with a greedy regex, misdirecting exports on labels containing " at "

When an encrypted USB drive has a filesystem label containing ` at `, `securedrop-export` parses the wrong mountpoint from `udisksctl mount`. On labels ending in an existing directory name under the working directory of `sd-devices` (such as `USB at .` or `Backup at Desktop`), export copies plaintext submissions onto the local disk of `sd-devices`, leaves the USB drive empty, unmounts and locks the USB drive, and returns `SUCCESS_EXPORT`. On other labels containing ` at ` (such as `Work at Home`), export fails with `ERROR_EXPORT`.

## Root cause

In `freedomofpress/securedrop-client` (`72630be6f5`), `export/securedrop_export/disk/cli.py:278` (`CLI._mount_volume`) matches `udisksctl mount` output with the greedy pattern `"Mounted .* at (.*)"`. On Debian 13 (`udisks2 2.10.1-12.1+deb13u2`), `udisksctl mount` prints `Mounted /dev/dm-0 at /media/user/<label>` with no trailing period. Because `.*` is greedy, the pattern consumes everything up to the last ` at ` on the line, so `group(1)` captures only the text after that substring as a relative path.

`CLI.write_data_to_device` then runs `mkdir`, `cp -r`, and `chmod -R ugo+r` against `os.path.join(device.mountpoint, archive_target_dirname)` without checking that `device.mountpoint` is an absolute path or an actual mountpoint.

## Threat model and priority

Proposed tag: `[bug:mid]`.

This is a reliability, silent data-loss, and plaintext-retention bug rather than a demonstrated cross-boundary security break. Even if an attacker prepares an encrypted USB drive with the label `USB at .`, the misdirected plaintext stays inside `sd-devices` (a named disposable that remains running across operations until shut down) and is not directly exfiltrated out of `sd-devices`. Because `sd-devices` is already trusted to handle exported plaintext, no Qubes trust boundary is crossed on its own.

## Live three-arm verification

Tested in a private nested Qubes OS 4.3.2 lab (`dom0` `boot_id` `0d7a7263-cea7-42e8-817b-716e9a0669dd`, KSM on at L0, KSM off in dom0, `securedrop-export=1.9.0~alpha.dev20261214061615+trixie`, `udisks2=2.10.1-12.1+deb13u2`, kernel `6.18.59-1-grsec-workstation`) over real `sd-app -> qubes.OpenInVM -> sd-devices -> securedrop-export -> udisksctl -> sys-usb` with a LUKS2 ext4 USB drive labeled `USB at .` (`poc/02-usb-export.log`, `poc/02b-usb-disk-hashes.log`):

| Arm | Parsed mountpoint | Export status | Local `/home/user/sd-export-*` in `sd-devices` | File on encrypted USB drive |
|---|---|---|---|---|
| Stock before | `.` | `SUCCESS_EXPORT` | Created `sd-export-20261215-060831` with plaintext submission (`drwxr--r--`) | Absent |
| Patched (`Mounted /dev/\S+ at (/[^\r\n]+)[\r\n]`) | `/media/user/USB at .` | `SUCCESS_EXPORT` | None | Present (`sd-export-20261215-060920`, SHA-256 `dee365da...c09bb9c`) |
| Reverted | `.` | `SUCCESS_EXPORT` | Created `sd-export-20261215-061005` with plaintext submission (`drwxr--r--`) | Absent |

A separate live run with a LUKS2 ext4 drive labeled `Work at Home` parsed `mountpoint='Home'`, failed `mkdir Home/sd-export-20261215-061050`, and returned `ERROR_EXPORT`. A Debian 13 container harness (`scripts/harness_export_mount.py`) against fresh `main` (`72630be6f5`) reproduced the same `PARSED_MOUNTPOINT='.'` misdirection.

## Duplicates and routing

Anonymous GitHub search on `freedomofpress/securedrop-client` and a check of our submissions list found no existing issue or PR covering this bug. Non-security submissions are currently stopped, so this stays as a tracker note and a `PATCH-SPEC.md` for a Claude Fable 5.2 writer if non-security submissions reopen.
