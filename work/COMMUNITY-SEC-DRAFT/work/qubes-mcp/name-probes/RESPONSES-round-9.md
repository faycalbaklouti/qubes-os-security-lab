# Responses to round 9: EXP-U43-ver-qubes-mcp-policy-oracles-issue

Writer: Claude Opus 5.5 (ai-gateway-anthropic route). Result: blocking (3 valid critiques, 4 blocking points). openai/gpt-6.3-astra: 1. ai-gateway/gemini/gemini-4-neon: 2. anthropic/claude-fable-5-2: 1.

## Blocking points

1. "It allows the hub `qubes.GetDate`" lost its antecedent when round 8 moved the notification sentence before it (all three critics). Fixed: "The rulebook allows the hub `qubes.GetDate` only to `@default` and dom0."
2. "The new allow also decides the clock-sync request to `@default`, which 1.2.0 leaves to Qubes" was too broad: 1.2.0 already decides the hub's clock-sync request (rule at line 621, test at tests/test_policy.py line 343), and only AI space's request is left to Qubes (line 538) (Neon). Fixed: "The new allow for AI space also decides its clock-sync request to `@default`, which 1.2.0 leaves to Qubes." and "one of them also expects the rulebook to leave the date request of AI space to Qubes." The proof page names "the clock-sync case of AI space".

## Non-blocking points (ai-gateway/gemini/gemini-4-neon)

1. "the last of them" after singular nouns. Fixed: "For the hub, the last of those denies is the catch-all deny."
2. The proof page's stopped-or-held bullet cited only lines 59-62, which don't match dom0. Fixed: it also cites lines 66 and 74 for dom0.
3. The proof page's `@anyvm` sentence didn't mention `@default`. Fixed: "`@anyvm` matches a missing name (`@default`) and every named qube except dom0".

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page: 0 failures.
