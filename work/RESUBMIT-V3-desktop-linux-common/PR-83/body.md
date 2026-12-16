When creating an unnamed disposable, qubesd waits for the GUI qube to update its menus before starting it. Copying `menu-items` from the disposable template triggers a second update. Using a preloaded disposable triggers a third. None of these updates does anything: `qvm-appmenus` creates no menus or icons for disposables with `auto_cleanup` set.

`update_appmenus()` now returns at once for such a disposable, using the same check as qvm-appmenus. When the GUI qube is off, qubesd no longer adds them to `menu-update-pending-for`. Menu removal still deletes what `qvm-sync-appmenus` stored for the disposable. Named disposables and all other qubes are handled as before.

`--update` also copied the template's `default-menu-items` into a disposable that had no `menu-items`. Its `menu-items` now stays empty.

One shared check replaces five handler guards. This merges cleanly with #81.

<details><summary><strong>Testing and verification</strong></summary>

The repository's CI job in the qubesos-ci image passed 22 tests on main and 23 with this PR. Reverting the fix makes the new test fail. On a Qubes OS 4.3.2 machine with dom0 as the GUI qube, I installed packages built from main and from this branch in turn. Menu updates fell from 2 to 0 for an unnamed disposable and stayed at 2 for a named one. Menus for named disposables, app qubes and template clones worked the same in both, and so did icon colours after a label change. I found no measurable time difference. I didn't test a separate GUI qube or release4.3. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/09541636e0e51c2ea39bf70662f1fa2673874629/proofs/QubesOS__qubes-desktop-linux-common__83-revision/README.md

</details>

<details><summary>Menu updates and removals per case (qubesd journal)</summary>

| case | main | this PR |
|---|---|---|
| unnamed disposable, `qvm-run -p --dispvm` | 2 updates, 1 removal | 0 updates, 1 removal |
| preloaded disposable, used by `qvm-run --dispvm` | 3 updates, 2 removals | 0 updates, 2 removals |
| named disposable: create, start, stop, remove | 2 updates, 1 removal | 2 updates, 1 removal |

</details>

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the CI job and the Qubes OS tests on a bare-metal test machine, with nothing checked by hand.
