# PR 368 plan: Qubes Update's details pane shows the log of another qube

Item RESUBMIT-V3-desktop-linux-manager-PR-368, QubesOS/qubes-desktop-linux-manager#368, fixes QubesOS/qubes-issues#10117 (user report, 4.2 and 4.3). Plan, code and commit messages by Claude Opus 5.5. The PR head's code came from Gemini 4 Carbon and Fable 5.2 lanes (attribution record), so every line is written again in this lane; the production change stays the same because it is what I would write.

## Problem
The details pane changes only on `row-activated`. With `activate-on-single-click`, GTK moves the selection on button press but emits `row-activated` only when the button comes up over the same row, so a click that slides onto another row moves the highlight and leaves the pane on the old qube. Also `row_selected()` picks the qube from `vms_to_update` by row number; the summary table shares the list store, so after sorting it the numbers point at other qubes.

## Owner note (C1.2)
1. Owner: the progress list's `Gtk.TreeSelection`, which holds the chosen row; the model holds the row object in column 0.
2. Existing pieces: `QubeUpdateDetails.set_active_row()` renders the pane; `back_by_row_selection()` (summary click) already goes through `row_selected()`.
3. Siblings: `show()` resets the selection and the pane.
4. Places this patch will change: `__init__` (connect `changed`), a new `selection_changed()`, and `row_selected()` (only selects). Pane updates on row choice: 1 place on base, 1 on head.

## Options
A. Follow `TreeSelection::changed` and read the row from the model (+7 -2), keep the `row-activated` connection so its behaviour stays (the list has can-focus false, so this is not about keyboard navigation). Fixes both triggers in one handler.
B. Fix only the lookup (read the model in `row_selected()`): leaves the reported press-and-slide case.
C. Drop `row-activated` as well: one line less, but changes keyboard activation nobody reported.

Recommendation: A, the PR head's production code. Smallest change that covers both triggers in the owner.

## Commits
1. `updater: refresh details pane on selection changes` (the log uses `updater:` for this directory: 50 to 2) with `Fixes QubesOS/qubes-issues#10117`.
2. `updater: test which qube the details pane shows`: one fixture and two tests in `qui/updater/tests/test_progress_page.py`, one per trigger, checking only which row the pane shows (36 lines; the head had 76 lines building the page twice and re-checking label text that `test_set_active_row` covers).
Shortstat vs main: head +83 -2, revision +43 -2; production file byte for byte the head's.

## Proof
The 13 Dec live run installed `release4.3` plus this production change on Qubes OS 4.3.2 (nested lab): stock left the pane on `test-vm-a` with `test-vm-b` highlighted in both triggers, the change showed `test-vm-b`; regression: copy to clipboard, Next and Finish. Same production file, so no re-run. Limits: nested lab with KSM on at the outer host, test qubes failed to start so logs hold only the start error, no bare metal, no separate GuiVM.

## Text plan
Visible: the wrong log, the two triggers, the fix in one sentence. Bold Testing fold: where, before and after, regression, limits, one screenshot pair, proof link. Title: commit subject plus `[bug:low]`. No reply: no review.

## Choice
A, two commits.

Round 1 (GPT 6.3 Astra) agreed with option A; its points on the text plan and the evidence are answered in round-1/RESPONSES.md and applied to FACTS.md.
