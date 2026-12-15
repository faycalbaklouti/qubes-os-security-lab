# PR 368 plan: the updater's details pane shows another qube's log

Item RESUBMIT-dlm-368, QubesOS/qubes-desktop-linux-manager#368, fixes the user report QubesOS/qubes-issues#10117 (confirmed on 4.3 by two users). Plan and code by Claude Opus 5.5.

## Problem
The details pane of Qubes Update can show the log of a qube other than the highlighted one. The pane follows only `row-activated`. With `activate-on-single-click`, GTK moves the selection on button press but emits `row-activated` only when the button is released over the same row, so a click that slides onto another row leaves the pane on the old qube (the issue's case). `row_selected()` also looks the qube up in `vms_to_update` by row number. The summary table shares the same `Gtk.ListStore` and can be sorted, so after sorting, a click there selects one qube and shows another.

## Owner note (C1.2)
1. Owner: the progress list's `Gtk.TreeSelection` (`self.selection`); the details pane (`QubeUpdateDetails.set_active_row()`) should follow it.
2. Existing: `self.selection` is already kept on `ProgressPage`, and column 0 of the model holds the `RowWrapper` (`RowWrapper.list_store` appends `[self, ...]`), so no lookup in `vms_to_update` is needed.
3. Siblings: `back_by_row_selection()` (a click in the summary table) goes through `row_selected()`; `show()` clears the selection and the pane.
4. Places this patch will change: `ProgressPage.__init__` (connect `changed`), a new `selection_changed()`, `row_selected()` (only selects); tests in `qui/updater/tests/test_progress_page.py`.

## Options
A. Keep the PR's code (+7 -2). It's what I would write: one handler, the GTK way, both triggers fixed by reading the row from the model.
B. Stay on `row-activated` and read the row from the model at the activated path. That fixes the sorted case but not the reported one. Rejected.
C. A, and also drop the `row-activated` connection, since the selection already follows the click. One line less, but it changes the keyboard activation path, which nobody reported. Not needed for the bug. Rejected.

## What changes against the PR head
- Commit message written again. `updater:` prefix (`git log -- qui/updater`: `updater:` 50, `qui-updater:` 2, both by one outside contributor). No `Co-authored-by` trailer (user, 14 Dec). Fewer code names. `Fixes QubesOS/qubes-issues#10117` last.
- Tests. The PR's two tests (76 lines) build the same page and list twice, and check the label and text buffer, which `test_set_active_row` already covers. Write two tests, one per behaviour the commit message names, sharing one fixture for the page with a real list, and assert only which row the pane shows. Target: about 40 lines. Both must fail on main.
- Production code unchanged, byte for byte the PR head's `progress_page.py`.

## Maintainers' preference (evidence)
- Repository guide: tests with the repository's fixtures, testing behaviour, not a copy of the logic (#330); "A fix adds a test for the changed function" (#262).
- qubes-code-quality C4.3 and C3.7: one test per behaviour; shared setup in one fixture, not repeated.
- User, 14 Dec: no tool or model co-author trailer on any commit.

## Proof
The production file is unchanged, so the 13 Dec live run covers what ships. That run used stock 4.3.26 and the same version rebuilt with this change, on Qubes OS 4.3.2, covering both triggers with full-screen screenshots. I'll confirm its installed file is this commit's `progress_page.py`. New unit tests: three arms with the repository's test command, plus pylint, black and mypy as CI runs them.
