Qubes Update can show the wrong log for the highlighted qube in the progress list. Pressing on one row and releasing over another moves the highlight but leaves the details pane on the previous qube. After sorting the summary table by a column, clicking a qube returns to the progress page and shows another qube's log.

The pane updated only on `row-activated`, which GTK emits only if the press and release occur on the same row. The pane also looked up qubes by row number. Sorting the shared list store in the summary table makes those numbers point at other qubes.

The pane now follows the selection's `changed` signal and takes the row object from the model. Row activation now only selects the row, including from the summary table.

<details><summary><strong>Testing and verification</strong></summary>

I tested the released 4.3.26-1 package, then the same version with this fix, in a Qubes OS 4.3.2 VM without a separate GUI qube. With the released package, both cases left `test-vm-b` highlighted while the pane showed `test-vm-a`. With the fix, both cases showed `test-vm-b` in the pane, copying details to the global clipboard worked, and Next and Finish closed the updater normally. The test qubes failed to start, so each log held only the start error, and I didn't test on bare metal or with a GUI qube. The two new unit tests fail without the fix, and the screenshots and CI log are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-desktop-linux-manager__368-r2/README.md

![Released 4.3.26: test-vm-b is highlighted while the details pane shows test-vm-a](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/01-before-rapid-click-mismatch.png)

![With the change: test-vm-b is highlighted and the details pane shows test-vm-b](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/03-after-rapid-click-synced.png)

</details>

<details><summary>Unit tests and CI</summary>

```
# fix commit alone, then with the test commit (run-tests.sh)
================ 446 passed, 1 skipped, 357 warnings in 48.80s =================
================ 448 passed, 1 skipped, 357 warnings in 48.34s =================
# the two new tests on the code of main, on the branch, with the fix commit reverted
================= 2 failed, 447 deselected, 1 warning in 0.40s =================
================= 2 passed, 447 deselected, 1 warning in 0.38s =================
================= 2 failed, 447 deselected, 1 warning in 0.40s =================
```

</details>

Fixes QubesOS/qubes-issues#10117

Written with AI assistance: a user reported the bug, AI models wrote the patch, the tests and this text, ran all tests and reviewed the code, with nothing checked by hand.
