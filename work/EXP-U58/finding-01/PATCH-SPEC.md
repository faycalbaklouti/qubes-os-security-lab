# PATCH-SPEC for EXP-U58-01 (for Claude Fable 5.2 writer)

Target repository: `freedomofpress/securedrop-client` (`main` head checked: `72630be6f5c6b82df7a14c21273e08b33e7db009`).
Target file: `export/securedrop_export/disk/cli.py` (`CLI._mount_volume`, lines 277-305).
Test file: `export/tests/disk/test_cli.py`.

## Problem

`expected_mount[0]` uses `"Mounted .* at (.*)"`. The greedy `.*` skips to the last `" at "` in `udisksctl mount`'s output line, misparsing any mountpoint whose volume label contains `" at "`.

## Required fix

1. Anchor the device token and line terminator in `expected_mount[0]` so `group(1)` remains the full mountpoint path (preserving compatibility with existing mocked unit tests in `test_cli.py`):
   Replace `"Mounted .* at (.*)"` with `"Mounted /dev/\\S+ at (/[^\\r\\n]+)[\\r\\n]"`.
2. In `expected_mount[1]` (`AlreadyMounted`), similarly anchor the device token:
   `"Error mounting .*: GDBus.Error:org.freedesktop.UDisks2.Error.AlreadyMounted: Device (/dev/\\S+) is already mounted at `(/[^\\r\\n]+)'\\."`.
3. Validate `os.path.isabs(mountpoint)` before returning `MountedVolume` in `_mount_volume` (raising `ExportException(sdstatus=Status.ERROR_MOUNT)` if false), and in `write_data_to_device` verify `os.path.isabs(device.mountpoint)` before `mkdir`/`cp`.
4. Add unit tests in `export/tests/disk/test_cli.py` exercising real `re`/pexpect matching (not only mocked `child.match.group`) against `Mounted /dev/dm-0 at /media/user/USB at .\r\n` and `Mounted /dev/dm-0 at /media/user/Work at Home\r\n`.

## Verification requirement

Run the `export/` pytest suite plus a live three-arm check in Qubes OS (`sd-app -> sd-devices -> LUKS2 USB labeled "USB at ."`).
