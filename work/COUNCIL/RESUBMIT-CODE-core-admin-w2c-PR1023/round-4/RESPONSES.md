# Responses, round 4 (shape), QubesOS/qubes-core-admin#1023

Author of the code: anthropic/claude-fable-5-2. Shape reviewers: openai/gpt-6.3-astra (G, ship),
ai-gateway/gemini/gemini-4-neon (N, ship), anthropic/claude-opus-5-5 (O, ship). RESULT: clean, no
blocking point, nothing to delete. Two of the three reviewers are of another family than the one
that wrote the code.

Reviewed tree: 0fb89e09822be47545ee0c3ac2cf9115292731e3 (commit e510096e on d6f47cb4), recorded in
TREE.txt in this folder. Nothing was edited after the round, so this is the tree to push.

## Non-blocking

G, N, O. All three round-3 blocking points are confirmed as resolved (the two sentences of the
commit message and the lab run on this tree).

O1. `test_005_features_request_max` tests the boundary: kept, as O says. It is the only test that
fails when `<=` becomes `<`.

O2. The comment above the constant repeats part of the commit message: kept. It is the one place in
the code that says why 1024 leaves room.

G, N, O. `test-copy` warning at `qubes/tests/api_misc.py:155-162`: no change. The sentence for the
queue item: the refusal test asserts what `test_002` and `test_003` assert (the exception, nothing
saved, only `list()` called), and a shared helper would mean editing those two existing tests.

O3. black was not run again by O: it passed on this tree in this lane (`logs/ci2-new-1023.log`,
tree 0fb89e09, black 26.12.0).

G. What stays outside the change: the initial listing of the keys and repeated accepted requests.
FACTS.md says so.
