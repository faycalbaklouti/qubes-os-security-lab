# PLAN: body-r2 for Kicksecure/open-link-confirmation#6 (hold fix)

Problem: the pre-judge held the body because the clause about browser options passed on purpose (`x-www-browser --new-window <url>`) was added after the round-3 cut and no run showed it. The orchestrator (ORCHESTRATOR-DECISIONS.md, 2026-12-16T12:03Z) asked for the fact in FACTS.md with a run, a regenerated body and one cut-only round as round 1 of this item.

Options:
1. Drop the clause and use the round-3 cut text. Smallest, but the reader in round 3 asked whether callers pass options on purpose, and the text wouldn't answer it.
2. Show the behaviour with one more case in the existing container harness (same tree 85d18851, same image), put it in FACTS.md and on the proof page, regenerate the body, cut-only round. Chosen: the fact changes what a maintainer checks before merging (D2.3, a user-visible behaviour change beyond the fix), and it now has evidence.

Code, commits, title and tree are unchanged, so the round-1 plan round (code and text) and the round-2 shape round still cover them. The text plan is unchanged too (lead, cause and fix, trade-off, bold testing fold, decisive-lines folds, trailer). So this item has no new plan round, as the orchestrator's decision says ("one cut-only round as round 1").
