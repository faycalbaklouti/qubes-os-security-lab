# End-to-End Proof: `qubes-update-gui` details pane selection sync (`QubesOS/qubes-issues#10117`)

`qubes-update-gui` leaves the details header and log buffer showing the previous qube whenever `Gtk.TreeSelection` changes on `progress_list` without emitting `GtkTreeView::row-activated` (for example, when clicking rapidly across rows and releasing the mouse button after slight pointer motion onto another row), and shows the wrong qube when returning from a sorted `summary_list` because `row_selected()` indexes `self.vms_to_update` by `TreePath` index instead of reading column 0 of the model.

Connecting `GtkTreeSelection::changed` on `self.selection` and reading `model[tree_iter][0]` keeps the details pane synchronized with the highlighted row in both cases.

## Versions and Environment

- Target issue: `QubesOS/qubes-issues#10117`
- Target repository: `QubesOS/qubes-desktop-linux-manager`
- PR head commit (`main`): `9e98d775911d90cb3c66b3be2bce30f2d5bcace1` (base `origin/main` `364dc8a94d3d`)
- Live R4.3.2 RPM build: `qubes-desktop-linux-manager-4.3.26-1.patched.fc41.noarch.rpm` built with `rpmbuild -bb` from `origin/release4.3` (`abed786495fb`) + clean `git cherry-pick` (`0e73ceceb6`, zero conflicts; `main` targets R4.4 `python3-qubesadmin >= 4.4.3`)
- Live test environment: Qubes OS 4.3.2 nested lab (KSM on at L0; deterministic UI signal behavior, not timing-sensitive), Xen `4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `python3-qubesadmin-4.3.36-1.fc41.noarch`, Xfce session on `:0` (`1280x800` whole-screen QMP `screendump` captures)
- Stock package (`before`): `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch` (`progress_page.py` sha256 `2ee0f0ab4672c4b3eb07f4de1dec6701437722b96645ba1de21eeb848236a2ca`, `rpm -V` clean)
- Patched package (`after`): `qubes-desktop-linux-manager-4.3.26-1.patched.fc41.noarch` (`progress_page.py` sha256 `736deb37d8ba31c4a9db4417e5891c4a074ad113273578bdfdca4e85de46a9c8`, `rpm -V` clean)

## Before vs. After Results

| Scenario | Stock `4.3.26-1.fc41` | Patched `4.3.26-1.patched.fc41` |
|---|---|---|
| Fast click across rows (`mousedown` on `test-vm-b`, pointer moves onto `test-vm-a` before `mouseup`) | `test-vm-b` is highlighted blue, details pane stays stuck on `Details for test-vm-a:` ([01-before-rapid-click-mismatch.png](01-before-rapid-click-mismatch.png)) | `test-vm-b` is highlighted blue, details pane updates immediately to `Details for test-vm-b:` ([03-after-rapid-click-synced.png](03-after-rapid-click-synced.png)) |
| Sort `summary_list` descending by `Qube name`, click top row (`test-vm-b`) | Returns to progress page with `test-vm-b` highlighted at row 0, details pane shows `Details for test-vm-a:` ([02-before-sorted-summary-mismatch.png](02-before-sorted-summary-mismatch.png)) | Returns to progress page with `test-vm-b` highlighted at row 0, details pane shows `Details for test-vm-b:` ([04-after-sorted-summary-synced.png](04-after-sorted-summary-synced.png)) |
| Normal-use regression (`Copy details to global clipboard`, `Next -> Finish`) | N/A | Copies `Updating test-vm-b...` to `/var/run/qubes/qubes-clipboard.bin` (`.source = dom0`) and exits cleanly ([regression-run.log](regression-run.log)) |
| Unit & CI suite on `main` (`9e98d775911d`) | 2 new regression tests fail on unpatched `main` | `93 passed` in `qui/updater/tests`, `black -l88 --check` clean, `pylint 10.00/10`, `mypy` clean ([unit-ci.log](unit-ci.log)) |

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

## Raw Logs

- [before-run.log](before-run.log)
- [after-run.log](after-run.log)
- [regression-run.log](regression-run.log)
- [unit-ci.log](unit-ci.log)

## Untested Scope

Not tested on bare-metal hardware or with a separate GuiVM; `ProgressPage` selection handling is local GTK3 `TreeSelection` / `ListStore` wiring inside the `qubes-update-gui` client process.
