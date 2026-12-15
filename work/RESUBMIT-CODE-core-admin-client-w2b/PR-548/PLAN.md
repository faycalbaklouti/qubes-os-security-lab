# PR 548 (QubesOS/qubes-core-admin-client): plan for the revision

Plan by Claude Opus 5.5 (lane RESUBMIT-CODE-core-admin-client-w2b), 15 Dec 2026. The code part was first written by the first IF1 run (an OpenCode child whose model IF1's SUMMARY.md doesn't record) and committed in IF1's second session on Claude Opus 5.5; this lane types it again on current main as its code author.

## Problem

#548 "qvm-device: list only the selected qubes' assignments [bug:low]" fixes qubes-issues#9890 (filed by marmarek; marmarek: "They are all the same: qvm-device."): `qvm-pci ls -s QUBE` (and `qvm-block`, `qvm-usb`) lists the assignments of every qube. `list_devices()` loads all qubes' assignments on purpose, because the selected qube can be the backend of a device assigned elsewhere, and never filters them. Head 55c1375 on main 9bd168a0, +10 lines in `qubesadmin/tools/qvm_device.py` and a 28-line test, no review or comment yet.

As for #547, the branch is what breaks the 14 Dec rules: the `Co-authored-by: sisyphus-dev-ai` trailer (C5.3), and a base whose pylint W1508 messages main fixed in 38dc70d.

## Options

A. Keep the change: when qubes are selected, keep the assignment lines whose device is assigned to a selected qube (the existing helper `_load_devices(..., domains, actual_devices=False)`) or whose backend is a selected qube. Re-commit on current main e0746d6 without the trailer.
B. Filter on the frontends `_load_lines()` already found, without the extra `...Assigned` call per selected qube. `Line.frontends` holds display strings, not qubes, so this needs `Line` to keep the qube objects: more code for a cost that is small next to what the listing already does (one `Assigned` call per qube, then one per device and qube, the cache being off in qvm-device).
C. Load only the selected qubes' assignments plus a backend scan, restructuring `_load_lines()`. Bigger and touches the plain `ls` path too.

## Preference: A

- Reuses the module's own helper (guide: reuse the helpers in `qubesadmin/tools`), changes only the `-s QUBE` path; `ls`, `ls QUBE` and `ls -s` without a qube are unchanged.
- marmarek's concern about extra calls on the common path (#499) doesn't apply: plain `ls` makes no new call, and `-s QUBE` adds one call per selected qube to O(devices x qubes) existing ones.
- Test in the existing `TC_00_qvm_device` with `expected_calls`.
- No maintainer comment on the PR, so no reply is owed.

## Checks

The re-typed change compared byte for byte with the PR's diff; unit tests in three arms; CI's pylint on the new tree. The end-to-end proof (13 listing commands, stock against the fix, on Qubes OS 4.3.2 with 4.3.36 RPMs) covers this code change: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1082bd82618f0fade3f444e80e7a03398aa070b6/proofs/QubesOS__qubes-core-admin-client__qvm-device-ls-s-filter/README.md
