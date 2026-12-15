# Plan: QubesOS/qubes-core-admin#1023 (no limit on the entries of qubes.FeaturesRequest)

## Problem

`qubes_features_request()` (`qubes/api/misc.py:42`) reads every key under `/features-request/` with
one synchronous QubesDB call each, inside the qubesd event loop, and `supported_rpc()` stores every
`supported-rpc.*=1` key as a feature of the caller. The default policy lets every qube call
`qubes.FeaturesRequest`, so a qube that first writes 20,000 keys blocks qubesd for about 24 s with
one call and adds about 1.3 MB to `qubes.xml` (shown on Qubes OS 4.3.2). Templates send 70 to 83
keys.

The open PR is one commit: 7 non-test lines (a module constant `MAX_FEATURES_REQUEST = 1024` and one
`self.enforce(len(keys) <= MAX_FEATURES_REQUEST, reason=...)` right after `untrusted_qdb.list()`)
and 26 test lines in two tests (`test_004_features_request_too_many`,
`test_005_features_request_max`). No review yet. The commit message has no trailer, a 57-character
subject and a 10-line body.

## Options

A. Keep the commit as it is and push nothing.
B. Keep the code, drop `test_005_features_request_max` (1024 keys are accepted), and replace the
   commit. `test_004` is the test that fails without the fix; small requests are already covered by
   `test_000` to `test_003`.
C. Another design: read the subtree with one `multiread()` call, or cap inside `supported_rpc()`.

## Trade-offs

- The handler is where the qube's key list enters qubesd, and it already uses `self.enforce()` with
  a reason for the value check. One check before any value is read bounds both the reads and what
  the extensions store. C's `multiread()` removes the per-key round trips but not the stored
  features, and a cap in `supported_rpc()` leaves the reads.
- `test_005` guards the boundary on the allowed side. It is 10 lines and reads 1024 mock values; it
  shows no behaviour the commit message names.
- A needs no push and no CI run. B changes only the test file and costs one force-push.

## Maintainers' preference (evidence)

- A unit test that fails without the fix: "write such test first, to see the failure and only then
  fix it" (marmarek, https://github.com/QubesOS/qubes-core-admin/pull/859). The repository's API
  tests add one test per case (`test_002_features_request_invalid1`,
  `test_003_features_request_invalid2`).
- `enforce()` with a reason is the handler's own idiom (`qubes/api/misc.py:71-74`).

## Choice

Open between A and B; the shape review decides. My own view: I would not have written `test_005`,
but it does no harm, and A spares maintainers a push that changes no shipped code.

## Outcome of round 1 and choice (14 Dec, 15:50 UTC)

Three valid critiques (GPT 6.3, Gemini 4 Neon, Opus 5.5), six blocking points, all answered in
round-1/RESPONSES.md.

Choice: keep the production change and both tests. The claim above that `test_005` shows no
behaviour was wrong: it is the only test that fails when `<=` becomes `<`. "Push nothing" is not
possible: the 12 Dec commit was written by Gemini 4 Carbon (RESUBMIT-ATTRIB), and a Gemini model
doesn't write what we submit. The new commit keeps the seven production lines byte for byte and has
tests and a message written by Claude Fable 5.2.
## Outcome of round 2 (14 Dec, 19:39 UTC)

Three valid critiques (GPT 6.3, Gemini 4 Neon, Opus 5.5), five blocking points, all answered in
round-2/RESPONSES.md. The whole commit is written again on the base by Claude Fable 5.2 (constant
`MAX_REQUESTED_FEATURES`, a one-line comment, the same `enforce()` check, both tests, a new
message). Tree 0fb89e09; 33 insertions, as on the PR head. The PR is revised because the user asked
to apply the 14 Dec rules to all existing submissions; its kind stays `bug`.
