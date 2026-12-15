# QubesOS/qubes-core-admin#1019: decision

Decision: **keep the code, replace the commit.** The two production lines stay as they are on the
PR. The firewall test and the commit message are written again. One force-push.

Read on 14 Dec 2026 (13:52 and 20:02 UTC): head 4ab58507 on base d6f47cb4, one commit, `2 files
changed, 21 insertions(+), 2 deletions(-)`. No review, no inline comment. The only comment by a
person is ben-grande's CI command `PipelineRetryFailed` (12 Dec 17:04 UTC). The PR fixes
QubesOS/qubes-issues#11400 (ours). The bug is on main only: release4.3 has no `wants_payload` check.
Main a9419362 (14 Dec) still has it, and the branch merges cleanly there.

## Why the code stays

- Owner of the state: the `@qubes.api.method` declaration of each handler. `wants_payload` alone
  decides whether `b""` reaches the handler (`qubes/api/__init__.py:289-296`). The PR changes the two
  declarations from `True` to `None` and nothing else: 2 non-test lines. This is what I would write.
- No second place: both handlers already treat `b""` as an empty rule list and as empty notes, as on
  4.3.
- Sibling handlers: `admin.vm.feature.Set`, `admin.vm.property.Set` and `admin.property.Set` use
  `wants_payload=None` for values that may be empty.
- The other `wants_payload=True` methods (12 in `qubes/api/admin.py`, `qubes.NotifyUpdates`,
  `internal.vm.volume.ImportEnd`) take values that are never empty, so there is no wider fix.
- `qubes/api/admin.py` in the revised tree has the sha256 of the file the 12 Dec live run installed
  (6de92912...bc95), so that run covers what ships.

## What changed, and why

- Test name and content: `test_580a_firewall_set_empty` becomes `test_587_firewall_set_empty` after
  `test_586` (the guide: "the next free number beside related tests"). It asserts the return value
  as `test_321_feature_set_empty` does, and no longer sets the rule the fixture starts with. The
  empty-notes case in `test_notes_set` is unchanged.
- Commit message: the old one had a 64-character subject and a 17-line body with a bullet list.
  The new one says what fails for the user first, in 8 lines, and names the commit that introduced
  the regression the way Marek's 9fa3b63e does.

## Size

`git diff --shortstat d6f47cb4`: before `2 files changed, 21 insertions(+), 2 deletions(-)`, after
the same numbers (tree 03e4a2f3 before, 47280d1d after).

## Council

Plan round, two patch rounds and the shape round: see RESPONSES.md of each round and SUMMARY.md of
the lane.
