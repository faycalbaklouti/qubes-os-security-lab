# Responses to council round 2 (shape), QubesOS/qubes-core-admin#1036

Round 2 reviewed commit e5cb6ef3, tree dbab1ff6: the commit that ships. RESULT: clean, three `ship` (openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5). Written 14 Dec 2026 by the code author, Claude Fable 5.2 (session 4). Nothing changes after this round, so the tree it judged is the tree in the bundle.

`git diff --shortstat` against the base e4f81ba1: 42 insertions before and after.

## openai/gpt-6.3-astra

- Keep the separate pass, the `any(rule.expire ...)` test, the `except`, the fixture line and the test; delete nothing: kept.
- Keep the distinction between QubesDB (updated 0.9 s after the wake-up) and nftables in the firewall qube (29.6 s): it is in FACTS.md as the one visible limit.
- Resume now loads the firewall of halted and previously paused qubes, and the old timer stays scheduled: both are in FACTS.md as limits; the timer belongs to QubesOS/qubes-core-admin#999.

## ai-gateway/gemini/gemini-4-neon

- Remove the one-line comment above the order assertion "if the test is edited again": not applied, because the test is not edited again. Removing it now would change the tree after its last review for one comment line.

## anthropic/claude-opus-5-5

- Shrink the code comment to two lines without "re-arms": rejected. The last clause says why qubes whose temporary rules are still valid are saved too: their timers were set before the suspend and would fire late. "Re-arms" describes what the reader needs (a timer is set for the rules still valid); that the stale handle also fires once is in FACTS.md as a limit.
- Keep the commit body's sentence "qvm-firewall already hides it as expired.": kept.
