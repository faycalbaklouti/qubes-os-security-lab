# QubesOS/qubes-core-admin#1019: decision

Decision: **keep the code (the earlier rework's tree), split into the fix and a tests commit, new title** (kind `pr-revision`). Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4) on 16 Dec 2026.

## The PR today

Head 4ab58507, one commit (+21 -2): the two production lines by Claude Opus 5.5 (session FW44, attribution.json), a test named `test_580a_*`, a long message with a bullet list. The only comment by a person is ben-grande's CI command `PipelineRetryFailed`.

## The code

The held rework of lane RESUBMIT-CODE-core-admin-w2c (commit 52972c6b, tree 47280d1d) keeps `qubes/api/admin.py` byte for byte (sha256 6de92912, the file the 12 Dec live run installed) and has the firewall test renumbered and the message rewritten by Claude Fable 5.2 (that lane's transcripts). Owner: the `@qubes.api.method` declaration; `wants_payload=None` is the contract `admin.vm.feature.Set` and `admin.vm.property.Set` use. This is what I would write.

| Commit | What |
|---|---|
| 7539c660 `Allow empty payload in firewall.Set and notes.Set` | `qubes/api/admin.py` |
| b89a29e0 `tests: set an empty firewall rule list and empty notes` | `qubes/tests/api_admin.py` (needs the fix) |

Tree 47280d1d9b50bb7daa09331e68da5c96b7bbaebe. `git diff --shortstat`: PR head and this branch both 2 files changed, 21 insertions(+), 2 deletions(-).

Main moved since the base only in `qubes/tests/api_admin.py` (56b3b941); `qubes/api` is unchanged, the branch merges cleanly, and the new tests pass on the merge with main fb2b66d8.

## Kind, title, reply

`[bug:mid]` kept. New title (D6 check 11, the fix subject): `Allow empty payload in firewall.Set and notes.Set [bug:mid]`. No reply: nobody asked.
