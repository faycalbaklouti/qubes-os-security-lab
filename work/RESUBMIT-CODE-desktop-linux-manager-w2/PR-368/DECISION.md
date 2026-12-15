# QubesOS/qubes-desktop-linux-manager#368: decision

Decision: keep the code, rewrite the tests and the commit message (queued as a pr-revision, since the tree changes). Written by Claude Opus 5.5.

## Why the code stays
It's the change I would write. The details pane should follow the progress list's `Gtk.TreeSelection`, which owns the choice of row, and take the row object from column 0 of the model. One handler fixes both ways the pane shows another qube's log: a click released over another row (QubesOS/qubes-issues#10117, confirmed on 4.3 by two users), and a click in the sorted summary table, which shares the list store. Production diff +7 -2 in one file. `row_selected()` keeps only the selection, which also covers `back_by_row_selection()`. Dropping the `row-activated` connection too would save a line but changes keyboard activation, which nobody reported.

## What changes
- Commit message: no `Co-authored-by: sisyphus-dev-ai` trailer (user, 14 Dec), the repository's `updater:` prefix (`git log -- qui/updater`: `updater:` 50, `qui-updater:` 2), shorter sentences, fewer code names, `Fixes QubesOS/qubes-issues#10117` last.
- Tests: the PR's two tests (76 lines) built the page and a real list twice and checked label and buffer text that `test_set_active_row` already covers. The revision has one fixture and two tests, one per behaviour the message names, and checks only which row the pane shows (38 lines). Both fail on main, pass with the fix and fail with it reverted (Fedora 41 CI image, work/ci/arms-f41.log).

| | PR head 2818fba1 | revision |
|---|---|---|
| `git diff --shortstat` vs main 364dc8a | 2 files, 83 insertions, 2 deletions | 2 files, 45 insertions, 2 deletions |
| changed lines outside tests | 9 | 9 (byte for byte the same progress_page.py) |
| test lines | 76 | 38 |

## Proof
The production change is the one the 13 Dec live run installed on Qubes OS 4.3.2: release4.3 plus this commit gives the progress_page.py with sha256 736deb37...a9c8 recorded in that run's after arm. So that run (stock 4.3.26 and the rebuilt package, both triggers, full-screen screenshots) covers what ships and isn't repeated. Limits stay as that run said: nested lab with KSM on at the outer host, the test qubes failed to start so the logs only hold the start error, no bare metal, no separate GuiVM.
