1. Starting an unnamed disposable makes qubesd wait for menu updates that produce no menus or icons. The change skips those updates for disposables with `auto_cleanup` set, while keeping menu removal intact.

2. Users starting unnamed disposables wait for up to three unnecessary menu updates, depending on whether the disposable is preloaded. The text doesn't say how much time this costs.

3. `update_appmenus()` returns immediately for these disposables. It also skips queuing updates when the GUI qube is off. Disposables without `menu-items` no longer inherit the template's `default-menu-items` through `--update`.

4. `qvm-appmenus` already excludes these disposables from menu and icon creation. Using the same check in one place covers all five handlers.

5. I'd check that named disposables still get menu updates, that removal still cleans up synced files, and whether anything relies on the inherited `menu-items` value. I'd also want to see the effect on startup time.

6. “One shared check replaces five handler guards.”

   “This merges cleanly with #81.”

   “Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the CI job and the Qubes OS tests on a bare-metal test machine, with nothing checked by hand.”

7. Yes. I'd look for before-and-after startup times and confirmation that the tests covered preloaded and named disposables, menu removal, and the GUI qube being off.
