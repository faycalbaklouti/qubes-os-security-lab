# QubesOS/qubes-desktop-linux-manager#368: decision

Decision: keep the production behaviour, rewrite the tests and split the commits; queued as pr-revision. Every changed line typed in this session by Claude Opus 5.5. The head's code came from lanes on Gemini 4 Carbon and Fable 5.2 (attribution.json), so it is written again here.

- Following the progress list's `Gtk.TreeSelection::changed` and reading the row object from the model is the change I would write: the selection owns the chosen row, and one handler fixes both triggers of QubesOS/qubes-issues#10117 (a click released over another row, a click in the sorted summary table). progress_page.py has the PR head's code; only the stale docstring of row_selected() was reworded after the patch round, so the 13 Dec live run (proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details) still covers its behaviour. I checked its four screenshots by eye.
- Tests: one fixture and two tests (36 lines; the fixture uses the builder's real cancel button because show() hides it) checking which row the pane shows, instead of 76 lines building the page twice and re-checking label text that test_set_active_row covers. Similar to the plan of lane RESUBMIT-CODE-desktop-linux-manager-w2, whose test code was never queued.
- Commits: fix with `Fixes QubesOS/qubes-issues#10117`, then the tests. Title "updater: refresh details pane on selection changes [bug:low]".
- No reply: no review.
- shortstat vs main: head 2 files +83 -2; revision 2 files +44 -5 (production +8 -5: the head's +7 -2 plus the reworded docstring, 1 line for 3).
