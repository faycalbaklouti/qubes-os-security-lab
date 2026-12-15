# Round 8 (prose, the tracker note) responses, CLOSE-11414

Author: anthropic/claude-fable-5-2. Result of the round: blocking, 1 point (GPT 6.3 Astra 1, Gemini 4 Neon 0 with "ready", Claude Opus 5.5 0 with "ready after the non-blocking changes"). All three critics found both round 7 points resolved. Round 8 was the fourth round on this text, so the open point goes to one arbiter round, round 9, as the council skill prescribes.

Model check: each critic's own session record for this round holds only its configured model (GPT 6.3 Astra 14 assistant messages, Gemini 4 Neon 8, Claude Opus 5.5 8), each ended with a normal stop, and all three critiques are valid. No fallback answered.

## openai/gpt-6.3-astra

Blocking
1. The proofs index still fails the publication check: `proofs/README.md` has 53 failures before and after this edit. OPEN, to the arbiter round. The critic offers two ways out, cleaning the index separately first or a ruling that the index is checked per row, and says to keep unrelated index edits out of this withdrawal. This lane can do neither alone: the other rows belong to other records, and a ruling is the owner's. CONSTRAINTS.md ("The open point after round 8") gives the facts, the rule texts and three options. The author's reading is A, publish the row with the page, with the index's other rows reported to the orchestrator as their own item. The lane follows what the arbiters choose, by a rule fixed before the round. Both outcomes are ready: either file's part of the patch applies alone, and each case has its commit subject.

Non-blocking
2. Both round 7 objections to the proof page are resolved; keep the edited page. Kept.
3. The opening separates our withdrawal from the maintainers' views; keep. Kept.
4. "We had assumed that a restore in paranoid mode must not let a restored qube use a non-default disposable template that is already on the system" is broader than the issue's Expected behavior; prefer "could set `default_dispvm` only to a template restored from the same backup". REJECTED, the sentence stays. The page applies the assumption to two calls: `default_dispvm` in the security section, and `admin.vm.Create.DispVM` in the item about #1026. Round 4 blocked an earlier version because the stated premise covered only the first (Gemini 4 Neon, point 2), and the narrower sentence would bring that back. The next sentence, about the manual page, holds for both.
5. The two withdrawn passages don't imply that the maintainers reviewed #1026; keep. Kept.
6. The eight replacements preserve the experiment and its results; keep. Kept. The S11 warning this point mentions is gone (Gemini 2).
7. The index row separates what happened from what we inferred; keep. Kept, with one cell made more exact (Opus 3).
8. The closure statements depend on the publication order. Kept: the queue item gives the order, and the judge holds the item on any new answer.
9. The commit subject: keep. Kept. A second subject exists for the case that the row is committed on its own.

## ai-gateway/gemini/gemini-4-neon

Non-blocking
1. "the existing template" in rows 1 and 3 of the table and in item 2: the project's term for it is "disposable template". ACCEPTED: "the existing disposable template" in the three places, and "that disposable template" in the paragraph above the table.
2. Two parentheticals on the KSM line, which this edit touches anyway. ACCEPTED: the boot ID moves before the KSM clause and the marker follows a comma: "KSM memory deduplication off in dom0, logged as `DOM0_KSM=0`". The edited page now has 23 warnings (27 as published).
3. The model line's last labels cover only the status note. ACCEPTED (Opus 1).

## anthropic/claude-opus-5-5

Non-blocking
1. The model line does not name every step of this edit. ACCEPTED: "status note and record edits by Claude Fable 5.2, review of both by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5". The line is the proof page's, so it names the work on that page. The reviewer list is checked against the session records of every round, the arbiter round included.
2. The first cell of the index row is a 20-word parenthetical; a shorter form, "or keep the current text". Kept. Round 7 asked for the agent in that cell ("we closed it", this critic) and for a noun in place of "it" ("the reported behavior", Gemini). The shorter form drops the agent, and "not a bug or a security issue" states as settled what the cell gives as our own count.
3. "with the stock package, the proposed change and the stock package again" is loose, because the live runs swapped one file inside the installed package. ACCEPTED: "with the stock package, with the changed file swapped into it and with the stock file restored".

## Changes no critic asked for

- The paragraph under "Bare-metal result" ends with a new sentence: "The logs show the test qubes under their own names, and this page names them by role." The proof rules ask for it (PROOF-RULES.md, step 3: "map them to role names in any excerpt meant for publication (say so in the proof README)"), and a reader who opens a log finds names the page no longer shows.
- A second commit subject, for the index row alone: "proofs: mark the default_dispvm index row as withdrawn". `style-check --kind commit-msg`: 0 failures, 0 warnings.
