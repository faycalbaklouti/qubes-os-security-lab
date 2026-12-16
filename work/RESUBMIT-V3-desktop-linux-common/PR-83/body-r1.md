When an unnamed disposable is created, for example by `qvm-run --dispvm`, qubesd asks the GUI qube to update its menus. The disposable starts only after that call returns. A second update follows when it gets `menu-items` from its disposable template, and a preloaded disposable gets another when it is used. None of these updates does anything, because qvm-appmenus creates no menus or icons for a disposable with auto_cleanup set.

`update_appmenus()` now returns at once for such a disposable, using the same check as qvm-appmenus. So every handler that ends there stops asking. While the GUI qube is off, these disposables are also no longer added to `menu-update-pending-for`. Removing menus is unchanged, because it also deletes what `qvm-sync-appmenus` stored for the disposable. Named disposables and all other qubes are handled as before.

There is one side effect. `--update` also copied the template's `default-menu-items` into a disposable that had no `menu-items`. Such a disposable now keeps an empty `menu-items`, though it gets no menus either way.

Compared with the previous version, this is one check instead of the same guard in five handlers. It now merges cleanly with #81.

<details><summary><strong>Testing and verification</strong></summary>

I ran the repository's CI job in the qubesos-ci image. It passed 22 tests on main and 23 with this PR, and the new test fails when the fix is reverted. On a Qubes OS 4.3.2 machine with dom0 as the GUI qube, I installed packages built from main and from this branch in turn. An unnamed disposable got 2 menu updates on main and none with this PR, and a named disposable got 2 in both. Menus for named disposables, app qubes and template clones worked the same in both, and so did icon colours after a label change. I found no measurable time difference with dom0 as the GUI qube, and I didn't test a separate GUI qube or release4.3. Proof: PROOF_URL

</details>

<details><summary>Menu updates and removals per case (qubesd journal)</summary>

| case | main | this PR |
|---|---|---|
| unnamed disposable, `qvm-run -p --dispvm` | 2 updates, 1 removal | 0 updates, 1 removal |
| preloaded disposable, used by `qvm-run --dispvm` | 3 updates, 2 removals | 0 updates, 2 removals |
| named disposable: create, start, stop, remove | 2 updates, 1 removal | 2 updates, 1 removal |

</details>

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the CI job and the Qubes OS tests on a bare-metal test machine, with nothing checked by hand.
