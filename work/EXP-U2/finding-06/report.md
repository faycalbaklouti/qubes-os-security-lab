# EXP-U2-06: Unquoted `$launch_env` Under `shopt -s nullglob` in `udev-block-add-change` Drops Glob-Containing Block Properties and Corrupts Spaces

## Summary

In `/usr/lib/qubes/udev-block-add-change`, `refresh_another()` passes unquoted `$launch_env` to `env -i PATH=$PATH $launch_env $0` while `shopt -s nullglob` is enabled and translates spaces to colons (`tr ' ' ':'`). Any parent disk whose filesystem label (`ID_FS_LABEL`) or GPT partition name (`ID_PART_ENTRY_NAME`) contains glob characters (`*`, `?`, `[...]`, which `blkid_safe_string()` preserves) has those environment variables deleted by `nullglob` in `/`, while space-containing model strings have spaces replaced by `:`.

## Affected Versions

- Shipped Qubes OS 4.3.2 (`perf3bm` dom0 and Linux templates): `qubes-utils-4.3.19-1.fc41.x86_64` (`qubes-linux-utils` `release4.3` `252cbdb`, `main` `3272160`, `udev/udev-block-add-change:3,39-44`).

## Root Cause & Impact

- `blkid_safe_string()` replaces control characters (`< 0x20`) and spaces with `_` (preventing IFS tab/newline injection into `env`), but preserves `*`, `?`, and `[...]`.
- When a partition uevent triggers `refresh_another()` on its parent disk (`udev-block-add-change:61-63`) or a DM device triggers `refresh_another()` on its slaves (`:72-74`), unquoted `$launch_env` undergoes bash globbing in `/` under `shopt -s nullglob`. Words such as `ID_FS_LABEL=BACKUP*[2026]` match no path in `/` and are removed before `env` runs, blanking the parent device's label in QubesDB `/qubes-block-devices/<dev>/desc` and turning spaces in `ID_MODEL` into colons.

## Fix

Read `udevadm info -q property -p "$devpath"` lines into a bash array with `readarray -t launch_env` and invoke `env -i "PATH=$PATH" "${launch_env[@]}" "$0"`.

## Verification (Evidence Tier: Unit/Harness Executing Real `refresh_another()` Under Bash)

- `poc/verify_finding_06.py`: pre-fix `FAILED (failures=1)` (`poc/output-before.txt`) -> post-fix `Ran 1 test in 0.005s - OK` (`poc/output-after.txt`), `bash -n` clean.
