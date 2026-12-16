# Council RESUBMIT-V3-desktop-linux-common-PR-83-v4, round 3 (prose, QubesOS/qubes-desktop-linux-common), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-v4-r1.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 41 s |
| reader body-v4-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-v4-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-common-PR-83-v4/round-3/cut-body-v4-r1.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Creating a disposable with auto_cleanup asks the GUI qube to update its menus. This includes the disposables that `qvm-run --dispvm` and @dispvm qrexec calls create. qubesd waits for that call before the disposable starts." WITH "Before starting a disposable with auto_cleanup, qubesd waits for the GUI qube to update its menus. This includes disposables created by `qvm-run --dispvm` and @dispvm qrexec calls."
- REPLACE "A second update follows when the disposable gets `menu-items` from its disposable template, and preloaded disposables get these updates too." WITH "A second update follows when the disposable inherits `menu-items` from its template. Preloaded disposables get both updates too."
- REPLACE "None of them do anything, because qvm-appmenus creates no menus or icons for such a disposable." WITH "qvm-appmenus creates no menus or icons for these disposables."
- REPLACE "With this change, `update_appmenus()` returns at once for these disposables, using the same check as qvm-appmenus. Every handler that ends there stops asking the GUI qube." WITH "`update_appmenus()` now uses the same check as qvm-appmenus to skip these calls for all handlers."
- REPLACE "While the GUI qube is off, these disposables are no longer added to `menu-update-pending-for`." WITH "When the GUI qube is off, these disposables no longer enter `menu-update-pending-for`."
- DELETE "Named disposables and other qubes are handled as before."
- DELETE "There is one side effect."
- REPLACE "Such a disposable now keeps an empty `menu-items`. It gets no menus either way." WITH "`menu-items` now stays empty. Neither case produces menus."
- REPLACE "I ran the CI job (pylint and the unit tests) in the qubesos-ci image. All 23 tests pass, and the new test fails when the fix is reverted." WITH "In the qubesos-ci image, pylint and all 23 unit tests pass. Reverting the fix fails the new test."
- REPLACE "I claim no speed-up, because with dom0 as the GUI qube the difference was too small to measure, and I didn't test a separate GUI qube or release4.3." WITH "I claim no speed-up: the difference with dom0 was too small to measure. I didn't test a separate GUI qube or release4.3."

### Reader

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
