# Responses to council round 3: EXP-U43-ver-qubes-mcp-policy-oracles-issue

Writer of the round-4 text: Claude Opus 5.5, after the model switch at 18:47 UTC, revising the text Claude Fable 5.2 wrote. Round 4 runs with `--author anthropic/claude-opus-5-5`: GPT 6.3 Astra and Gemini 4 Neon are the independent critics, and Claude Fable 5.2 reviews a revision of its own text. Critics of round 3: ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5, ai-gateway/gemini/gemini-4-carbon (openai/gpt-6.3-astra failed after 33 s and was replaced).

## ai-gateway/gemini/gemini-4-neon

Blocking
1. The prototype claim contradicted its trace. Fixed. The text now says: "With both services allowed to any qube and run in dom0, every call in its run returned 0, except the expected refusal of the date service for the Whonix qube itself. That run tried the hub in place of the stock template." The fold summary says the same. The proof page adds that `@anyvm` matches every named qube except dom0 and that `@dispvm:<name>` targets were not tried.
2. The hub notification rule and the catch-all. Fixed. The text links both notification rules, for AI space (387-388) and for the hub (622), and says: "For any other existing target a deny of the rulebook matches, for the hub at the latest the catch-all deny." The proof page names the target denies of section A0 (lines 65, 73, 76).

Non-blocking
1. Default install, heavy subject, broad sentence 3. Fixed: "This works on a default 1.2.0 install, because the rules that allow it ship in the rulebook"; sentence 1 has a three-word subject; sentence 3 says "126 for most existing qubes".
2. Light verb. Fixed: "the test script ran these two commands".
3. Non-Whonix qualifier, passives, "that half". Fixed: "From a lead or a worker that isn't a Whonix qube"; "The rulebook refuses that call ..."; "so on stock Qubes any qube can probably run the notification test too".
4. Plural, active 1.1.0 clause, settling the services separately. Fixed: "these probes"; "The two services could also be settled separately." The 1.1.0 clause keeps the rule's own wording.
5. Fold 3 never mentioned. Fixed: "Reinstalling 1.2.0 brought the first results back."
6. Proof pages. Fixed as in blocking 1 and 2; the page warnings are listed in the lane note.

Choice (option two more likely): both options and a third, separate decision per service, are put to the maintainer.

## anthropic/claude-opus-5-5

Blocking
1. The commands were never run as written, and `out=''` was unexplained. Fixed in both parts. The text shows the two commands exactly as the script ran them, with empty input, and no longer shows shell additions that did not run. The first fold explains `out=''`: the test machine had no clock qube set, and then the dom0 service returns without output (`qubes-rpc/qubes.GetDate` lines 38-40 at the pinned commit). I checked the machine: `qubes-prefs clockvm` prints an empty value there, and its boot ID matches the run. The proof page adds that with a clock qube set an allowed call prints the date; the exit codes, which carry the result, don't depend on it.

Non-blocking
1. Sentence 1. Fixed with your sentence.
2. How common. Fixed: the default-install sentence.
3. The colon sentence. Fixed: split.
4. "The test captured neither." Fixed: "I didn't record the screen, so the notice comes from reading the rules."
5. Passives. Fixed.
6. Light verb. Fixed.
7. "that half". Fixed.
8. Option 1 costs, split by caller. Not taken as proposed, with evidence. One of the moved denies is the hub's own: `* * mcp-control @tag:qmcp-hubblind deny` on line 76 refuses the hub everything about a hidden project's qubes. If the new hub allow stays below it, a hub call to a hidden lead still returns 126, which is one of the four tested cases. So the hub half also needs a moved deny. The text keeps the costs together.
9. "4 of the 13". Fixed with your wording.
10. "which carried other prototype changes too". Fixed: "a prototype build that also carried unrelated changes".
11. Third fold. Kept, one fold per run, and the visible text now mentions it.
12. The notification call. Fixed: one sentence at the top of the first fold.
13. The cause paragraph. Shortened: one sentence per caller, links on the rules.
14. `TRACKER_SHA`. As `POSTING.md`.
15. The stock-Qubes remark. Kept to one sentence, marked as untried.

Choice (option 1 more likely): both options stay with the question.

## ai-gateway/gemini/gemini-4-carbon

Blocking
1. "four tried" without antecedent; two different sets; the prototype run. Fixed: the table names the four targets in each row ("`personal`, a stock template, a guarded template and a hidden lead"; "`personal`, the hub, a guarded template and a hidden lead"), and the prototype sentence and fold summary say what that run tried.
2. Default-install precondition, the hidden-project rule, the guarded case. Fixed: the default-install sentence; README lines 38-40 are quoted for hidden projects; the four accepted tests are linked (99-105); the cause paragraph says a lead's call is refused for "a guarded, hidden, held or stopped qube", which is the rule for any guarded qube.
3. The model line left out Claude Fable 5.2 from the finding step. Fixed: "finding by Gemini 4 Neon and Claude Fable 5.2". The finder transcript has both models: Fable set the lane up and read the dom0 policy; Gemini found and tested the probes. All three qubes-mcp reports now use the same finding line, and the review list names Gemini 4 Carbon.

Non-blocking
1. Notification links. Fixed: 387-388, 622 and 648-649 are linked; 398 is on the proof page through the A-section wording.
2. Heavy subjects. Fixed.
3. Passives, possessive, nominalisation. Fixed: "The rulebook allows ...", "It allows the date service of the hub ...", "the default rule in Qubes".
4. Light verb and repetition. Fixed. A notification one-liner is not added: the handshake can't be shown honestly as one command; the fold describes it.
5. Standalone narration sentences. Fixed: the stock-Qubes caveat is a clause; the screen sentence gives its reason.
6. Option order, numeral, plural. Fixed: both options are named before the prototype details; "four of the 13"; "these probes".
7. `TRACKER_SHA` and the model line. As `POSTING.md`; the model line already names this round's critics.

Choice (option two): both options stay with the question.

## Checks

`style-check.txt`: 0 failures. The one warning is the long `Models used:` line.
