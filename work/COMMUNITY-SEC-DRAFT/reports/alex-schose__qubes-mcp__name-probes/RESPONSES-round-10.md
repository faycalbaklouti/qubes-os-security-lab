# Responses to round 10: EXP-U43-ver-qubes-mcp-policy-oracles-issue

Writer: Claude Opus 5.5 (ai-gateway-anthropic route). Result: clean (3 valid critiques, 0 blocking points). openai/gpt-6.3-astra and anthropic/claude-fable-5-2: ready after the non-blocking changes. ai-gateway/gemini/gemini-4-neon: ready.

Two critics found one overstatement ("a hit should raise the Qubes "Denied" notice", while a lead's date call to an existing qube outside AI space returns 0), and Fable found a too-broad Whonix phrase. I took their exact wordings and run round 11 to confirm the text that will be posted.

## openai/gpt-6.3-astra

1. "a hit" was ambiguous. Fixed with Fable's fuller wording: "Going by the rules, a call for a missing name should raise neither a dialog nor a notice, and a refused call should raise the Qubes "Denied" notice."
2. Long paragraph. Fixed: new paragraphs start at "The prototype isn't a finished fix." and "With those rules, four of the 13 tests".
3. and 4. Kept.

## anthropic/claude-fable-5-2

1. Round-9 corrections hold. No change.
2. "as Whonix qubes are" is too broad (gateways get `anon-gateway`). Fixed: "as Whonix workstation qubes are".
3. W9 "the date request of AI space". Fixed: "the clock-sync request of AI space".
4. "a miss … a hit". Fixed, as Astra 1.
5. W7 "refuses it". Fixed: "The prototype refuses the date service to callers tagged `anon-vm`, with a rule whose source is `@tag:anon-vm`."
6. "The proof page has that run." Fixed: "The proof page links that run."
7. Posting step. As POSTING.md items 1 and 7.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line.
