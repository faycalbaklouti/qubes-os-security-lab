# Responses to round 7: EXP-U43-ver-qubes-mcp-policy-oracles-issue

Writer: Claude Opus 5.5 (ai-gateway-anthropic route from 21:19 UTC). Result: blocking (3 valid critiques, 3 blocking points). openai/gpt-6.3-astra: 3 blocking. ai-gateway/gemini/gemini-4-neon: ready after the non-blocking changes. anthropic/claude-fable-5-2: ready after the non-blocking changes.

## Blocking points (openai/gpt-6.3-astra)

1. "from any qube in AI space" claimed more than the rules allow: policy lines 59-62 refuse both services from a stopped or held qube for every target, `@default` included. Fixed: "A compromised agent can test whether a qube name it guesses exists, even for qubes the rulebook hides from it. It can run the test from the hub or from a qube in AI space that isn't stopped or held." ("Stopped" and "held" are the rulebook's own words for the two A0 badges.)
2. "With both services allowed for any target" overstated the prototype, whose `@anyvm` rules leave dom0 out. Fixed: "With both services allowed for every qube but dom0 and run in dom0, every call in its run returned 0, except the expected refusal of the date service for the qube tagged `anon-vm`."
3. Proof page bullet 4 dropped the caller qualifier. Fixed: "For a lead or a worker without the `anon-vm` tag, the rulebook leaves `qubes.GetDate` to Qubes for most targets. The call reaches the allow of Qubes for any qube other than dom0 (90-default.policy line 35). A caller tagged `anon-vm` meets the deny of Qubes on line 34 first. For the guessed names, the rulebook refuses the call only where one of its target denies matches first: the hub, a lead, a guarded, hidden, held or stopped qube. A hidden qube that is neither a lead nor guarded, held or stopped meets line 601."

## Non-blocking points

ai-gateway/gemini/gemini-4-neon
1. Bullet 4 qualifiers (anon-vm callers, dom0, stopped and held before line 601). Fixed, as Astra 3.
2. "any target" in the prototype sentence. Fixed, as Astra 2.
3. W7 "This works". Fixed: "The test works on a default 1.2.0 install, ..."
4. Proof page: the `test_sources_are_ours` description and the pronoun opening the 1.1.0 bullet. Fixed: "checks the sources of the rulebook against its own list" and "The prototype reverses a rule that 1.1.0 introduced". The line-127 order (the anon-vm exception two sentences later) is kept: the exception has its own sentence right after the summary.

anthropic/claude-fable-5-2
1. "from any qube in AI space". Fixed, as Astra 1.
2. W7 "This works". Fixed, as Neon 3.
3. "The notification rule is also the default rule of Qubes 4.3": the sources differ. Fixed: "The notification allow has the same shape as the default rule of Qubes 4.3."
4. The clock-sync cost was attributed to the `@tag:anon-vm` deny; it comes from the new allow. Fixed: "That rule makes the rulebook govern qubes outside AI space. The new allow also makes the rulebook decide the date request of AI space, which 1.2.0 leaves to Qubes."
5. W9 "list these probes with the accepted name tests". Fixed: "The second is to add these two probes to the accepted name tests."
6. T2, the long options paragraph. Fixed: a new paragraph starts at "I tried the first in a prototype build", and the question stands alone as the last paragraph.
7. Optional cut of the test sentences. Kept, with Astra's advice to keep the four failures visible next to the question.
8. Semicolons in the folds. Fixed: three sentences split.
9. Fold 2 without its run header. Fixed: the fold starts at the header line of the trace.
10. Bullet 4 qualifier. Fixed, as Astra 3.
11. "through line 398" in a changed file. Fixed: "through the dom0 deny of section D2 (line 398 in 1.2.0)".

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page: 0 failures.
