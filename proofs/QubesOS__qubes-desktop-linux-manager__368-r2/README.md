# qubes-desktop-linux-manager#368: which qube the updater's details pane shows

Qubes Update can show the log of a different qube from the one selected in the list (QubesOS/qubes-issues#10117). The pane changed only on `row-activated`, which GTK doesn't emit when a click starts on one row and ends on another. The pane also picked the qube by row number, which goes wrong after the summary table, which shares the list store, is sorted. The change follows the selection's `changed` signal and takes the row from the model.

The branch has two commits, the fix and then the tests. Its tree is `7774fe9a31859ad8cb4fdb075fe4d75d7ea302b1`.

## Live run on Qubes OS 4.3.2 (13 Dec)

The full run is on its own page: [QubesOS__qubes-desktop-linux-manager__updater-selection-details](../QubesOS__qubes-desktop-linux-manager__updater-selection-details/README.md). It ran on Qubes OS 4.3.2 in a virtual machine, without a separate GUI qube, with the released `qubes-desktop-linux-manager-4.3.26-1.fc41` and then the same version rebuilt from `release4.3` with this change. The progress page file it installed has the same code as this branch, which only rewords the docstring of the row-activated handler afterwards.

| Clicks on dom0's display (`xdotool`) | released 4.3.26 | with the change |
|---|---|---|
| press on `test-vm-b`, release over `test-vm-a` | `test-vm-b` highlighted, pane shows `test-vm-a` | pane shows `test-vm-b` |
| summary sorted by name (descending), click the top row `test-vm-b` | back on the progress page, `test-vm-b` highlighted, pane shows `test-vm-a` | pane shows `test-vm-b` |

The screenshots of the released package are [01](../QubesOS__qubes-desktop-linux-manager__updater-selection-details/01-before-rapid-click-mismatch.png) and [02](../QubesOS__qubes-desktop-linux-manager__updater-selection-details/02-before-sorted-summary-mismatch.png). Those with the change are [03](../QubesOS__qubes-desktop-linux-manager__updater-selection-details/03-after-rapid-click-synced.png) and [04](../QubesOS__qubes-desktop-linux-manager__updater-selection-details/04-after-sorted-summary-synced.png). The test qubes failed to start in that test system, so each log only holds the start error. The header and the log still show which qube the pane follows. With the change, "Copy details to global clipboard" copied the shown log, and Next and Finish closed the updater normally.

## Unit tests and CI

`unit-and-ci.txt` holds the runs in the repository's CI image. The fix commit alone passes the existing suite: 446 passed, 1 skipped. With the test commit, 448 passed, 1 skipped. Pylint gives 10.00/10, and mypy and black are clean on both commits. Both new tests fail on the code of `main`, pass on the branch and fail again with the fix commit reverted.

One of the first full runs on the branch aborted (SIGABRT under coverage) while other test containers ran on the same host. It didn't happen again in 9 more runs on the branch, which all gave 448 passed, or in 8 runs on `main`, which all gave 446 passed. Those repeated runs used the previous version of the test commit, which differs only in one fixture line and a test name.

## Not covered

Bare metal, a separate GUI qube, and the logs of real updates.

Written with AI assistance: AI models wrote the patch, the tests and this page, and ran the tests, with nothing checked by hand.

<!-- models: QubesOS/qubes-desktop-linux-manager#368 -->
## Models used for each step of QubesOS/qubes-desktop-linux-manager#368

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | none (problem reported by a person in QubesOS/qubes-issues#10117); attribution.json also lists Gemini 4 Neon (EXP-U15) for the finder lane |
| verification | Gemini 4 Carbon (lane IF6, 13 Dec live run, per attribution.json); Claude Fable 5.2 (EXP-U15-ver, self-report); Claude Opus 5.5 (this lane, 16 Dec: CI per commit, arms, repeat runs, screenshots checked by eye) |
| code | Claude Opus 5.5 (this lane: every line written in this session; the head's code came from Gemini 4 Carbon and Fable 5.2 lanes per attribution.json and was retyped, keeping its production behaviour) |
| review | Claude Opus 5.5 (judge JQ-IF6, 13 Dec, self-report), GPT 6.3 Astra (this lane's council: round 1 plan, round 2 patch clean, round 3 shape ship on 7774fe9a; body round 1 clean) |
| text | Claude Opus 5.5 (this lane: FACTS.md, prose_writer.py draft, restorations after the cut, disclosure sentence); cuts by GPT 6.3 Astra (body round 1); the original body is not reused |
| kind judgement | unknown (original tag [bug:low]); kept by Claude Opus 5.5 in this lane, no security claim |
<!-- /models: QubesOS/qubes-desktop-linux-manager#368 -->
