# QubesOS/qubes-core-admin#1023: decision

Decision: **rewrite, with the same design.** The 12 Dec commit was written by Gemini 4 Carbon
(attribution record, lane EXP-U7-ver), and a Gemini model doesn't write what we submit. The whole
commit is written again on the base by Claude Fable 5.2. One force-push.

Read on 14 Dec 2026 (13:52 and 20:02 UTC): head 84dc557e on base d6f47cb4, one commit, `2 files
changed, 33 insertions(+)`. No review, no inline comment, no comment by a person (one Codecov
comment). No qubes-issues ticket exists for it. Main a9419362 (14 Dec) has no limit, and the branch
merges cleanly there. release4.3 has the problem too; the commit doesn't apply there as it is.

## The design, which stays

- Owner: `QubesMiscAPI.qubes_features_request` (`qubes/api/misc.py:42`), where the list of features
  a qube requests enters qubesd. One `self.enforce(len(keys) <= MAX_REQUESTED_FEATURES, reason=...)`
  right after `untrusted_qdb.list()`, before any value is read, and the constant (1024) with a
  one-line comment: 7 non-test lines. `enforce()` with a reason is what the handler already uses for
  its value check.
- One check there bounds both effects that were shown: the per-feature QubesDB reads inside the
  event loop, and the `supported-rpc.*` features that an extension sets and qubesd saves.
- Alternatives dropped: one `multiread()` call (removes the round trips but not what is stored), and
  a cap inside `supported_rpc()` (leaves the reads).
- `qubes.NotifyTools` reads five fixed keys and needs no limit.

## What changed, and why

- Every line is new. The constant is `MAX_REQUESTED_FEATURES` (it says what is counted), the comment
  is one sentence, and the reason is "Too many features requested".
- Tests: `test_004_features_request_too_many` and `test_005_features_request_max`, written like
  `test_002` and `test_003` beside them, with `.format()` because the file has no f-strings. With
  the check removed only `test_004` fails; with `<=` turned into `<` only `test_005` does.
- Commit message: one term for the thing counted, the measured figure stated as one test, and who
  sets and who saves the features.

## Kind, and why this PR is revised at all

The shown effect is a stall of qubesd and a larger `qubes.xml`, triggered by any qube: availability
only, so the title tag stays `bug`. It came from code analysis, with no user report. It is revised
because the user asked on 14 Dec to apply the new rules to all existing submissions; no new
submission is made. Whether the PR stays open is the maintainers' decision.

## Size

`git diff --shortstat d6f47cb4`: before `2 files changed, 33 insertions(+)`, after the same numbers
(7 in `misc.py`, 26 in the tests; tree 5dfb965d before, 0fb89e09 after).

## Proof

Run again on 14 Dec on a Qubes OS 4.3.2 lab with a package built from the final tree: stock,
unmodified main, the change, stock again. Folder `proof-for-publish/QubesOS__qubes-core-admin__1023`.

## Council

Plan round, two patch rounds and the shape round: see RESPONSES.md of each round and SUMMARY.md of
the lane.
