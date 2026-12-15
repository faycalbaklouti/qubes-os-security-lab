# Responses to council round 9: EXP-U43-ver-qubes-mcp-menu-items-issue

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (3 valid critiques, 0 blocking points). ai-gateway/gemini/gemini-4-neon: ready. openai/gpt-6.3-astra and anthropic/claude-opus-5-5: ready after the non-blocking changes.

Round 9 confirmed the three round-8 changes. No point of this round corrects a claim, so I declined the wording points. The text is final: the issue, the proof page and the proof index to be posted are the round-9 artifacts byte for byte (`round-9/inputs/issue.md`, `proof-page.md` and `proof-index.md`).

## openai/gpt-6.3-astra

1. "the interface qube" and "In dom0 it runs as the dom0 user". Kept.
2. S3, proof page, "The script made both test PNGs files of that user." Declined: wording only. The sentence is accurate, and it also says that the test script set the owner, which "The dom0 user owned both test PNGs" would drop.
3. T7, prototype and KSM wording. Kept.
4. Title, opening and `[sec:low]`. Kept.
5. Evidence, links and omissions. Kept.
6. Disclosure and publication checks. Kept; POSTING.md items 1 and 7.

## ai-gateway/gemini/gemini-4-neon

1. W11 on line 59 of the proof page (three code spans in one sentence). Kept, with its reason in the lane note: the sentence gives the exact characters the prototype accepted, which a reader compares with the code, and the checker reports it as a warning with 0 failures.
2. The article before the linked `README.md`. Declined: wording only. The sentence is the one openai/gpt-6.3-astra gave in round 8, and round 9 confirmed it.

## anthropic/claude-opus-5-5

1. "The refresh runs in the interface qube of that qube". Declined: wording only. The sentence names dom0 as the default, and the linked lines show that the service runs in `vm.guivm`.
2. "In dom0 it runs as the dom0 user". No change.
3. The proof page sentence on the README. No change.
4. The KSM clause of the proof index. No change.
5. The writer models in `Models used:`. Checked against the transcripts: the 15 Dec sessions that made the round-7 and round-8 edits ran only on Claude Fable 5.2 (anthropic and ai-gateway-anthropic routes), with no Fable 5.1 turn, and the 14 Dec edits after 18:47 UTC are Opus 5.5's. "text by Claude Fable 5.2 and Claude Opus 5.5" stays.
6. The S6 warning on the `Models used:` line. No change.
7. POSTING.md item 7 on the open pull request. No change.

Choice (validate both menu features, keep the question): kept.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page `menu-items.md`: 0 failures, 2 warnings (W11 on line 59, S6 on the model line). Proof index: 0 failures.
