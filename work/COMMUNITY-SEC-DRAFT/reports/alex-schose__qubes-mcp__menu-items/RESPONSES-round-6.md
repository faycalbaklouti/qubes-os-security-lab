# Responses to round 6: EXP-U43-ver-qubes-mcp-menu-items-issue

Writer: Claude Opus 5.5 (ai-gateway-anthropic route). Result: blocking (3 valid critiques, 2 blocking points, both from openai/gpt-6.3-astra). ai-gateway/gemini/gemini-4-neon: ready after the non-blocking changes. ai-gateway/gemini/gemini-4-carbon: ready. anthropic/claude-fable-5-2 returned no review (failed) and isn't counted.

## Blocking points (openai/gpt-6.3-astra)

1. "dom0 recolours the file in place, at the same path, so it creates no file" claimed more than the two calls show. Fixed with your wording, in the issue and on the proof page: "In both calls dom0 recoloured an existing PNG in place. Neither run demonstrated code execution." The proof page's sentence "The run showed no new file and no code execution." is replaced by the same two sentences (Neon raised the same point).
2. "On stock Qubes only dom0 or a qube with Admin API access can set this feature": access alone doesn't grant the permission. Fixed with your wording: "On stock Qubes OS, a qube needs permission to set this feature through the Admin API. The menu code trusts the value." The proof page says "a qube needs permission to set `menu-items` through the Admin API."

## Non-blocking points (ai-gateway/gemini/gemini-4-neon)

1. The proof page sentence. Fixed, as blocking 1.
2. S2 on the Admin API sentence. Fixed, as blocking 2.
3. "That build" twice. Fixed: "It carried four other prototype changes too."
4. Changes 4 to 6 verified. No change.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page: 0 failures.
