Creating a disposable with auto_cleanup asks the GUI qube to update its menus. This includes the disposables that `qvm-run --dispvm` and @dispvm qrexec calls create. qubesd waits for that call before the disposable starts. A second update follows when the disposable gets `menu-items` from its disposable template, and preloaded disposables get these updates too. None of them do anything, because qvm-appmenus creates no menus or icons for such a disposable.

With this change, `update_appmenus()` returns at once for these disposables, using the same check as qvm-appmenus. Every handler that ends there stops asking the GUI qube. While the GUI qube is off, these disposables are no longer added to `menu-update-pending-for`. Menu removal is unchanged, because it also deletes what `qvm-sync-appmenus` stored. Named disposables and other qubes are handled as before.

There is one side effect. `qvm-appmenus --update` used to copy the template's `default-menu-items` into `menu-items` when the disposable had none. Such a disposable now keeps an empty `menu-items`. It gets no menus either way.

<details><summary><strong>Testing and verification</strong></summary>

I ran the CI job (pylint and the unit tests) in the qubesos-ci image. All 23 tests pass, and the new test fails when the fix is reverted. On a Qubes OS 4.3.2 machine with dom0 as the GUI qube, I installed packages built from main, then this PR, then main again. Menus for named disposables, app qubes and template clones were created, re-coloured and removed the same way in every round. I claim no speed-up, because with dom0 as the GUI qube the difference was too small to measure, and I didn't test a separate GUI qube or release4.3. Proof, with full logs: PROOF_URL

</details>

<details><summary>Menu updates and removals in the qubesd journal</summary>

| case | main | this PR | main again |
|---|---|---|---|
| disposable, `qvm-run -p --dispvm=<dvm> -- hostname` | 2 updates + 1 removal | 0 + 1 | 2 + 1 |
| preloaded disposable, used by `qvm-run --dispvm` | 2 + 2 | 0 + 2 | 2 + 2 |
| named disposable: create, start, stop, remove | 2 + 1 | 2 + 1 | 2 + 1 |

</details>

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the CI job and the Qubes OS tests on a bare-metal test machine, with nothing checked by hand.
