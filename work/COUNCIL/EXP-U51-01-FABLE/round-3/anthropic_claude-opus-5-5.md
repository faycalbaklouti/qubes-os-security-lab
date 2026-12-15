1. The smallest fix: when pillar doesn't select `ro` or `rwx`, remove this qube's three entries from that include file, and keep appending them for the value pillar does select. The diff does only that. It turns the two `{% if %}` append blocks into one loop over `['ro', 'rwx']`. The selected value takes the existing `file.append`. The other value gets a `file.replace` under the same state ID. The change is +15 -15 in one file, with no new state IDs, files or pillar keys. Option A would add about 11 lines and leave existing lines alone. But it would read the pillar a third time and repeat the grant lines, so the loop is not the larger change in practice.

2. The state is owned by the `gui_common(vmname)` macro in `qvm/template-gui.jinja`. Its input is pillar `qvm:<vmname>:admin-global-permissions`. In the patched file, the permission is decided at one place: `{% if salt['pillar.get'](...) == permissions %}` inside the loop (patched line ~66, diff hunk `@@ -60,26 +60,26`). It is written once in the source and evaluated once per loop pass. The grant text exists once (the `file.append` `text:` block). The regular expression of that same text exists once (the `pattern:` line). The pattern is the grant text in another form, which is unavoidable because Salt has no state that removes an exact multi-line block. `vmname_re` is computed once, above the loop. Nothing else in the repository writes `admin-global-*`. I checked with grep on main e0836d5: the only hits are `qvm/template-gui.jinja:64-78`, the three pillar files, and a comment in `qvm/sys-audio.sls:39`. The callers are `qvm/sys-gui.sls:67`, `qvm/sys-gui-gpu.sls:84` and `qvm/sys-gui-vnc.sls:52`, each calling `gui_common(defaults.name)`, so one change covers all three.

3. Existing pieces the patch reuses:
   - **`file.replace`** is used in `qvm/usb-keyboard.sls:38,45` (marmarek, 8522468).
   - **A loop over a literal list** is used in `qvm/sys-gui-vm.sls:10`.
   - **A state body that switches with `{% if %}`/`{% else %}` on pillar** is used in `qvm/hide-usb-from-dom0.sls:18-26`.
   - **Dropping policy lines when a pillar key is unset** already happens in the same macro (`dummy-modules`, lines 30-35).
   - **`regex_escape`** is a filter built into Salt's Jinja.

   Nothing in the repository already removes policy lines. There is no test suite or fixture (the guide says "Fixtures: none", and CI only builds). I searched the main checkout for `file.replace`, `file.line`, `regex_escape`, `{% for`, `admin-global` and `backup:`.

4. I would delete nothing.
   - **Header comment, second line** ("entries for a value that pillar doesn't set are removed"): it is the only place that says why the `else` branch exists.
   - **`# no .bak copy` comment:** it states the reason for a `False`. marmarta asks for that on desktop-linux-menu#71, and `policy.include.List` lists every file in `include/`.
   - **`regex_escape`:** it is needed. `load()` lets `qvm:sys-gui:name` rename the qube (`pillar-rename.log`), and step 12 shows a dotted name removing only its own lines.
   - **`$\n?`:** it is needed to remove the whole line, newline included.
   - **`ignore_if_missing`/`onlyif`:** correctly left out. The include file is shipped by core-dom0, and without it the policy doesn't load.
   - **Tests:** the shipped tree has none, so none exercises a guard. The lab script's checks 1-12 test behaviour (live qrexec calls, policy decisions, file contents), not guards.

5. Changes beyond the bug:
   - **(a)** An existing setup now loses its global entries when the state runs with the key unset, the pillar top disabled, or another value. Before, nothing changed in those cases. A user with `rwx` who applies `qvm.sys-gui` without enabling the pillar loses global write until the next run with the pillar. That is the safe direction, it matches marmarek on qubes-issues#11323 ("you can disable `admin-global-permissions`"), and the commit body says it.
   - **(b)** Lines in exactly the form the formula writes are removed even if a person wrote them.
   - **(c)** Going from `ro` to `rwx` now removes the `ro` entries. That doesn't change any decision, because `admin-global-ro` includes `admin-global-rwx` (step 10).
   - **(d)** A `test=True` run now shows a `file.replace` diff for the value that isn't selected.

   Defaults, pillar files, state IDs, file owner and mode (step 5, `root:qubes 664`) and the `admin-local-rwx` entries don't change. The three callers render the same states (check 11). No existing tests are touched.

BLOCKING: none

NON-BLOCKING:
- Commit body, last sentence ("Setups that already lowered the permission need the state applied once more.") | Add "with its pillar enabled", the wording accepted in round 1 (RESPONSES, GPT 8). Applied without the pillar, the state also removes the `ro` entries, so a user who lowered to `ro` would lose read calls such as `admin.property.Get` (step 4 shows exit 126).
- When sys-gui is also the audio qube, `qvm/sys-audio.sls:37-39` assumes sys-gui has global `rwx` | Leave the code alone. The patch only makes a lowered setup match a fresh `ro` setup, which main already produces. Keep "sound not tested" in the PR's untested scope, as planned.

CHOICE: n/a

VERDICT: ship
