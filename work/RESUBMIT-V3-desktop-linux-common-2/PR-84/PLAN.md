# Plan: revision of QubesOS/qubes-desktop-linux-common#84 (code and text)

Problem: `appicons_create()` builds the source and destination icon paths from `menu-items` entries as given, so an
entry like `../../<other qube>/apps.icons/firefox.desktop` makes `qvm-appmenus --update` write a re-tinted copy of an
existing PNG outside the qube's `apps.icons` directory, for example over another qube's icon. Only dom0 or a management
qube can set `menu-items`, so this is `bug:low` hardening, not a cross-qube attack.

The open PR (head 4f674781, one commit) skips entries that are empty or contain `/` (1 code line, 3 comment lines) and
adds 91 test lines: helpers, a hashing snapshot of directory trees, three subtests and a second test that also passes
on `main`.

## Code options

A. Keep the code, only split the commit. The empty-entry guard isn't needed for the bug, the tests repeat the qube
   setup, and the second test doesn't exercise the path filter.
B. Same filter without the empty-entry guard, one comment line:
       # entries are file names; one with "/" could point outside dstdir
       expected_icons = [os.path.splitext(x)[0] + '.png'
                         for x in whitelist if '/' not in x]
   One test on the `setUp` fixtures: a 1x1 PNG in the template's icon dir and in another qube's `apps.icons`;
   `menu-items` = `evince.desktop ../../test-other/apps.icons/xterm.desktop` (distinct base names, `xterm.png` also in
   the template dir, so a `basename()` variant fails too); after `appicons_create(force=True)` the
   other icon's bytes are unchanged and the qube has only `evince.png`. About 20 test lines.
C. Build `expected_icons` from the icons present in the template dirs, filtered by `menu-items` (the way
   `_appmenus_create_onedir()` filters `.desktop` files). C avoids building paths from entries, but changes icon
   ordering and duplicate handling, in 4-5 lines.
D. `os.path.basename()` on each entry: makes icons for entries that never get a menu entry.

## Commit layout (user, 15 Dec)

1. Fix commit (`qubesappmenus/__init__.py` only), message from the final diff, last line `QubesOS/qubes-issues#11324`
   (the guide's bare form; the issue is closed as not planned, so no `Fixes`).
2. Test commit (`qubesappmenus/tests.py`), `tests:` prefix as in the repository's log; it fails on `main`, so it comes
   after the fix. CI's job (pylint + unittest in the qubesos-ci Fedora image) runs on main, commit 1 and commit 2,
   plus commit 2 with the fix reverted.

## Must keep working

Valid names still get icons, including `_private.desktop` and names containing `..` without `/`; an empty `menu-items`
still gives no icons; without `menu-items` or a whitelist file every template icon is still copied; stale icons are
still removed.

## Text

Body by prose_writer.py from FACTS.md: two or three short visible sentences (the symptom first: updating a qube's menu
can re-tint another qube's icon; who can set `menu-items`; what the change does), the bold Testing and verification
fold (3-5 plain sentences and the proof link, plus the full-screen before/after pair with one line each), then plain
folds for the before run, the after run and CI with only the decisive lines, then
`Related to QubesOS/qubes-issues#11324` and the disclosure sentence. Title unchanged.

## Maintainers' preference, with evidence

B. The guide's Avoid list and C3.1 favour the smallest change ("this literally has a one-line fix", marmarta on
desktop-linux-manager#362); the guide's test rule is "A test must call the new code" (#49), which one focused test
does; #64 and #70 state the effect and the reason directly, which the body copies. C changes behaviour nobody asked
about (C3.3).

Chosen: B with distinct base names in the test (council round 1, GPT 6.3 Astra agreed; answers in
council/RESUBMIT-V3-desktop-linux-common-2-PR-84/round-1/RESPONSES.md).
