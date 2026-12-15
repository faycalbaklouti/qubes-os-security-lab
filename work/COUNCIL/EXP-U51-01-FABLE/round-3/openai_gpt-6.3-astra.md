BLOCKING: none

NON-BLOCKING:
- The smallest fix is to remove the interface qube's exact entries from each global include that pillar no longer selects. | The single hunk does only that, consolidating the two existing grant blocks.
- `gui_common` owns the state (`qvm/template-gui.jinja:9`). Lines 65–68 escape the name and select the operation, 69–74 grant access, and 76–81 remove it. | Keep both branches. The pillar lookup occurs once in the source but runs twice, once per permission, as on main. Lines 70 and 77 name the same file in mutually exclusive states.
- I searched both templates, the repository guide and the supplied source excerpts for `gui_common`, `admin-global`, `file.append`, `file.replace` and `regex_escape`. | Reuse the existing macro and Salt operations. `qvm/usb-keyboard.sls:37–49` already uses `file.replace`. The repository has no unit test fixture or shared revocation helper identified in the supplied evidence.
- No hunk, branch or test warrants deletion. The dotted-name check demonstrates why escaping matters (`run-fix-4.4.0.log:1202–1207`). The backup setting prevents an extra file appearing in the policy editor. | No tests ship in the diff. The external check at `gui-permissions-test.sh:218–232` compares rendered states across callers, not effective permissions. It passes on main too. The live calls establish the behaviour.
- Both global state IDs now render even when neither permission is selected. An unset key, disabled pillar top or unknown value removes both sets of matching entries, including identical handwritten lines. | Keep this documented consequence. The comparison operator, shipped default, local permissions and existing tests are unchanged. The [maintainer's explanation of limited access](https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918) supports removing global grants when disabled.
- `shape-check.txt` reports zero changed production lines despite the patch's 15 additions and 15 deletions. | Use the actual diff count. The supplied RPM and template hashes match tree `af8ca7f581a7fdd41994033969cd7b267706592d`. Both fixed builds passed all 15 checks; main, reverted and stock each failed 11.

CHOICE: n/a

VERDICT: ship
