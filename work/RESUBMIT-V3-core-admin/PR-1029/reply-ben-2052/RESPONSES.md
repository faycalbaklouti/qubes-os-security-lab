# RESPONSES: council RESUBMIT-V3-core-admin-PR-1029-reply-ben-2052, round 1 (cut-only, reply)

Answers ben-grande's review comment 4947035467 (app.py line 2052): "Why? It is already being called inside `pre-set` event in `vm/mix/net.py`."
Facts, code check and the unit-test arm: Claude Opus 5.5 (FACTS.md; arm: the PR head with the three first-loop lines removed, test_210 fails with `AssertionError: Expected 'detach_network' to not have been called. Called 2 times.`, test_147 passes; log in work/arms/1029-noloop/tests.log on aws2, copied here as noloop-tests.log). Text: Claude Fable 5.1 (prose_writer.py). Critic: openai/gpt-6.3-astra (cut and reader), another family. RESULT: clean.

- All 4 cuts were taken. No fact was restored.
- style-check W11 (identifier density, high) and reader 6 both pointed at the test-failure sentence that quoted the full test name and assertion. I shortened it to "the new app test fails because `detach_network()` is called twice.": same fact, fewer identifiers, nothing added.
- Reader 5 (does the first pass catch every refusal of the second, and does a successful change still reconnect all qubes): the first pass calls the same check the pre-set handler calls first, with the same newvalue; the success path (the second loop and on_property_set_default_netvm) is unchanged by the PR. Not added: ben didn't ask.
- Reader 7: no testing section, correct for a reply.

style-check --kind reply --repo QubesOS/qubes-core-admin: 0 failures, 0 warnings (style-reply.txt).
