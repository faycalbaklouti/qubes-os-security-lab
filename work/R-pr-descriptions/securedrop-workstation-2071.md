Fixes #2070

`securedrop-submission-key` refused USB folders whose path contains a space, such as `/media/user/USB DISK`. It checked the `/media/` prefix after `shlex.quote()`, which adds a leading `'` to such paths. The check now runs on the unquoted path; the shell commands still get the quoted one.

Two smaller fixes in the same function:

- The folder path from `qubes.SelectDirectory` is decoded as UTF-8 instead of ASCII. With `ascii` and `errors="ignore"`, non-ASCII characters were dropped, so a label like `CLÉ` became `/media/user/CL` and the copy went to the wrong path.
- A successful unmount printed "Failed to unmount drive". It now prints "USB drive unmounted".

## Test plan

- `ruff check` and `ruff format --check` pass, and CI (lint, local-tests, build-rpm) is green.
- Ran the real `copy_pub_key_to_usb` before and after the change with a stub qube that runs the generated commands in `/bin/sh`. Labels with a space, an apostrophe, shell characters such as `$` and `;` or non-ASCII characters were refused before and export to the right folder after. A path outside `/media` and an existing key without `--overwrite` are still refused.
- Not tested with a real vault qube, folder picker, USB drive or `udisksctl`. No unit test added.

## Checklist

This change accounts for:
- [x] any necessary RPM packaging updates (no files added or removed)
- [x] any required documentation (none needed)

Written with AI assistance.
