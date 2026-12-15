# PR #84 decision: rewrite (shrink)

PR: https://github.com/QubesOS/qubes-desktop-linux-common/pull/84, "appmenus: keep appicons_create() inside the icons
directory [bug:low]". Head `4f6747816a511fc951525b961ac4b08a62550314` (tree `2de174398f53f3b60a646b1b39ea3e81e1c73d37`),
base `main` `992d022cd39bc4523d67d62d52f2f4374b6ff0e1` (still the tip of `main` on 15 Dec). No review or human comment
(only Codecov), so nobody asked for this revision and no reply is owed. Related issue QubesOS/qubes-issues#11324 was
closed by us as not planned (hardening, not a cross-qube attack: only dom0 or a management qube can set `menu-items`).

Decided by: anthropic/claude-opus-5-5 (this lane's model; Fable 5.2 was unavailable at lane start, see NOTES.md).

## What the problem needs

`appicons_create()` turns each `menu-items` entry into a source and a destination icon path as given. An entry with
a `/` (`../../<other qube>/apps.icons/x.desktop`, or an absolute path) makes it write a re-tinted copy of an existing
PNG outside the qube's `apps.icons` directory, for example over another qube's icon. The fix needs one rule: an entry
that is a path is not an icon name.

## Owner

`Appmenus.appicons_create()` is where entries become file paths, so the filter belongs there. The menu side,
`_appmenus_create_onedir()`, never builds a path from an entry: it keeps the available `.desktop` files whose base
name is in the list, so an entry with a `/` never gets a menu entry. Skipping the same entries for icons keeps icons
and menu entries consistent. Alternatives weighed in PLAN.md: building the icon list from the available icons (more
lines, and icons whose source vanished would be deleted, a behaviour change beyond the bug) and `os.path.basename()`
(icons for entries that never get a menu entry).

## Why the current head does not meet the 14 Dec rules

- `x and` also drops empty entries. That is not needed for the bug: an empty entry maps to `.png` inside the icons
  directory and changes nothing outside it (C0.1, C3.3: each hunk needs its reason).
- Three comment lines for a one-line filter (C2.4: say why, briefly).
- Tests: 91 added lines for one changed code line (`test-ratio` 70.0). They add three helpers (a PNG writer, a hashing
  snapshot of whole directory trees, a 20-line qube builder that repeats the `TestVM` block of test_005..test_009 a
  seventh time, `test-copy` warning), three subtests including a `/proc/self/fd` trick, and `test_011`, which passes
  on `main` as well: it only exercises the empty-entry guard (C4.2, C4.3). One test on the class's own `setUp`
  fixtures (`self.appvm`, `self.template`) shows the behaviour: the other qube's icon stays as it was and the valid
  entry still gets its icon.
- The commit carries `Co-authored-by: sisyphus-dev-ai`, which the user dropped on 14 Dec (C5.3). The issue reference
  `Related to ...` becomes the repository's bare form `QubesOS/qubes-issues#11324` (guide, Commits).

## The rewrite

- `expected_icons` skips entries that contain a `/`, with a one-line comment; nothing else in the module changes.
  Count: path-separator check on menu entries: 0 places on base, 1 on head.
- One test, `test_010_appicons_create_skips_paths`, in `TC_00_Appmenus`.
- Same subject; message rewritten from the final diff; one commit.

Behaviour versus the current head: the same for every entry with a `/`. Empty entries behave as on `main` (they never
produced an icon outside the directory, and still don't).

## Not decided here (for the orchestrator)

C0.2 and the user's stop on non-security submissions (14 Dec): this is non-security hardening found by code analysis,
and its issue is closed as not planned, so it would not be opened today. It is already open and unreviewed, and this
lane was asked to bring its code in line; keeping or withdrawing it is the orchestrator's or the user's call.
