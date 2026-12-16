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
- 91 test lines for one code line: the tests repeat the qube setup of test_005 to test_009 in a 20-line builder, add a
  PNG writer and a hashing snapshot of directory trees, use a `/proc/self/fd` trick, and the second test (test_011)
  doesn't exercise the path filter (it only reaches the empty-entry guard and passes on `main` too) (C4.3, C3.7).
- Fix and tests are in one commit (C4.7, user 15 Dec). The commit has a `Co-authored-by: sisyphus-dev-ai` trailer,
  dropped by the user on 14 Dec (C5.3).

## The rewrite

1. Commit 1 (fix): `expected_icons` skips entries that contain `/`, with a one-line comment. Nothing else changes.
2. Commit 2 (test): one test in `TC_00_Appmenus` on the class's own `setUp` fixtures (`self.appvm`, `self.template`):
   a `menu-items` list with a valid entry and a `../` entry with another base name pointing at another qube's icon;
   the other icon's bytes stay the same and the qube gets only the valid icon. It fails on `main`, passes with commit
   1, and fails with a `basename()` variant of the filter.

Behaviour against the current head: the same for every entry with `/`; empty entries behave as on `main`.

The tree changes (code and tests), so the end-to-end proof is run again on the final tree (main, revision, main again,
plus normal `menu-items`).

## Why it is kept open

C0.2 and the 14 Dec stop on non-security submissions apply to new items: this is non-security hardening found by code
analysis, and its issue is closed as not planned. The PR is already open, and the orchestrator's brief for this lane
lists it among the PRs to bring to the 15 Dec standard with no pacing (user, 16 Dec: "we want all already submitted
brought to the same standard, no pacing on that"). That is the recorded decision to keep it. No new issue, no review
request.
