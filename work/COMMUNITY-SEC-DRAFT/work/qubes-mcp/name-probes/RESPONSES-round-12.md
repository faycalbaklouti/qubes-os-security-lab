# Responses to council round 12: EXP-U43-ver-qubes-mcp-policy-oracles-issue

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (3 valid critiques, 0 blocking points). ai-gateway/gemini/gemini-4-neon: ready. openai/gpt-6.3-astra and the slot named anthropic/claude-fable-5-2, answered by claude-opus-5-5: ready after the non-blocking changes. claude-opus-5-5 also made the round-11 and round-12 edits, so the independent critiques are those of openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon.

No point of this round corrects a claim, so I declined the wording points. The text is final: the issue, the proof page and the proof index to be posted are the round-12 artifacts byte for byte (`round-12/inputs/issue.md`, `proof-page.md` and `proof-index.md`).

## openai/gpt-6.3-astra

1. Repository attribution. Noted; the text cites only the project's README, changelog, policy and tests for its rules.
2. Title, priority and opening. Kept.
3. W4/S4/T7, "The journal in dom0 logs every call." Declined: the sentence states how qrexec works in dom0, and the proof page cites the README line that says so.
4. Evidence placement. Kept.
5. W9/S3, "has the same shape as the default rule of Qubes 4.3". Declined, as in round 11.
6. W4/S4/T7, "With the prototype rules, four of the 13 tests ... fail". Declined, as in round 11: the proof page names the rules that run used.
7. W7/S2/S6, "The other two object to the deny for `@tag:anon-vm`". Declined, as in round 11.
8. Alternatives and closing question. Kept.
9. Disclosure and publication. Kept; POSTING.md item 1.
10. Remaining checks. No change.

## ai-gateway/gemini/gemini-4-neon

1. Scope of "From a lead or a worker without the `anon-vm` tag". Declined, as in round 11: the sentence is true as written, and a wider subject would need each exception the rules make.
2. "qubes the rulebook hides from it". Declined: the rulebook is the part that decides these qrexec calls, and paragraph 1 quotes the README for what the project promises.
3. Posting gate. Kept; POSTING.md items 1 and 7. The heads and the issue list were checked again on 15 Dec at 11:06 UTC (`DUPLICATE-SEARCH.md`).

## anthropic/claude-fable-5-2 slot (answered by claude-opus-5-5)

1. Naming both services in paragraph 1. Declined, as in round 11.
2. What separates this probe from the accepted name tests. Declined: the sentence already says what the accepted tests need (an operator action, or only certain names), and the README link lists them.
3. The order of the screen sentence. Declined: wording only.
4. Stock Qubes. Declined: the proof page says the stock case wasn't run, and the issue makes no claim about it.
5. W7, "its clock-sync request". Declined, as in round 11.
6. S2/S6, "The other two object". Declined, as in round 11.
7. W9, "AI qubes" in the title. Declined: the title uses the plain term, and the body defines AI space.
8. The `Models used:` line. No change: Claude Opus 5.5 is already in the review list, and Claude Fable 5.2 reviewed this item in earlier rounds.
9. `TRACKER_SHA`. Kept; POSTING.md item 1.

Choice (two options and one question per service): kept.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page `name-probes.md`: 0 failures. Proof index: 0 failures.
