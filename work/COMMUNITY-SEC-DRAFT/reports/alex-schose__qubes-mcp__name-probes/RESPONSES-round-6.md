# Responses to the confirmation round (round 6): EXP-U43-ver-qubes-mcp-policy-oracles-issue

Writer: Claude Opus 5.5. Result: blocking (3 valid critiques, 5 blocking points). openai/gpt-6.3-astra: 2 blocking. ai-gateway/gemini/gemini-4-neon: 2 blocking. ai-gateway/gemini/gemini-4-carbon: 1 blocking. anthropic/claude-fable-5-2 returned no review (failed) and isn't counted.

## Blocking points

1. The deny attribution on the proof page ignored the order of the file (Astra 1, Neon 1, Carbon 1). From AI space a hidden lead meets line 105 first, and a notification to any other hidden qube meets line 388 long before line 601. Fixed in bullet 3 ("For any other existing target a deny matches, the first one in the order of the file."): "For the hidden lead in this run, the hub matches line 76, and callers in AI space match line 105." The sentence about line 601 is gone from bullet 3. Bullet 4, which covers `qubes.GetDate` from AI space, now says: "A hidden qube that is neither a lead nor guarded meets line 601."
2. The dom0 sentence wasn't scoped, and it broke the plural "they" of the hub sentence (Neon 2, Carbon 1). Fixed: "For callers in AI space, the other named targets meet a deny of section A, or line 388, and dom0 meets line 398. For the hub, the remaining targets meet its catch-all denies (lines 648-649)."
3. "The table gives the exit code of every call:" didn't cover the control call in the fold (Astra 2). Fixed: "The table gives the exit codes for the guessed names:"

## Non-blocking points

ai-gateway/gemini/gemini-4-neon
1. "the rules that allow these calls ship in the rulebook" was too broad, because a lead's date call is allowed by Qubes' default rule. Fixed: "This works on a default 1.2.0 install, with the rulebook as shipped and the default rules of Qubes."
2. The A0 cost read as the date service's alone. Fixed: "The prototype isn't a finished fix. For both services, three target denies of section A0 had to move below the new allows ... Each service also has its own cost." I checked the prototype diff: the three denies moved below the new allows of both services.
3. The possessive on the rulebook. Fixed: "The `qubes.Filecopy` rule in the rulebook already treats a missing name like an existing qube outside AI space".
4. The table lead-in. Fixed, as blocking 3.
5. "That run" and "fail on those cases" on the proof page. Fixed: "The failing run used the rules of the second prototype without the unrelated Whonix lines of its build." and "They fail on the four cases whose target is a qube. The two cases with dom0 as the target still pass, through line 398."

ai-gateway/gemini/gemini-4-carbon
1. A0 placement. Fixed, as Neon 2.
2. The direction of the `@tag:anon-vm` rule. Fixed: "For the date service, the prototype refuses it to callers tagged `anon-vm`, with a rule whose source is `@tag:anon-vm`."
3. Paragraph 1. Fixed, as Neon 1.
4. `test_permissive_matrix` also fails on the clock-sync case (line 538). Confirmed by running both matrix tests again on the same rules with the qrexec 4.3.15 parser: the case "ai clock sync: qubes.GetDate ai-work -> @default" got 'allow target=dom0' where the test wants 'allow'. Fixed in three places. The issue says "Two expect a notification addressed to another qube to be refused, and one of them also expects the rulebook to leave the date request to Qubes", and that the date rule makes "the rulebook take over the date request that 1.2.0 leaves to Qubes". The proof page names the case with a link to line 538. The check file lists every failing case of both matrix tests from that run.

openai/gpt-6.3-astra
No non-blocking points that need a change: opening, Filecopy comparison, service costs and proof grouping are kept as advised.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page: 0 failures.
