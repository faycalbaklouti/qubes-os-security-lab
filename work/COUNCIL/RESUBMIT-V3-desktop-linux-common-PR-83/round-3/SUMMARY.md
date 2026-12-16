# Council RESUBMIT-V3-desktop-linux-common-PR-83, round 3 (prose, QubesOS/qubes-desktop-linux-common), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 39 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-common-PR-83/round-3/cut-body-r1.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When an unnamed disposable is created, for example by `qvm-run --dispvm`, qubesd asks the GUI qube to update its menus. The disposable starts only after that call returns." WITH "When creating an unnamed disposable, qubesd waits for the GUI qube to update its menus before starting it."
- REPLACE "A second update follows when it gets `menu-items` from its disposable template, and a preloaded disposable gets another when it is used." WITH "Copying `menu-items` from the disposable template triggers a second update. Using a preloaded disposable triggers a third."
- REPLACE "None of these updates does anything, because qvm-appmenus creates no menus or icons for a disposable with auto_cleanup set." WITH "`qvm-appmenus` creates no menus or icons for disposables with `auto_cleanup` set."
- DELETE "So every handler that ends there stops asking."
- REPLACE "While the GUI qube is off, these disposables are also no longer added to `menu-update-pending-for`." WITH "When the GUI qube is off, qubesd no longer adds them to `menu-update-pending-for`."
- REPLACE "Removing menus is unchanged, because it also deletes what `qvm-sync-appmenus` stored for the disposable." WITH "Menu removal still deletes what `qvm-sync-appmenus` stored for the disposable."
- DELETE "Named disposables and all other qubes are handled as before."
- DELETE "There is one side effect."
- REPLACE "Such a disposable now keeps an empty `menu-items`, though it gets no menus either way." WITH "Its `menu-items` now stays empty."
- REPLACE "Compared with the previous version, this is one check instead of the same guard in five handlers. It now merges cleanly with #81." WITH "One shared check replaces five handler guards. This merges cleanly with #81."
- REPLACE "I ran the repository's CI job in the qubesos-ci image. It passed 22 tests on main and 23 with this PR, and the new test fails when the fix is reverted." WITH "The repository's CI job in the qubesos-ci image passed 22 tests on main and 23 with this PR. Reverting the fix makes the new test fail."
- REPLACE "An unnamed disposable got 2 menu updates on main and none with this PR, and a named disposable got 2 in both." WITH "Menu updates fell from 2 to 0 for an unnamed disposable and stayed at 2 for a named one."
- REPLACE "I found no measurable time difference with dom0 as the GUI qube, and I didn't test a separate GUI qube or release4.3." WITH "I found no measurable time difference. I didn't test a separate GUI qube or release4.3."

### Reader

1. Starting an unnamed disposable makes qubesd wait for menu updates that produce no menus or icons. The change skips those updates for disposables with `auto_cleanup` set, while keeping menu removal intact.

2. Users starting unnamed disposables wait for up to three unnecessary menu updates, depending on whether the disposable is preloaded. The text doesn't say how much time this costs.

3. `update_appmenus()` returns immediately for these disposables. It also skips queuing updates when the GUI qube is off. Disposables without `menu-items` no longer inherit the template's `default-menu-items` through `--update`.

4. `qvm-appmenus` already excludes these disposables from menu and icon creation. Using the same check in one place covers all five handlers.

5. I'd check that named disposables still get menu updates, that removal still cleans up synced files, and whether anything relies on the inherited `menu-items` value. I'd also want to see the effect on startup time.

6. “One shared check replaces five handler guards.”

   “This merges cleanly with #81.”

   “Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the CI job and the Qubes OS tests on a bare-metal test machine, with nothing checked by hand.”

7. Yes. I'd look for before-and-after startup times and confirmation that the tests covered preloaded and named disposables, menu removal, and the GUI qube being off.
