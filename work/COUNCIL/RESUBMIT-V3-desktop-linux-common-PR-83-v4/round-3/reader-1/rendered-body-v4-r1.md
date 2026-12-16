Before starting a disposable with auto_cleanup, qubesd waits for the GUI qube to update its menus. This includes disposables created by `qvm-run --dispvm` and @dispvm qrexec calls. A second update follows when the disposable inherits `menu-items` from its template. Preloaded disposables get both updates too. qvm-appmenus creates no menus or icons for these disposables.

`update_appmenus()` now uses the same check as qvm-appmenus to skip these calls for all handlers. When the GUI qube is off, these disposables no longer enter `menu-update-pending-for`. Menu removal is unchanged, because it also deletes what `qvm-sync-appmenus` stored. 

 `qvm-appmenus --update` used to copy the template's `default-menu-items` into `menu-items` when the disposable had none. `menu-items` now stays empty. Neither case produces menus.

[collapsed: Testing and verification]

[collapsed: Menu updates and removals in the qubesd journal]

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the CI job and the Qubes OS tests on a bare-metal test machine, with nothing checked by hand.
