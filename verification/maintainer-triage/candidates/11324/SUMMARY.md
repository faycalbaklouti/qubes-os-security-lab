# qubes-desktop-linux-common: appicons_create() path check (QubesOS/qubes-issues#11324)

Status: v2 is committed in this scratch clone only. Nothing was pushed, no PR was opened, no mail was sent, and live dom0 and
the tracker were not touched. The Gemini hostile review of v1 passed the core `'/' not in x` guard. v2 adds the polish it
asked for. The Fable review has not been done.

## What the evidence shows (unit level, real `Appmenus.appicons_create()`, not a live dom0)
`logs/v2-probe-all.log` lists every `tint(src, dst)` call and every file created or changed outside the qube's own
`apps.icons/`.

Before the fix (same on main 992d022, release4.3 3667bff and PR #81 496945d unless noted):
- `../../<qube>/apps.icons/x.desktop` and absolute paths escape the qube's own folder. On main and release4.3 the source and
  destination are the **same file**, so an existing PNG is re-tinted in place (for example another qube's icon).
- A single `..` (for example `../apps.tempicons/evince.desktop`) uses a **different** source and destination. Here a re-tinted
  copy of the template's `evince.png` is created in the qube's own `apps.tempicons/`. If that folder does not exist,
  `appicons_create()` raises `FileNotFoundError` and stops.
- PR #81 with its dom0 store layout: the source can come from `/var/lib/qubes/...` (the store) while the destination is under
  the user's `qubes-appmenus` folder. So `../../test-tpl/apps.tempicons/evince.desktop` created a re-tinted copy in a different
  place.
- In every case the output is a PIL re-tint of a PNG that already exists in a source folder. No attacker-chosen bytes, no
  border/label spoof, and no impact beyond this was shown. Who can set `menu-items` was not re-checked here.

After the fix, none of these entries produces a tint call or a file change, on any tree or layout. Valid icons are still
created.

## Fix (v2)
In `appicons_create()`: `for x in whitelist if x and '/' not in x`. Entries with a path separator are skipped, as before.
Empty entries from repeated or trailing spaces are now skipped too, instead of looking up `.png`. An empty or all-space
`menu-items` still gives **no** icons; it does not fall back to all template icons (test_011). Names starting with `_` or
containing `..` are still accepted (`logs/historical-regex-vs-receive.log`).

## Tests
- test_010: valid icons `evince`, `_private` and `org..example`, plus one subtest per bad entry:
  - `../../test-other/apps.icons/other.desktop`
  - `../apps.tempicons/evince.desktop` (the qube's own `apps.tempicons/` exists)
  - an absolute path
- test_010 compares sha256 snapshots of every file outside `apps.icons/` before and after.
- test_010's absolute path is `/proc/self/fd/N/...`, so a TMPDIR containing spaces cannot split `menu-items` into misleading
  tokens. The test also asserts that `split(' ')` gives back exactly the intended entries.
- test_011: empty and space-separated `menu-items`. This is a regression test only: it passes before and after the fix.

| Tree | Before fix (tests only) | After fix |
|---|---|---|
| main 992d022 | test_010: 3 subtests FAIL; test_011 PASS | 24 passed (pytest), unittest OK, pylint 10.00 |
| release4.3 3667bff | 3 subtests FAIL; test_011 PASS | 16 passed, unittest OK, pylint 10.00 |
| PR #81 496945d | 3 subtests FAIL; test_011 PASS (PR #81 doesn't fix this) | 42 passed (+19 subtests), unittest OK, pylint 10.00 |
| PR #81 + committed main fix | cherry-pick and merge-tree clean | 42 passed, pylint 10.00 |

`hashlib` is imported inside the test helper. A top-level import conflicted with PR #81's `import asyncio` (`logs/v2-attempt1/`).

## Commits (scratch clone `repo/`)
| Branch | Base | Commit | Patch |
|---|---|---|---|
| fix/security-hardening | origin/main 992d022 | 242f047 | main-fix-security-hardening.patch |
| fix/security-hardening-release4.3 | origin/release4.3 3667bff | 3daf311 | release4.3-fix-security-hardening.patch |

The release4.3 commit is the same change applied directly; its +/- lines are identical to main's. It has no
"cherry picked from" line, because the main SHA is not final until upstream merges it. Superseded v1 commits are kept as
`backup/v1-*` branches and in `superseded-v1/`.

Historical patch 08: `git apply --check` succeeds on main but fails on release4.3 and on PR #81.
