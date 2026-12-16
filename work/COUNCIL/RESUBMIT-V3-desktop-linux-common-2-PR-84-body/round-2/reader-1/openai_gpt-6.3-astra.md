1. Updating one qube's application menu can overwrite another qube's icons. The fix makes icon creation follow the same filename restriction as menu creation.

2. Users can see another qube's Firefox icon tinted with the wrong label colour if dom0 or a management qube sets a `menu-items` entry containing a path outside the qube's icons directory.

3. `appicons_create()` skips entries containing `/`.

4. `appmenus_create()` already matches desktop files by base name, so there's no reason to accept paths when creating their icons.

5. I'd check that the regression test leaves the other qube's icon untouched and that valid entries in the same list still get correctly tinted icons.

6. “Written with AI assistance: an AI agent found the bug, wrote the patch, the test and this text, and ran all tests, with no manual check.”

7. Yes. I'd want to see the before and after results on a live Qubes system, especially whether normal icon updates still work.
