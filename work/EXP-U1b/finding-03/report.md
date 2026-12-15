# EXP-U1b-03: `qvm-template` streams unbounded `qubes.TemplateDownload` payload bytes to `dom0` disk via `rpmcanon` before checking `dlsize` or free disk space at EOF

During `qvm-template download`, `install`, or `upgrade`, `dom0` pipes `qubes.TemplateDownload` directly into `rpmcanon` without enforcing `dlsize` or available disk space while streaming. Once a compromised UpdateVM sends the ~50 KiB signed header of any valid template RPM, it can stream arbitrary payload bytes until `dom0`'s filesystem fills to 100% (`ENOSPC`) or hold the connection open just below `ENOSPC`.

## Threat Model & Scope

- Component: `qubes-core-admin-client` `4.3.36-1.fc41` (`qubesadmin/tools/qvm_template.py`)
- Boundary: Compromised UpdateVM -> `dom0` filesystem (`~/.cache/qvm-template` or `--downloaddir`)
- Configuration: Default whenever `qvm-template` downloads a template from the UpdateVM.
- Severity: Low (denial of service — `dom0` disk exhaustion while a template download runs; unverified payload bytes remain inside an unlinked `O_TMPFILE` and are never linked or extracted if the payload digest fails).

## Root Cause

1. `qrexec_repoquery()` (`qvm_template.py:661`) parses `dlsize = int(dlsize)` from the UpdateVM with no check for `dlsize <= 0` or available `dom0` disk space.
2. In `rpmcanon`, `verify_package()` (`rpm-parser/src/verify/mod.rs:113, 179`) verifies the main-header signature first and then streams the untrusted payload to its destination `O_TMPFILE` via `std::io::copy()` before verifying the payload digest at EOF.
3. `qrexec_download()` (`qvm_template.py:734-745`) reads progress lines (`"{n} bytes so far\n"` every 1 MiB) from `rpmcanon --report-progress`, but only updates `tqdm` on `" bytes so far\n"` and waits until `" bytes total\n"` (EOF) to compare `actual_size` against `dlsize`. Line 743 also swaps the two numbers in its error message (`f"Downloaded file is {dlsize} bytes, expected {actual_size}"`).

## Verification (Before vs After)

Tested in a Fedora 41 container against shipped `qubes-core-admin-client` `4.3.36` (`finding-03/poc/verify_finding_03.py`).

Before patch (`finding-03/poc/before.log`):
```text
=== EXP-U1b-03 defensive regression check (PRE-FIX) ===
[check 1] qrexec_repoquery(dlsize=-500): ALLOWED (-500)
[check 2] streaming overshoot: lines_consumed=6 (expected 2 of 6), terminated_early=False, err='Downloaded file is 1500000 bytes, expected 5242880'
[check 3] 100 TiB dlsize upfront check: ALLOWED, popen_called=True
DEFENSIVE_INVARIANT_HELD=False
```

After patch (`finding-03/poc/after.log`):
```text
=== EXP-U1b-03 defensive regression check (POST-FIX) ===
[check 1] qrexec_repoquery(dlsize=-500): REJECTED (qrexec call 'qubes.TemplateSearch' failed: unexpected data format.)
[check 2] streaming overshoot: lines_consumed=2 (expected 2 of 6), terminated_early=True, err='Downloaded stream (2097152 bytes) exceeds limit (1500000 bytes)'
[check 3] 100 TiB dlsize upfront check: REJECTED (Template size (109951162777600 bytes) exceeds available disk space (14784067584 bytes)), popen_called=False
DEFENSIVE_INVARIANT_HELD=True
```

Upstream regression suite (`work/pytest-admin-client-post.log`): `134 passed` across `qubesadmin/tests/tools/qvm_template.py` and `qubesadmin/tests/tools/qvm_template_postprocess.py`. Not tested end-to-end on a live Qubes host.

## Patch

`finding-03/patch/0001-qvm-template-enforce-dlsize-and-free-space-limits-du.patch` rejects `dlsize <= 0` in `qrexec_repoquery()`, checks `dlsize` against 90% of `os.statvfs` available space (matching `qfile-dom0-unpacker`'s margin) before launching `rpmcanon`, terminates `qubes.TemplateDownload` and `rpmcanon` immediately on `" bytes so far\n"` if streamed bytes exceed `min(dlsize, 90% free space)`, and fixes the swapped actual/expected byte counts in the error message.
