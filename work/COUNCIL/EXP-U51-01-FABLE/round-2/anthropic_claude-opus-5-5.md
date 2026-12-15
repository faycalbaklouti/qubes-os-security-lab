BLOCKING: none

NON-BLOCKING:
- Commit body, paragraph 2: "Make both states follow pillar". "Both states" has no referent, because paragraph 1 names only one state ("The state for an interface qube"). This fails W7 and T2. | Change to "Make the 'ro' and 'rwx' states follow pillar: append the entries for the value pillar sets and remove them from the other file."
- Commit body, paragraph 2: "Only lines in the exact form written here are removed." "Here" could mean this commit or this state (W7). The sentence also hides the consequence PLAN.md promised the body would state: an identical line someone added by hand also goes (T7). | Change to "Only lines in the exact form this state writes are removed, whoever added them; other lines stay."
- Commit body, sentence 2: "After admin-global-permissions is changed from 'rwx' to 'ro' or removed from pillar, the state run succeeds and the 'rwx' entries stay." It carries four identifiers (W11). | Optional: "After the pillar value is lowered from 'rwx' to 'ro' or removed, the state run succeeds and the 'rwx' entries stay." The next sentence already names the key's effect, and the diff names the key.
- Hunk at `{% if salt['pillar.get'](...) == permissions %}`: the lookup is written once but runs on both loop passes, and the line is the longest in the hunk. | No change. Hoisting it into `{% set %}` would add a line and push the diff past the C3.1 limit of 30. The inline form also matches the file's own idiom: the `dummy-modules` lines repeat `salt['pillar.get']` the same way (template-gui.jinja:30-35, marmarek). A maintainer would keep it as written.

The decisions I checked and accepted, with their evidence:

| Decision | Why the maintainers would accept it |
|---|---|
| The fix lives in `gui_common` | It is the only writer of these entries and the owning layer (#38, #63). |
| One loop with `file.append` in the matching branch and `file.replace` in the other | Each idea stays in one place (C3.7). It follows two existing idioms: the loop over a literal list (`qvm/sys-gui-vm.sls:10`) and the `{% if %}`/`{% else %}` switch on pillar (`qvm/hide-usb-from-dom0.sls:18-26`). |
| `file.replace` with the whole-line pattern `$\n?` | The repository already uses `file.replace` (marmarek, `8522468`). |
| `backup: False`, with a one-line reason | It keeps the old `allow` lines out of a `.bak` file that the Policy Editor would list. marmarta asks for the reason behind a True/False (desktop-linux-menu#71), and the comment gives it. |
| No `ignore_if_missing` | Without the include file the policy doesn't load at all (`policy-without-include.log`), so a failing state is the correct report. |
| `regex_escape` on the name | Pillar can rename the qube (`pillar-rename.log`), and step 12 tests a name with a dot. |
| No `%post` migration | Matches the caution on #76. |
| No `version` or spec change | Matches the norms file, sections 4 and 8. |
| Testing | Three arms built as RPMs and installed on 4.3.2: main fails 11 checks, the fix fails none, the revert fails 11. The release4.3 cherry-pick also fails none. This meets C4.2 and C4.4. |

Two trade-offs, both on the side the maintainers would pick. Removing the entries when the key is unset or the top is disabled widens behaviour beyond the rwx-to-ro case. Maintainers would accept it: marmarek on qubes-issues#11323 says the pillar decides, and the `dummy-modules` lines already drop policy when their key is unset. Rewriting two working append blocks instead of adding a third block is +15/-15 lines, and avoiding repeated logic is the side reviewers here take.

The subject has 50 characters, a plain imperative with no prefix, in line with the repository's norm (52 of 55 recent subjects). Body lines stay at or under 70 characters. `style_check --kind commit-msg` reports 0 failures and 0 warnings, but its spaCy D0 detectors didn't run, so the D0 points above come from reading the text by hand.

CHOICE: n/a. The patch offers no options. `regex_escape` versus a raw name was settled in favour of escaping, and the pillar-rename evidence supports that.

VERDICT: ready after the non-blocking changes
