# QubesOS/qubes-desktop-linux-manager#368: facts for the text

Written by Claude Opus 5.5 from the final branch (commits f3c5dc1 fix, c9e1372 test; tree 7774fe9a31859ad8cb4fdb075fe4d75d7ea302b1) and the proof pages. One fact per line; the prose step decides what is visible.

1. Symptom: Qubes Update can show the log of a different qube from the one selected in the list. QubesOS/qubes-issues#10117 reports it on 4.2 and 4.3 ("click around quickly").
2. Two ways it happens: a click that starts on one row and is released over another moves the highlight but leaves the details pane on the previous qube; and after sorting the summary table by a column, clicking a qube there goes back to the progress page and shows another qube's log.
3. Cause: the pane changed only on `row-activated`. The list activates on a single click, and GTK moves the selection when the button goes down but emits `row-activated` only when it comes up over the same row. The pane also took the qube by row number from the list of qubes to update; the summary table shares the list store and can be sorted, and then the row numbers point at other qubes.
4. Change: the pane follows the selection's `changed` signal and takes the row object from the model; the row-activated handler only selects the row (a click in the summary table goes through it too). `row-activated` stays connected, so keyboard activation works as before.
5. Why this design: the selection owns which row is chosen, and the model holds the row object, so one handler covers both triggers without a lookup by index.
6. Verification, live (13 Dec): Qubes OS 4.3.2 in a virtual machine, without a separate GUI qube. The released `qubes-desktop-linux-manager-4.3.26-1.fc41`, then the same version rebuilt from `release4.3` with this change (the installed `qui/updater/progress_page.py` has the same code as this branch; the branch only rewords the docstring of the row-activated handler). The updater ran for two test qubes and the rows were clicked with `xdotool` on dom0's display; full-screen screenshots.
   - Released: press on `test-vm-b`, release over `test-vm-a`: `test-vm-b` is highlighted, the pane shows `test-vm-a`. Sorted summary (name, descending), click the top row `test-vm-b`: back on the progress page, `test-vm-b` highlighted, the pane shows `test-vm-a`.
   - Patched: the pane shows `test-vm-b` in both cases.
   - Regression with the change: "Copy details to global clipboard" copied the shown log, then Next and Finish closed the updater normally.
   - Limitation: the test qubes failed to start in that test system, so each log holds only the start error; the header and the log still show which qube the pane follows.
   - Screenshots: `01-before-rapid-click-mismatch.png`, `03-after-rapid-click-synced.png` (and 02/04 for the sorted case). Checked by eye in this lane: in 01 and 02 `test-vm-b` is highlighted and the pane says "Details for test-vm-a", in 03 and 04 it says "Details for test-vm-b".
7. Flakiness: one of the first full runs of `run-tests.sh` on the branch aborted (SIGABRT under coverage) while other test containers ran on the same host; it didn't happen again in 9 more runs on the branch (448 passed each) or 8 runs on `main` (446 passed each).
8. Verification, unit and CI (this lane, Fedora 41 image with the commands of `.gitlab-ci.yml`): the fix commit alone passes the existing suite (446 passed, 1 skipped); with the test commit 448 passed, 1 skipped; pylint 10.00/10, mypy and black clean on both. Both new tests fail on `main`'s code, pass on the branch and fail with the fix commit reverted.
9. Not covered: bare metal; a separate GUI qube; logs of real updates (see the limitation).
10. Proof page: PROOF_URL (this lane's page with the CI log and the decisive lines; it links the 13 Dec live run in `proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details`).
11. References: `Fixes QubesOS/qubes-issues#10117`.
12. Disclosure sentence: added by the lane at assembly.
