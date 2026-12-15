# Responses, round 1 (plan), QubesOS/qubes-core-admin#1023

Author: anthropic/claude-fable-5-2. Critics with a valid answer: openai/gpt-6.3-astra (G),
ai-gateway/gemini/gemini-4-neon (N), anthropic/claude-opus-5-5 (O).

Choice after the round: keep the production change and both tests. One thing changed since the plan
was written: RESUBMIT-ATTRIB shows that the 12 Dec commit was written by Gemini 4 Carbon (lane
EXP-U7-ver). Under the 14 Dec rule a Gemini model doesn't write what we submit, so "push nothing"
is no longer possible. The new commit 8f2b79ad keeps the seven production lines byte for byte
(sha256 of `qubes/api/misc.py` c7235be3...65c1, equal to the current head) and carries tests and a
commit message written by Claude Fable 5.2. New tree 6bdfc50f (old 5dfb965d), parent d6f47cb4 kept.

## Blocking

N1, O1, O2. Decide A; the claim about `test_005` was wrong: accepted. `test_005` stays. Mutation
runs on the new commit: with `<=` changed to `<`, `test_005_features_request_max` is the only test
that fails (`logs/1023-mutation-b.log`); with the `enforce()` call removed and the constant kept,
`test_004_features_request_too_many` is the only one (`ProtocolError not raised`,
`logs/1023-mutation-a.log`). The decision is made here and not left to the shape round.

N2. Companion issue: accepted, checked. No qubes-issues ticket exists (tracker
`docs/submissions.md`; the judge's note of 12 Dec), so the commit has no `Fixes` line.

N3. Gates: accepted. FACTS.md records: GitLab pipeline success and codecov/patch success on
84dc557e, codecov/project failed at -0.06% as on the sibling PRs of the same base; the branch
applies cleanly on main 54618967; the must-keep-working results and the after-fix numbers of the
12 Dec proof. CI commands are run on the new commit before the patch round ends.

G1. Tests use the module constant, so on the base both fail with `AttributeError`: rejected as a
change, answered with evidence. The two mutation runs above show that each test depends on the
behaviour and not on the name. Tests that follow the constant keep checking "one more than the
limit" if a maintainer tunes the number. No maintainer comment asks for literals here.

## Non-blocking

N4. Sibling entry points and why not policy: accepted for FACTS.md (`qubes.NotifyTools` reads five
fixed keys; `qubes.NotifyUpdates` is bounded by the protocol buffer; restricting the policy to
templates would break `supported-rpc.*` announcements of template-based qubes).

N5. Line reference and "70 to 83": accepted. The new commit message says "Templates send 70 to 83".

N6, G5. release4.3 and kind: accepted for FACTS.md. release4.3 is affected; the commit doesn't
apply there (`enforce()` takes no reason on 4.3). Kind `bug`: availability only.

N7, O6. Polish "only if the commit is replaced": the commit is replaced, so: the test keys are
`feature<N>` as in `test_000` to `test_003`, written with `.format()` because the file has no
f-strings; the subject has no prefix, as the human commits on `misc.py`; the body puts the main
clause first and gives the measured numbers. The comment above the constant and the production
lines stay as they are, so that the installed file equals the one tested live.

N8. PLAN prose: the plan's last section is replaced by this choice.

O3. Revert arm with the constant kept: accepted, see the mutation runs.

O4. CI in the record: accepted, see N3.

O5. Which model wrote 84dc557e: accepted, see the top. The shape round counts Google as the family
that wrote the production lines.

O7. 1.48 s for an accepted 1024-key request: accepted for FACTS.md, after checking the number in the
published log.

G2. The handler owns the check: agreed.

G3. Sentence about `test_005`: accepted.

G4. Two commits (the passing `test_005` first): rejected. One nine-line boundary test doesn't
justify a second commit; ben-grande's request on #1006 was about a PR that added a test suite.
