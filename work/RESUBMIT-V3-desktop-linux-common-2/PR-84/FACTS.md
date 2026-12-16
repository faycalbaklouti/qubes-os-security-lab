# Facts for QubesOS/qubes-desktop-linux-common#84 (revision)

Title (unchanged): appmenus: keep appicons_create() inside the icons directory [bug:low]
Kind: bug:low. Not a security issue: only dom0 or a management qube can set the `menu-items` feature, so nothing
crosses a qube boundary; this is hardening (we closed QubesOS/qubes-issues#11324 as not planned for that reason).

## Symptom
Updating the app menu icons of a qube (`qvm-appmenus --update`) can re-tint an existing icon of another qube when the
qube's `menu-items` feature holds an entry with a "/", for example
`thunar.desktop ../../<other qube>/apps.icons/org.mozilla.firefox.desktop`. The other qube's Firefox icon turns into a
copy tinted with this qube's label colour (blue -> red in the test).

## Who is affected and when
Only when dom0 or a management qube writes such an entry into `menu-items`. `qubes.GetAppmenus` never produces one, and
an entry with "/" never gets a menu entry either.

## Cause
`appicons_create()` uses each `menu-items` entry (or line of the legacy whitelist file) as given to build the source
and destination icon paths, so `../` or an absolute path points outside the qube's `apps.icons` directory.

## The change
Commit 1 (`qubesappmenus/__init__.py`, 2 lines added, 1 removed): skip entries that contain "/" when listing the expected
icons. This matches `appmenus_create()`, which selects .desktop files by base name, so icons and menu entries stay
consistent. Empty entries and names like `_private.desktop` or `org..example.desktop` behave as before.
Commit 2 (`qubesappmenus/tests.py`, 22 lines): one test in `TC_00_Appmenus` with a valid entry and one pointing at
another qube's icon under a different base name.
Diff against main: 2 files changed, 24 insertions(+), 1 deletion(-) (the PR before: 95 insertions, 1 deletion; the
empty-entry filter and the second test were dropped because the bug doesn't need them).

## Why this design
The filter sits once, where entries become file paths. Alternatives not taken: building the icon list from the files in
the template directories (changes icon order and duplicate handling), and `os.path.basename()` on each entry (would
create icons for entries that never get a menu entry).

## Verification (goes in the Testing fold, not the visible text)
- Unit tests, the repository's CI job (pylint + `coverage run -m unittest -v qubesappmenus.tests`, qubesos-ci image,
  Python 3.15.2): main 22 tests OK; commit 1 alone 22 OK; commit 2 23 OK; pylint 10.00/10 on each. The new test fails on
  main, with the fix reverted, and with a `basename()` variant of the filter.
- End to end on a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6, KSM off), dom0 packages built as RPMs from main
  992d022c and from this branch (tree 6a89d029), installed in turn: main, this branch, main again. Two throwaway qubes,
  a blue and a red one; dom0 sets the red qube's `menu-items` to
  `thunar.desktop ../../<blue qube>/apps.icons/org.mozilla.firefox.desktop` and runs `qvm-appmenus --update --force` on it.
- Decisive lines (run.log):
    [main] blue qube's icon after: sha256 ea836b3c7f67cf65 pixel(128,128)=(251, 38, 38, 255) OVERWRITTEN
    [revision] blue qube's icon after: sha256 df1fc4a9c848ca35 pixel(128,128)=(68, 147, 249, 255) UNCHANGED
    [main-again] blue qube's icon after: sha256 ea836b3c7f67cf65 pixel(128,128)=(251, 38, 38, 255) OVERWRITTEN
  In every arm the red qube got only thunar.png from that list.
- Normal use, same in every arm: `menu-items` = `thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop`
  gives the icons org.mozilla.firefox.png thunar.png xfce-settings-manager.png and the matching menu entries; an empty
  `menu-items` gives no icons.
- Full-screen dom0 screenshots of Thunar on the blue qube's icon folder after the update: on main its Firefox icon is
  red, with this branch it stays blue. Screenshot URLs: PROOF_URL/e2e/shots/main-blue-icons-fullscreen.png and
  PROOF_URL/e2e/shots/revision-blue-icons-fullscreen.png (raw links are filled in by the publisher).
- Afterwards the signed 4.3.1 packages were restored (`rpm -V` clean), 0 qubesd tracebacks, the test qubes removed.
- Not tested: release4.3 (same `appicons_create()` code there; not part of this PR); Debian packaging (no change to it).
- Proof page with full logs, scripts, build hashes and CI logs: PROOF_URL

## References
Related to QubesOS/qubes-issues#11324 (closed as not planned, so `Related to`, not `Fixes`).
