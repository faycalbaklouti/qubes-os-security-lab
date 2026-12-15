# Responses to council round 4: EXP-U43-ver-qubes-mcp-policy-oracles-issue

Writer: Claude Opus 5.5 (after the model switch at 18:47 UTC), revising Claude Fable 5.2's text. Critics of round 4: openai/gpt-6.3-astra (2 blocking), ai-gateway/gemini/gemini-4-neon (3 blocking), anthropic/claude-fable-5-2 (1 blocking, in five places). Round 4 was the last regular round, so the revised text goes to one arbiter round (round 5).

## openai/gpt-6.3-astra

Blocking
1. "four of the 13 tests fail, because they check the current answers" was wrong for two of them. Fixed: "Two expect a notification addressed to another qube to be refused. The other two object to the deny for `@tag:anon-vm`: it governs qubes outside AI space, and it decides nothing for the qubes of the test." The proof page names the four tests and the reason for each, with links to lines 672-701 and 727-734.
2. "The second prototype changed only the rulebook." Fixed on the proof page: "The second prototype differed from the first only in the rulebook. Both builds included the unrelated changes of the first prototype."

Choice (ask separately per service): the text keeps "The two services could also be settled separately."

## ai-gateway/gemini/gemini-4-neon

Blocking
1. Why the four tests fail. Fixed, as Astra 1.
2. The proof page contradicted the index on the second prototype. Fixed, as Astra 2.
3. Stale model lines on the pages, and "on the lane host" in the check file. Fixed: every page credits Claude Fable 5.2 and Claude Opus 5.5 as writers and lists all council critics, Gemini 4 Carbon and Claude Fable 5.2 included; the check file says "on an analysis host".

## anthropic/claude-fable-5-2

Blocking
1. "a Whonix worker" and "the Whonix qube" named a qube that was neither. Fixed in all five places with your wording: paragraph 1 says "a managed qube tagged `anon-vm`, as Whonix qubes are"; the table row, the options paragraph, the first fold and the second fold summary say "qube tagged `anon-vm`". The first fold also says that `whonix` in the log is that qube. The proof page says how the qube was made: an ordinary template with the two tags added, and the rules match the tag only.

Non-blocking
1. The mechanism sentence. Fixed with your wording: "A call to either of two Qubes services that run in dom0 exits 0 for a missing name. For an existing qube that the rulebook refuses, it exits 126."
2. Paragraph 1 order. Fixed: what the agent needs comes second, then the mechanism, then the README quotes. The sentence keeps "control", which the mechanical grounds check needs.
3. The hidden-project sentence. Fixed: "the services of the hub answer about the names of a hidden project".
4. The source said twice. Fixed: "I didn't record the screen. Going by the rules, ..."
5. to 8. S7, W9, S6 fixes. Fixed with your wording: "For AI space and for the hub, the rulebook allows `qubes.Notifications` only to that target"; "It allows the hub `qubes.GetDate` only to `@default` and dom0"; "Any other existing target meets a deny in the rulebook. For the hub the last of them is the catch-all deny."; the list of protected targets is its own sentence.
9. The second untested item. Fixed: the visible text keeps only the fact that the notification rule is the default rule of Qubes 4.3.
10. Run narration and fold 3. Fixed: the note on the stock template moved into the prototype fold, and the reverted fold is gone; the prototype fold says that reinstalling 1.2.0 brought back the first result, and the proof page has that run.
11. "allowed to any qube". Fixed: "allowed for any target".
12. Why moving the denies costs something. Fixed with the rulebook quote, "sit above every allow in this file" (lines 51-53).
13. The `qubes.Filecopy` precedent. Added to option one, with the link to lines 610-612.
14. Role names in the folds. Fixed: "Qube names are role names; the hidden lead had a random name.", and "shown with role names" in paragraph 3.
15. The `out=''` fragment. Fixed with your sentence.
16. Model lines on the pages. Fixed, as Neon 3.
17. to 19. Commands as run, option costs visible, length. Kept as you advised.

Choice (option one for both services, still asked): the question stays, and the text keeps the separate-settlement option.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line.
