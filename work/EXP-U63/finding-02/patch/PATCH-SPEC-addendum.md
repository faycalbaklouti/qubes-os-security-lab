# Finding 02: PATCH-SPEC addendum from the EXP-U63 re-run (for the patch writer)

This adds to EXP-U36's `finding-02/patch/PATCH-SPEC.md`. Nothing here is a submitted patch; the test-only change (`clone=False` on both `active_template` definitions, diff in log `32`) was written by Claude Opus 5.5 to verify the finding.

1. Three arms on path 1 (logs `30`, `33`, `35`): the change stops the invalid `active_template` copy, the disposable starts, and qubesd restarts cleanly. Reverting brings the failure back.
2. Correction to the PATCH-SPEC's expectation: with `clone=False`, a disposable created while its disposable template runs with a pending change boots the **deferred** template's root. In log `36`, `disp6259` has root `vm-debian-13-xfce-root` with `vm-dvm-a-private`, while `dvm-a` itself still runs on `vm-fedora-44-xfce-root`. The PATCH-SPEC expected the currently active root. Which one is intended is a design question for the maintainer, because the disposable's private volume comes from the disposable template as it was set up on the old template.
3. Path 2 (preload refill, log `31`) fails earlier, in `mark_preload()` (`dispvm.py:1053`), so the same `clone=False` covers it. It was not re-run with the fix.
4. Critics also suggested cleaning up the in-memory disposable in `gen_disposable()` when `mark_preload()` or `create_on_disk()` fails, and testing `qvm-clone` of a running qube with a pending change. Both are untested here.
