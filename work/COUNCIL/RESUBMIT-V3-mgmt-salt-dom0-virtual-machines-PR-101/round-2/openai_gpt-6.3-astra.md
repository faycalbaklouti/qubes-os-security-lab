BLOCKING: none

NON-BLOCKING:
- The smallest fix is to quote the password hash in both pillars so YAML treats locked passwords and `*` as strings. The diff does only that. | Keep both hunks.
- `pillar/qvm/sys-gui-gpu.sls:21` and `pillar/qvm/sys-gui-vnc.sls:21` own the YAML output independently. Both already read the shadow field at line 8 and handle an empty field at lines 11–13. | Neither hunk duplicates a calculation or adds filtering or scheduling.
- I searched the repository for `password_hash`, `password-hash`, `getent shadow`, YAML filters, macros and fixtures. `qvm/sys-gui-template.sls:75` already quotes `!!`. Neither `gui_common` nor `load` emits this pillar value. | Keep the existing scalar quoting idiom.
- Neither hunk can be removed without leaving one pillar broken. The repository has no unit test fixtures, and the patch adds no branches or tests. | Nothing to delete. No guard-only tests.
- No operators, defaults, existing tests or unrelated public behavior change. However, `DECISION.md` incorrectly says both pillars target dom0 only. `pillar/qvm/sys-gui-gpu.top:8-9` also targets `sys-gui-gpu`. | Drop that generalization from the supporting rationale. The quoting fix stands independently.

CHOICE: n/a

VERDICT: ship
