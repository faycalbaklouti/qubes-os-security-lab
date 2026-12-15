# Responses to round 8: EXP-U43-ver-qubes-mcp-policy-oracles-issue

Writer: Claude Opus 5.5 (ai-gateway-anthropic route). Result: blocking (3 valid critiques, 1 blocking point). openai/gpt-6.3-astra: 1 blocking. ai-gateway/gemini/gemini-4-neon: ready after the non-blocking changes. anthropic/claude-fable-5-2: ready after the non-blocking changes.

## Blocking point (openai/gpt-6.3-astra)

1. "With both services allowed for every qube but dom0" left out that the hub's own date allow to dom0 (line 623) stays, and "every qube" leaves out the missing name, the case that matters (Fable said the same). Fixed: "The new rules allowed both services to `@anyvm`, which covers a missing name and every qube but dom0, and ran them in dom0. Every call in that run returned 0, except the expected refusal of the date call from the qube tagged `anon-vm`." The rulebook's own comments say `@anyvm` matches `@default` (line 550) and not dom0 (lines 49-50).

## Non-blocking points

openai/gpt-6.3-astra
1. The stopped-or-held condition applies to both callers (Neon said the same). Fixed: "It can run the test from the hub or from a qube in AI space, as long as the caller isn't stopped or held."
2. Name the request. Fixed: "The new allow also decides the clock-sync request to `@default`, which 1.2.0 leaves to Qubes."
3. Same mood for both unobserved predictions. Fixed: "Going by the rules, a miss should raise neither a dialog nor a notice, and a hit should raise the Qubes "Denied" notice."
4. to 6. Kept, as advised.

ai-gateway/gemini/gemini-4-neon
1. W9 "probes". Fixed: "The second is to add these two services to the accepted name tests."
2. Caller clause. Fixed, as Astra 1.
3. The proof page didn't say that stopped or held callers are refused first. Fixed: a first bullet in "Why it happens" cites lines 59-62 and says the rest of the list is about callers that are neither. The proof page warnings are W11, S11 and S6 notes on rule lines; it has 0 failures, and SUMMARY.md has one sentence on them.

anthropic/claude-fable-5-2
1. The prototype sentence. Fixed, as the blocking point.
2. W7 "that call", and dom0's own deny. Fixed: "The rulebook refuses the date call only where one of its target denies matches first. Besides dom0, those cover the hub, a lead, and guarded, hidden, held or stopped qubes."
3. T2, the notification sentence after three sentences on the date service. Fixed: it now follows the notification links.
4. W9 "probes". Fixed, as Neon 1.
5. "it decides nothing for the qubes of the test". Fixed: "and it decides nothing, because the test fleet has no qube tagged `anon-vm`."
6. Fold 2's header "second prototype". Fixed: "The header says second prototype because a first rule change left the hub call and the notification calls as before."
7. Proof page bullet 3 read as general. Fixed: "For `qubes.Notifications`, and for `qubes.GetDate` from the hub, any other existing target meets a deny, the first one in the order of the file." and "a deny of section A or, for `qubes.Notifications`, line 388".
8. Decisions to keep. Kept.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page: 0 failures.
