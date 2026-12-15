# Responses to council round 13: EXP-U52-ver-qubes-salt-config-grpcproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (3 valid critiques, 0 blocking points). openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-carbon: ready after the non-blocking changes; ai-gateway/gemini/gemini-4-neon: ready. The round-13 text is kept as `issue-round-13.md`.

The round was clean, but the issue goes to one more round, round 14, for one reference problem I caused. In round 11 I added the sentence about the RemoteVM policy state (`policy.sls`) between "Section B of the policy" and "lines 160-162". After it, a reader can take "the allow rules on lines 160-162" for rules of `policy.sls`, which has only 55 lines. ai-gateway/gemini/gemini-4-neon (point 1) and ai-gateway/gemini/gemini-4-carbon (point 1) both found it in this round, and ai-gateway/gemini/gemini-4-carbon had asked in round 12 to name the file. The fix touches only paragraph 5: "[Section B of `grpc-policy.sls`](...) assumes a second policy lookup." and "So section B's allow rules on lines 160-162 match only a qube that names the relay itself." The new subject has seven words. `grpc.md` takes one more change, the critic's two-word qualifier in Astra point 1, described there. I checked every other point for a claim wider than its evidence, or a claim the linked lines don't show, and found none.

## openai/gpt-6.3-astra

1. W4/T7, `grpc.md` line 152, "for any relay certificate" while the quotation after it says "Any CA-signed Relay". Fixed on `grpc.md` with the critic's wording: "The agent opens it for any CA-signed relay certificate when the remote runs Xpra." I introduced this gap myself: in round 12 I split that sentence and moved the qualifier into the next one. The issue already says "for any CA-signed relay certificate", and both rounds reviewed that. `diff` against this round's `proof-page.md` shows that line as the only change.
2. T7, "The decisions for calls addressed to `remote-dev1` stay the same." is said to be wider than the four checked requests. Kept. The sentence is true beyond those four, and the issue gives the reason in the paragraph before: "So the allow rules on lines 160-162 match only a qube that names the relay itself." Those rules have the relay as target, so no call addressed to a RemoteVM can match them. Removing them can't change such a decision. The parser record shows the same for the four requests it checks.
3. S6/T3, "`work$` marks a command in the caller, `dom0$` one in dom0." Kept. It's a gapped coordination (the verb "marks" is shared), not a comma splice. The final qubes-air report uses the same form in its fold ("`work$` marks a command in `work`, `dom0$` one in dom0.").
4. Title, opening and affected configurations. Kept.
5. Evidence placement. Kept.
6. Scope and closing question. Kept.
7. Style and disclosure. Kept.
8. Publication link. Kept; POSTING.md item 1.

Choice (a separate issue here, plain paragraphs, one example, a direct question about a narrow PR): kept.

## ai-gateway/gemini/gemini-4-neon

1. W1/W7, "So the allow rules on lines 160-162 ..." right after the sentence that links `policy.sls`, while `grpc-policy.sls` is named only in link targets. Fixed, as described above: the link text names `grpc-policy.sls`, and the sentence now says "section B's allow rules on lines 160-162". I declined the same point in round 12, and I was wrong to: the sentence I had added in round 11 made the line numbers ambiguous.
2. T2/T3, moving the UnlockData and RekeyData sentence. Declined, as in rounds 11 and 12. It opens with its condition ("With the direct allow rules in place").

Verdict "ready"; choice kept.

## ai-gateway/gemini/gemini-4-carbon

1. W1/W7, the target Salt state isn't named in visible prose. Fixed, see ai-gateway/gemini/gemini-4-neon point 1. Paragraph 6 needs no file name after that: "the allow rules on lines 160-162" follows "section B's allow rules on lines 160-162" in the sentence before.
2. T2/T3/D1.5, the UnlockData and RekeyData sentence. Declined, as in rounds 11 to 13 (ai-gateway/gemini/gemini-4-neon point 2). The sentence opens with its condition. Paragraph 2 says what the agent keeps for the console, and this sentence says what the runs showed, so it isn't a repeat.
3. T2/W1, "Run offline on the rendered policy, the policy parser ...". Declined, as in round 12 (openai/gpt-6.3-astra point 1, ai-gateway/gemini/gemini-4-neon point 2): "offline" and "the rendered policy" come first, where the evidence changes from the live run.
4. Channel, split and shape. Kept.
5. Title, tag, grounds and scope. Kept.
6. Verification scope, folds, proof link, dropped claims and trailer. Kept.
7. Fix scope and issue-first. Kept.

Choice (a separate issue here, the narrow PR question): kept.

## Checks

`style-check.txt`: 0 failures, 1 warning (the `Models used:` line). Proof page `grpc.md`: 0 failures, 1 warning (the `Models used:` line). Proof index: unchanged since round 12.
