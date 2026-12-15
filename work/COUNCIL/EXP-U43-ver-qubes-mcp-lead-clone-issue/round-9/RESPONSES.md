# Responses to round 9: EXP-U43-ver-qubes-mcp-lead-clone-issue

Writer: Claude Opus 5.5 (ai-gateway-anthropic route). Result: blocking (3 valid critiques, 1 blocking point). anthropic/claude-fable-5-2: 1 blocking. openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon: ready after the non-blocking changes.

## Blocking point (anthropic/claude-fable-5-2)

1. Line links into Markdown files don't open the cited lines: GitHub renders a `.md` blob unless the URL has `?plain=1`, and the rendered view ignores `#L…` (GitHub's "Linking to Markdown" documentation). Fixed for every report and proof page of this lane, not only this one: each permalink into a `.md` file that names lines now has `?plain=1` before `#L`. In this issue that is the five README and CHANGELOG links; on the proof page, the 13 README, CHANGELOG and CLAUDE.md links. A logged-out request for `README.md?plain=1#L583` at `9bf3b7d` answers 200.

## Non-blocking points

anthropic/claude-fable-5-2
1. to 3. Round-8 corrections, small fixes, other facts. Confirmed, no change.
4. and 5. Channel, shape and order. Kept. PLAN.md cites the sign-off rule as line 14; the rule is on line 16. PLAN.md is internal and not posted.
6. Folds, link, trailer. Kept.
7. W9 "The policy refused". Fixed: "The rulebook refused the write to the lead (exit 126)."
8. W9 badge and tag. Fixed: "A clone never gets a lead badge, the `qmcp-lead` tag."
9. The proof page understated anonymous mode. Fixed: "where the gate also judges the hub and every AI qube outside an anonymous project."
10. to 13. Title length, model line, trade-offs. Kept.

openai/gpt-6.3-astra
1. Round-8 corrections. Kept.
2. "so that setup isn't affected". Fixed: "so the clone adds no network reach in that setup."
3. "KSM was off (`ksm_run=0`), so memory pages were not merged." Fixed in the proof index: "KSM was off (`ksm_run=0`)."
4. and 5. Kept.

ai-gateway/gemini/gemini-4-neon
1. W11 on the proof page's setup sentence. Fixed: split into two sentences.
2. Parentheticals and a 36-word sentence on the proof page, around verbatim quotes. Kept: the warnings come from the quoted upstream text and the citation after it; the page has 0 failures.
3. Heavy subjects on the proof page. Kept; information only.
4. Optional second link for `--keep-old`. Not added: lines 5368-5386 show the decision the text cites.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page: 0 failures.
