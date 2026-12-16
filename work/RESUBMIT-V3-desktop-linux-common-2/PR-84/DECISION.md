# PR #84 decision: rewrite (shrink), two commits

PR: https://github.com/QubesOS/qubes-desktop-linux-common/pull/84, "appmenus: keep appicons_create() inside the icons
directory [bug:low]", head `4f6747816a51` (one commit), base `main` `992d022cd39b` (still the tip of `main` on 16 Dec).
No review or human comment, so nobody asked for this revision and no reply is owed. The related issue
QubesOS/qubes-issues#11324 was closed by us as not planned: only dom0 or a management qube can set `menu-items`, so
this is hardening, not a cross-qube attack. Kind `bug:low` stays.

Decided and written by: Claude Opus 5.5 (anthropic/claude-opus-5-5, this lane). The earlier rework lane
RESUBMIT-CODE-desktop-linux-common-w2 came to the same design, but its transcript is missing, so none of its lines are
reused: the code and test below are written in this session.

## Owner

`Appmenus.appicons_create()` in `qubesappmenus/__init__.py` is where `menu-items` entries become source and
destination file paths (`template_for_file(srcdirs, icon)` and `os.path.join(dstdir, icon)`). The menu side,
`_appmenus_create_onedir()`, never builds a path from an entry: it keeps the `.desktop` files whose base name is in the
list, so an entry containing `/` never gets a menu entry. Skipping the same entries for icons keeps icons and menu
entries consistent. Path-separator check on menu entries: 0 places on base, 1 on head.

## Why the current head does not meet the rules

- `x and` also drops empty entries. The bug doesn't need it: an empty entry maps to `.png` inside the qube's own
  directories and touches nothing outside them (C0.1, C3.3).
- Three comment lines for a one-line filter (C2.4).
- 91 test lines for one code line (style-check `test-ratio`): a PNG writer, a hashing snapshot of directory trees, a
  20-line qube builder that copies the `TestVM` block of test_005 to test_009 again, three subtests including a
  `/proc/self/fd` trick, and test_011, which passes on `main` too (it only reaches the empty-entry guard) (C4.2, C4.3, C3.7).
- Fix and tests are in one commit (C4.7, user 15 Dec). The commit has a `Co-authored-by: sisyphus-dev-ai` trailer,
  dropped by the user on 14 Dec (C5.3).

## The rewrite

1. Commit 1 (fix): `expected_icons` skips entries that contain `/`, with a one-line comment. Nothing else changes.
2. Commit 2 (test): one test in `TC_00_Appmenus` on the class's own `setUp` fixtures (`self.appvm`, `self.template`):
   a `menu-items` list with a valid entry and a `../` entry pointing at another qube's icon; the other icon's bytes
   stay the same and the qube gets only the valid icon. It fails on `main` and passes with commit 1.

Behaviour against the current head: the same for every entry with `/`; empty entries behave as on `main`.

The tree changes (code and tests), so the end-to-end proof is run again on the final tree (main, revision, main again,
plus normal `menu-items`).

## For the orchestrator

C0.2 and the 14 Dec stop on non-security submissions: this is non-security hardening found by code analysis, and its
issue is closed as not planned. The PR is already open and unreviewed and this lane was asked to bring it to the
current standard; keeping or withdrawing it is the orchestrator's or the user's call.
