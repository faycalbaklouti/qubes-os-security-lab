1. Starting an auto-cleanup disposable makes qubesd wait for two menu updates even though the disposable gets no menus or icons. This change skips those updates while keeping menu removal intact.

2. Users launching disposables through `qvm-run --dispvm` or `@dispvm` qrexec calls wait for unnecessary work in the GUI qube. Preloaded disposables incur the same overhead. The text doesn't say how much time this costs.

3. `update_appmenus()` skips auto-cleanup disposables using the same check as `qvm-appmenus`. It also stops queuing updates when the GUI qube is off. If `menu-items` was empty, it stays empty instead of receiving the template's defaults.

4. Checking in `update_appmenus()` covers all handlers and avoids calling the GUI qube for work that produces no menus. Removal still has to clean up data stored by `qvm-sync-appmenus`.

5. I'd check whether anything else reads `menu-items` and relies on the copied defaults, whether named disposables without `auto_cleanup` still get their menus, and how much startup time the change saves.

6. I'd skim these sentences:
   - “Preloaded disposables get both updates too.”
   - “Neither case produces menus.”
   - “Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the CI job and the Qubes OS tests on a bare-metal test machine, with nothing checked by hand.”

7. Yes. I'd look for before-and-after startup timings and confirmation that normal menu creation and removal still work. The journal can establish that the calls disappeared, but I'd also want to know what users gain.
