When creating an unnamed disposable, qubesd waits for the GUI qube to update its menus before starting it. Copying `menu-items` from the disposable template triggers a second update. Using a preloaded disposable triggers a third. `qvm-appmenus` creates no menus or icons for disposables with `auto_cleanup` set.

`update_appmenus()` now returns at once for such a disposable, using the same check as qvm-appmenus.  When the GUI qube is off, qubesd no longer adds them to `menu-update-pending-for`. Menu removal still deletes what `qvm-sync-appmenus` stored for the disposable. 

 `--update` also copied the template's `default-menu-items` into a disposable that had no `menu-items`. Its `menu-items` now stays empty.

One shared check replaces five handler guards. This merges cleanly with #81.

[collapsed: Testing and verification]

[collapsed: Menu updates and removals per case (qubesd journal)]

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the CI job and the Qubes OS tests on a bare-metal test machine, with nothing checked by hand.
