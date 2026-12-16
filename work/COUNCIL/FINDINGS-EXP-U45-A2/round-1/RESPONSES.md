# Round 1 responses (prose, GPT 6.3 Astra as cut critic and reader)

Author: anthropic/claude-fable-5-2. RESULT of round 1: clean (0 open reader points). The cut text (48 cuts) was taken as the text, with these restorations and answers.

## Cuts restored or amended (required facts)

- "This page also records what the logs don't support." was deleted; the bullet that followed lost its frame, so it now opens with "Not supported by the logs:" (a fact about evidence scope).
- The normal-use check of arm 2 ("as the normal-use check") was restored in the qubes-ansible proof: it is the one case a reviewer would assume was tested.
- The lead of the collection proof and of the hardening proof lost the identification of the component ("The five playbook bugs...", "None of the four proxy strategy findings...") and now name the collection and the strategy in the first sentence again, keeping the cut's shorter second sentence.
- The lead of the bare-metal split GPG run was rewritten so the first sentence carries the observation and the link stands in the second.

## Reader point 5, each answered in the text

1. Which result was independently reproduced: the audit page's findings table now says that the name reuse was shown live by the first run and confirmed by the second run from the source and the logs (its own live attempt failed on memory), and that the split GPG finding was confirmed live by the first run and by the second run's own policy evaluation.
2. Hidden restored qubes: advisory 87 now says that `qvm-ls` lists hidden (`internal`) qubes as well, by its source (`--internal` defaults to both), and that the test didn't use a hidden qube.
3. Evidence for the revised patch: advisory 87 now says in the Fix state that the live result is for the tested patch only, and explains why the revision drops the policy-helper check (with a fresh disposable per run the helper is only asked about a qube the plugin just created).
4. The qsvc summary row now distinguishes the observation (the playbook completed and wrote the snippet) from the source-based conclusion (what the snippet contains).

## Reader point 6 (sentences skimmed)

Deleted: "The second has no such backstop.", "The logs suffice to check the result.", "The audit found two security issues." (merged into the lead), "It took up none." (merged), "This is the first run of the split GPG test." (rewritten), "The [audit notes] give the verdicts." (merged into the previous sentence as a parenthetical link). Kept because they hold a required fact or reference: the paranoid-mode command (merged into sentence 1 as a parenthetical), the Salt fix reference (merged), the playbook and collection names (merged into sentence 1), "Where the two runs differ, the second stands." (the rule the brief requires the page to state), "Nothing else in the logs was changed." (merged; the scrub statement), and the AI disclosure sentence.

Mechanical checks after the edits: style-check 0 failures on all seven pages; render --check 0 errors. Round 2 runs on the final text.

## Correction, written after round 2

The answer to reader point 1 above (the findings table saying which run confirmed what) was not in the text that round 2 judged: the edit had failed on an anchor and was applied only after round 2. Round 2's reader raised the same point; see round-2/RESPONSES.md.
