# Responses, round 2 (patch), QubesOS/qubes-core-admin#1023

Author: anthropic/claude-fable-5-2. Critics with a valid answer: openai/gpt-6.3-astra (G),
ai-gateway/gemini/gemini-4-neon (N), anthropic/claude-opus-5-5 (O). Five blocking points: who wrote
the production lines (G1, N1, O1), the decision to revise this PR at all (G2), and the commit
message (N2).

After the round: the commit is written again on the base d6f47cb4 by Claude Fable 5.2: the hunk in
`qubes/api/misc.py`, both tests and the message. New commit c703b667, tree 0fb89e09 (round-2 tree
6bdfc50f, PR head tree 5dfb965d). `git diff --shortstat d6f47cb4`: PR head 33 insertions, round-2
tree 33, now 33 (7 in `misc.py`, 26 in the tests).

## Blocking

G1, N1, O1. The production lines were still the 12 Dec commit's, written by Gemini 4 Carbon: fixed.
The branch was reset to the base and the change written again from the plan: constant
`MAX_REQUESTED_FEATURES` (the name says what is counted, N6), a one-line comment, and
`self.enforce(len(keys) <= MAX_REQUESTED_FEATURES, reason="Too many features requested")` after
`untrusted_qdb.list()`. The two tests are written again as well. The design is the one the plan and
round 1 chose, so the `enforce()` call and the assertion block of the refusal test have the shape
the handler and the neighbouring tests give them; no line is carried over from the old commit. The
shape round counts Anthropic as the family that wrote the code.

N1, second part. Live run on the exact file: the lab run of 18:27 UTC used a package built from the
17:47 UTC tree (81b430f1). The comment above the constant was shortened after that (tree 0fb89e09),
so a package from the final tree is built and run on the lab (patched, then stock restored) before
the item is queued. FACTS.md gives the numbers of that run.

G2. Revising a non-security PR that came from code analysis: answered with the decision on record.
This is not a new submission. The PR is open since 12 Dec; the user's instruction of 14 Dec is to
"apply those new rules to all existing submissions", and this lane's brief lists the PR for it. The
kind stays `bug` (the shown effect is a stall of qubesd and a larger `qubes.xml`: availability
only), and nothing here argues for a security label. Whether the PR stays open is the maintainers'
decision; DECISION.md and the queue item say so.

N2. Commit body: fixed, rewritten. One term for the thing counted ("features", as in the subject,
the constant, the reason and the comment). No function names as subjects: "qubesd reads each
requested feature from QubesDB in its event loop. An extension then saves the supported-rpc.* ones
in qubes.xml." No `@anyvm`: "which the default policy allows from every qube". At most two
identifiers per sentence.

## Non-blocking

G3. The handler owns the count: agreed, unchanged.

G4, N3, O2. Comment above the constant: fixed. One sentence, no semicolon, no noun stack:
"Templates request fewer than 100 features in one call." The measured range is in the commit
message.

G5. Refusing the whole request with `self.enforce()`: agreed, unchanged.

G6. Both boundary tests stay. Arms on c703b667 (`logs/1023-final-arms.txt`): the branch has 23
passed; with the `enforce()` call removed and the constant kept, only
`test_004_features_request_too_many` fails; with `<=` turned into `<`, only
`test_005_features_request_max` fails; with `misc.py` of the base, both fail.

G7, O9, N7. `style-check --kind shape` warns `test-copy` for `qubes/tests/api_misc.py:155-162`.
The sentence for the warning: `test_004` asserts a refusal the way `test_002` and `test_003` do
(the exception, nothing saved, only `list()` called), and a shared helper would mean editing those
two existing tests for a new one.

G8, N4, O6, O7. Numbers in the body: fixed. Present tense, no "In a test". "With 20,000 features,
the call blocks qubesd for 7 seconds or more and adds more than 1 MB to qubes.xml": 7.36 s is the
shortest stall measured (bare metal, 12 Dec; 15 to 24 s in the nested lab), and the file grew by
1.19 to 1.31 MB in the runs. "Fedora, Debian and Whonix templates request 70 to 83" names the four
templates that were counted. The body has 8 lines.

G9. One commit, no issue line (no qubes-issues ticket exists): agreed.

G10, O8. Limits for the PR text: accepted for FACTS.md. The check bounds the values read and
stored per request, not the initial listing. A request with exactly 1024 features still takes
about one second (0.93 s today, 1.48 s on 12 Dec), and a qube can repeat it.

N5. `test_005` should also assert the event and its dict: rejected. `self.app.save()` is the
handler's last statement, so `app.mock_calls == [mock.call.save()]` shows the request ran to the
end; what the event carries is the subject of `test_000`. The mutation run shows that `test_005`
fails when the boundary moves.

N6. Name of the constant: fixed, `MAX_REQUESTED_FEATURES`.

N7. Lint on the new commit: black 26.12.0 passes; pylint 4.2.0 exits 2 with five `import-error`
lines for `sphinx` in `qubes/dochelpers.py`, on the base and on the branch; mypy 1.16.0, run
without `--install-types --non-interactive` (no network in the container), reports no issues in 63
source files (`logs/ci2-new-1023.log`).

O3. "entries" in the subject and "keys" in the body: fixed, see N2.

O4, O5. Identifier counts: fixed, see N2.
