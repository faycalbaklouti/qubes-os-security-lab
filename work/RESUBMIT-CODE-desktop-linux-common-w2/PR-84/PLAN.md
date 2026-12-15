# Plan: revision of QubesOS/qubes-desktop-linux-common#84

Problem: `appicons_create()` builds the source and destination icon paths from `menu-items` entries as given, so an
entry such as `../../<other qube>/apps.icons/firefox.desktop` makes `qvm-appmenus --update` write a re-tinted copy of
an existing PNG outside the qube's `apps.icons` directory, for example over another qube's icon. Only dom0 or a
management qube can set `menu-items`, so this is a `bug:low` hardening fix, not a cross-qube attack.

The open PR (head 4f674781) skips entries that are empty or contain `/` (1 code line, 3 comment lines) and adds 91
test lines: three helpers, a hashing snapshot of directory trees, three subtests, and a second test that also passes
on `main`.

## Options

A. Keep the PR's code as it is.
   - The empty-entry guard is not needed for the bug (an empty entry maps to `.png` inside the directory); the test
     code is 70 lines for one code line, repeats the `TestVM` boilerplate a seventh time, and test_011 cannot fail on
     `main`.

B. Same filter without the empty-entry guard, one comment line:
       # entries are file names; anything with a "/" would leave the icons directory
       expected_icons = [os.path.splitext(x)[0] + '.png'
                         for x in whitelist if '/' not in x]
   and one test on the class's `setUp` fixtures (`self.appvm`, `self.template`): a 1x1 PNG in the template's icon
   directory and in another qube's `apps.icons`; `menu-items` = `evince.desktop ../../test-other/apps.icons/evince.desktop`;
   after `appicons_create(force=True)` the other icon's bytes are unchanged and the qube has exactly `evince.png`.
   + 1 changed code line; matches the menu side, which compares base names and never creates a menu entry for such
     an entry; no new helper or fixture.

C. Build `expected_icons` from the icons that exist in the template directories, filtered by `menu-items`
   (the way `_appmenus_create_onedir()` filters `.desktop` files): no path is ever built from an entry.
   - 4-5 changed lines and behaviour changes beyond the bug: an icon whose source disappeared would now be deleted,
     and a name present in two template directories would be processed twice.

D. `os.path.basename()` on each entry: creates icons for entries that never get a menu entry.

## Must keep working

Valid names still get icons, including `_private.desktop` and names containing `..` (no `/`); an empty
`menu-items` still means no icons; without `menu-items` or a whitelist file every template icon is still copied;
stale icons are still removed.

## Tests and proof

CI exactly (pylint `qubesappmenus`, `coverage run -m unittest -v qubesappmenus.tests`, Fedora container); three arms
of the new test. End to end on a bare-metal Qubes OS 4.3.2 dom0 (KSM off): RPMs of main and of the new head; a red
qube whose `menu-items` holds `../../<blue qube>/apps.icons/<icon>.desktop`; `qvm-appmenus --update`; hash of the
blue qube's icon before and after; a full-screen capture of the folder; regression with normal `menu-items`; main
again; signed packages restored, `rpm -V` clean.

## Maintainers' preference, with evidence

B. marmarta on desktop-linux-manager#362: "this literally has a one-line fix"; the guide's Avoid list and C3.1 favour
the smallest change; the guide's tests rule is "A test must call the new code" (#49), which one focused test does.
C would be the more general shape, but it changes behaviour the issue never asked about (C3.3), and its only gain
over B is for entries that dom0 itself wrote.

Chosen: B (recorded after the council round).
