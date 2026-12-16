BLOCKING: none

NON-BLOCKING:
- Smallest fix | Reject extracted symlinks and incomplete directory walks before either truncation or import. The diff does this once, with a broader file-type allow-list.
- State ownership | `extract_rpm()` owns the extracted tree. `qubesadmin/tools/qvm_template.py:864-866` records traversal errors, `:867-874` checks each entry, and `:875-878` rejects incomplete traversal. No duplicate validation or scheduling.
- Existing helpers | Searched `qubesadmin` for `walk`, `lstat`, `S_ISDIR`, `S_ISREG`, `islink` and path validators. No equivalent helper exists. `qvm_template_postprocess.py:95` checks the installer-created RPM link, which serves a different purpose. The test reuses `QubesTestCase` and the adjacent extraction fixtures.
- Deletions and tests | Keep all three cases at `qubesadmin/tests/tools/qvm_template.py:345-374`. They check acceptance and whether truncation runs, not merely a guard. The recorded runs distinguish the previous PR's directory-mode failure and a regression rejecting regular files. All three extraction tests passed independently as an unprivileged user.
- Scope | The allow-list also rejects special files and directories that cannot be listed, consistent with the stated package format. The installer-created link at `qubesadmin/tools/qvm_template.py:892-893` remains valid. No existing operators, defaults, CLI options or tests change.

CHOICE: n/a

VERDICT: ship
