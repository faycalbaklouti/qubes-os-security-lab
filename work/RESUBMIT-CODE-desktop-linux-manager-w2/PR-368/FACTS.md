# QubesOS/qubes-desktop-linux-manager#368: facts for the text

Written by Claude Opus 5.5 on 15 Dec 2026 from the final commit, the CI log of 15 Dec and the proof of the live run of 13 Dec. Each line is one fact; the prose step decides what is visible. The proof link is the published folder of 13 Dec, which still describes the shipped code: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/README.md

## The D1 list

1. Symptom: in Qubes Update, the details pane can show the log of a qube other than the one highlighted in the list.
2. Who and when: anyone who opens the details of a qube during or after an update. Two ways: a click that starts on one row and is released over another (the "click around quickly" case of QubesOS/qubes-issues#10117, reported on 4.2 and confirmed on 4.3 by two users), and a click on a row of the summary table after sorting it by a column.
3. Cause: the pane changed only on `row-activated`. With `activate-on-single-click`, GTK moves the selection when the button goes down but emits `row-activated` only when it comes up over the same row. Also, `row_selected()` took the qube by row number from `vms_to_update`; the progress and summary lists share one `Gtk.ListStore`, so after sorting the summary table, row numbers point at other qubes.
4. The change: the pane follows `Gtk.TreeSelection::changed` and takes the row object from column 0 of the model; `row_selected()` only selects the row (it is also what a click in the summary table calls). One commit, +45 -2: 9 changed lines in `qui/updater/progress_page.py`, two tests of 38 lines in the existing `qui/updater/tests/test_progress_page.py`.
5. Why this design (only if a maintainer would ask): the selection owns the choice of row, and the model holds the row object, so one handler covers both triggers with no lookup by index. The `row-activated` connection stays; dropping it would change keyboard activation, which nobody reported.
6. Verification:
   - Live, 13 Dec, Qubes OS 4.3.2 (nested lab): stock `qubes-desktop-linux-manager-4.3.26-1.fc41`, then the same version rebuilt from `release4.3` with this change, clicks with `xdotool`, full-screen screenshots. Stock: press on `test-vm-b`, release over `test-vm-a` left `test-vm-b` highlighted and the pane on `test-vm-a`; with the change the pane showed `test-vm-b`. Same for a click on the top row of the summary table sorted by name. Regression: "Copy details to global clipboard" copied the shown log, Next and Finish ended the updater normally. Proof link above.
   - The code shipped is the code tested: `release4.3` plus this commit gives `progress_page.py` with sha256 736deb37...a9c8, the file recorded in the after run; `release4.3` alone gives 2ee0f0ab...a2ca, the before run.
   - Unit, 15 Dec, Fedora 41 image with CI's packages and commands: `xvfb-run ./run-tests.sh` 448 passed, 1 skipped (main: 446 passed, 1 skipped); `pylint` 10.00/10, `mypy` and `black -l88 --check` clean. Both new tests fail on main, pass with the commit and fail again with the change reverted.
7. Limits: nested lab with KSM on at the outer host; the test qubes failed to start there, so each log only holds the start error (the header and the log still show which qube the pane follows); no bare metal and no separate GuiVM.
8. References: `Fixes QubesOS/qubes-issues#10117` (in the commit message). The commit cherry-picks onto `release4.3`; only the test file has a conflict there, in an unrelated part of the file.

## State of the branch

- New commit on `main` 364dc8a9 (filled in at the end of the lane), tree `26c8411bfcf6a0d4570ce03e42444601843a3707`. It replaces `2818fba1` (one commit) with one force-push.
- `git diff --shortstat` against main: +83 -2 for the PR today, +45 -2 for the revision. `progress_page.py` is byte for byte the PR head's; the tests and the commit message are new, and the `Co-authored-by` trailer is gone.
- Title after the push: the commit subject plus the tag, "updater: refresh details pane on selection changes [bug:low]" (the old title starts with `qui-updater:`, which the repository's log doesn't use).
- No review and no comment by a person on the PR (one Codecov bot comment).

## Kind
`[bug:low]` as on the PR: a display mismatch in the updater; no data loss, no effect across qubes, and clicking the row again shows the right log. No security claim.

## Corrections the text needs
- The body of 13 Dec says the commit "touches the same files as #363 and #365". With #365's revision that's no longer true for #365 (it now changes only `qubes_config/`); #363 still touches `qui/updater/progress_page.py` and its tests. `git merge-tree` (git 2.43) shows no conflict between this revision and #361, #363, #366 or #365's revision.
- The body's test sentence names the two old tests by behaviour; the new tests are `test_details_follow_selection` and `test_details_after_click_in_sorted_summary`.
