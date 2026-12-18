# Qubes Update: the details pane showed the wrong qube after a selection change, and the patch fixed it

Qubes Update kept showing the previous qube's details after a click spanning two rows or a return from a sorted summary table. With the patch, the pane followed the highlighted row in both cases. This is [QubesOS/qubes-issues#10117](https://github.com/QubesOS/qubes-issues/issues/10117), which a user reported. The patched dom0 package ran on Qubes OS 4.3.2, and the raw logs are listed under [Raw logs](#raw-logs).

Pull request: [QubesOS/qubes-desktop-linux-manager#368](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/368), open on 18 December 2026, for the issue above, which was open too. It was opened on 13 December from the tree tested here: commit `9e98d775` became the signed head `2818fba1` with the same tree. The head is now `106a39c9`, with the fix and its tests in two commits, and that branch has its own record: [QubesOS__qubes-desktop-linux-manager__368-r2](../QubesOS__qubes-desktop-linux-manager__368-r2/README.md).

## Cause and fix

`qubes-update-gui` leaves the details header and log buffer showing the previous qube whenever `Gtk.TreeSelection` changes on `progress_list` without emitting `GtkTreeView::row-activated`. It also shows the wrong qube when returning from a sorted `summary_list`, because `row_selected()` indexes `self.vms_to_update` by `TreePath` index instead of reading column 0 of the model.

The fix connects `GtkTreeSelection::changed` on `self.selection` and reads `model[tree_iter][0]`.

## Before vs. After Results

| Scenario | Stock | Patched |
|---|---|---|
| Fast click across rows | `test-vm-b` highlighted, pane stuck on `test-vm-a` (screenshot 01 below) | `test-vm-b` highlighted, pane shows `test-vm-b` (screenshot 03) |
| Back from the sorted summary table | `test-vm-b` highlighted at row 0, pane shows `test-vm-a` (screenshot 02) | `test-vm-b` highlighted at row 0, pane shows `test-vm-b` (screenshot 04) |
| Normal use: copy the details, then Next and Finish | N/A | works |
| Unit tests and linters | 2 new tests fail on `main` (not in the log) | 93 passed, linters clean |

Stock is `4.3.26-1.fc41` and patched `4.3.26-1.patched.fc41`.

- Fast click: a `mousedown` on `test-vm-b`, then the pointer moves onto `test-vm-a` before `mouseup`. On stock, `test-vm-b` is highlighted blue and the details pane stays stuck on `Details for test-vm-a:`. With the patch the pane updates immediately to `Details for test-vm-b:`.
- Sorted summary: sort `summary_list` descending by `Qube name` and click the top row (`test-vm-b`). Both builds return to the progress page with `test-vm-b` highlighted at row 0. The details pane shows `Details for test-vm-a:` on stock and `Details for test-vm-b:` with the patch.
- Normal-use regression: `Copy details to global clipboard`, then `Next -> Finish`. It copies `Updating test-vm-b...` to `/var/run/qubes/qubes-clipboard.bin` (`.source = dom0`) and exits cleanly (`regression-run.log`).
- Unit and CI suite on `main` (`9e98d775911d`): `93 passed` in `qui/updater/tests`, `black -l88 --check` clean, `pylint 10.00/10`, `mypy` clean (`unit-ci.log`). `unit-ci.log` has only the run with the fix, not the reported failure of the 2 new regression tests on unpatched `main`.

The pointer input of the fast click, from [before-run.log](before-run.log): a click on the first row, then a press on the second row that is released over the first.

```text
$ xdotool mousemove 220 226 click 1 && xdotool mousemove 220 258 mousedown 1 mousemove 220 226 mouseup 1
```

## Full-Screen Framebuffer Captures

### Before (stock `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch`)

Fast click selecting `test-vm-b` leaves `Details for test-vm-a:` displayed:

![Before rapid click mismatch](01-before-rapid-click-mismatch.png)

Clicking top row `test-vm-b` on descending-sorted summary table displays `Details for test-vm-a:`:

![Before sorted summary mismatch](02-before-sorted-summary-mismatch.png)

### After (patched `qubes-desktop-linux-manager-4.3.26-1.patched.fc41.noarch`)

Fast click selecting `test-vm-b` immediately displays `Details for test-vm-b:`:

![After rapid click synced](03-after-rapid-click-synced.png)

Clicking top row `test-vm-b` on descending-sorted summary table displays `Details for test-vm-b:`:

![After sorted summary synced](04-after-sorted-summary-synced.png)

These are whole-screen QMP `screendump` captures at `1280x800`.

## Versions and Environment

- Target issue: `QubesOS/qubes-issues#10117`. Target repository: `QubesOS/qubes-desktop-linux-manager`.
- Commit tested on `main`: `9e98d775911d90cb3c66b3be2bce30f2d5bcace1` (base `origin/main` `364dc8a94d3d`).
- Live R4.3.2 RPM build: `qubes-desktop-linux-manager-4.3.26-1.patched.fc41.noarch.rpm`, built with `rpmbuild -bb` from `origin/release4.3` at `abed786495fb`, plus a clean `git cherry-pick` of the fix (`0e73ceceb6`, zero conflicts). `main` targets R4.4 and needs `python3-qubesadmin >= 4.4.3`.
- Live test environment: Qubes OS 4.3.2 running nested under KVM (KSM on at L0). This is deterministic UI signal behavior, not timing-sensitive.
- Xen `4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `python3-qubesadmin-4.3.36-1.fc41.noarch`, Xfce session on `:0`.
- Stock package (`before`): `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch`, `progress_page.py` sha256 `2ee0f0ab4672c4b3eb07f4de1dec6701437722b96645ba1de21eeb848236a2ca`, `rpm -V` clean.
- Patched package (`after`): `qubes-desktop-linux-manager-4.3.26-1.patched.fc41.noarch`, `progress_page.py` sha256 `736deb37d8ba31c4a9db4417e5891c4a074ad113273578bdfdca4e85de46a9c8`, `rpm -V` clean.

## Raw Logs

- [before-run.log](before-run.log): the stock package, with versions, file hash and pointer input.
- [after-run.log](after-run.log): the same steps with the patched package.
- [regression-run.log](regression-run.log): the normal-use check.
- [unit-ci.log](unit-ci.log): the unit tests, `black`, `pylint` and `mypy`.

## Untested Scope

Not tested on bare-metal hardware or with a separate GuiVM. `ProgressPage` selection handling is local GTK3 `TreeSelection` / `ListStore` wiring inside the `qubes-update-gui` client process.

Models used: tests by Gemini 4 Carbon, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
