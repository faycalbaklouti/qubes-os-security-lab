Before starting a disposable with auto_cleanup, qubesd waits for the GUI qube to update its menus. This includes disposables created by `qvm-run --dispvm` and @dispvm qrexec calls. A second update follows when the disposable inherits `menu-items` from its template. Preloaded disposables get both updates too. qvm-appmenus creates no menus or icons for these disposables.

`update_appmenus()` now uses the same check as qvm-appmenus to skip these calls for all handlers. When the GUI qube is off, these disposables no longer enter `menu-update-pending-for`. Menu removal is unchanged, because it also deletes what `qvm-sync-appmenus` stored.

`qvm-appmenus --update` used to copy the template's `default-menu-items` into `menu-items` when the disposable had none. `menu-items` now stays empty. Neither case produces menus.

<details><summary><strong>Testing and verification</strong></summary>

In the qubesos-ci image, pylint and all 23 unit tests pass. Reverting the fix fails the new test. On a Qubes OS 4.3.2 machine with dom0 as the GUI qube, I installed packages built from main, then this PR, then main again. Menus for named disposables, app qubes and template clones were created, re-coloured and removed the same way in every round. I claim no speed-up: with dom0 as the GUI qube, the runs were too few and the times too close to show a difference. I didn't test a separate GUI qube or release4.3. Proof, with full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/56781a775c8319190b30d95b70f4d8878af8d86f/proofs/QubesOS__qubes-desktop-linux-common__83-revision/README.md

</details>

<details><summary>Menu updates and removals in the qubesd journal</summary>

| case | main | this PR | main again |
|---|---|---|---|
| disposable, `qvm-run -p --dispvm=<dvm> -- hostname` | 2 updates + 1 removal | 0 + 1 | 2 + 1 |
| preloaded disposable, used by `qvm-run --dispvm` | 2 + 2 | 0 + 2 | 2 + 2 |
| named disposable: create, start, stop, remove | 2 + 1 | 2 + 1 | 2 + 1 |

</details>

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the CI job and the Qubes OS tests on a bare-metal test machine, with nothing checked by hand.
