Updater: keep the details pane on the selected qube

Qubes Update can show the log of a different qube from the one highlighted in the progress list. This happens when a click starts on one row and is released over another. The highlight moves, but the details pane stays on the previous qube. It also happens after the summary table is sorted by a column. Clicking a qube there goes back to the progress page and shows another qube's log.

The pane changed only on `row-activated`, and GTK emits that signal only when the button is released over the row where it went down. The pane also looked up the qube by row number. The summary table shares the list store, so once it is sorted, those numbers point at other qubes.

With this change, the pane follows the selection's `changed` signal and takes the row object from the model. Activating a row by keyboard or from the summary table now only selects it.

Fixes QubesOS/qubes-issues#10117

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 in a virtual machine without a separate GUI qube, first with the released 4.3.26-1 package and then with the same version plus this change. With the released package, both the press-and-release click and the click in the sorted summary left `test-vm-b` highlighted while the pane showed `test-vm-a`. With the change, the pane showed `test-vm-b` in both cases, copying the details to the global clipboard still worked, and Next and Finish closed the updater normally. The test qubes failed to start in that system, so each log held only the start error, and I didn't test on bare metal or with a GUI qube. The two new unit tests fail without the fix, and the screenshots and CI log are at PROOF_URL.

</details>
