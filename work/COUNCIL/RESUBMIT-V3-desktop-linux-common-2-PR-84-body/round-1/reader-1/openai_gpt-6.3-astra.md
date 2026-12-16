1. `qvm-appmenus --update` can overwrite another qube’s application icon when a `menu-items` entry contains a path. The patch makes icon creation follow the same filename restriction as menu creation.

2. A user can see another qube’s Firefox icon tinted with the wrong qube’s label colour. Only dom0 or a management qube can set the offending feature.

3. `appicons_create()` skips entries containing `/`.

4. `appmenus_create()` already matches desktop files by base name, so there’s no reason for icon creation to accept paths.

5. I’d check that the offending entry leaves the other qube’s icon untouched, that valid entries in the same list still work, and that no supported configuration relies on paths in `menu-items`.

6. “Written with AI assistance: an AI agent found the bug, wrote the patch, the test and this text, and ran all tests, with no manual check.”

7. Yes. I’d want to see the before and after results for the other qube’s icon and confirm that ordinary icon updates still work.
