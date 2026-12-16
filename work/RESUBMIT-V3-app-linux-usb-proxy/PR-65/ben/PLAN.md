# Plan: replies to ben-grande on #65 (16 Dec, 17:16 and 17:20 UTC)

Problem: ben asked in an inline thread whether the attachment cache misses domain-delete (and other events), and in a review asked (1) whether his other changes here caused problems, especially cache ones, and (2) said it is fine to reopen #65 and continue.

Options for where the answers go:
A. One top-level comment answering everything. Rejected: ben asked for answers in the thread they belong to (qubes-description-quality D5.1, his own words on desktop-linux-manager#338: a single post outside the threads "makes it difficult to find" the answers).
B. Inline reply for the event question, one top-level comment for points 1 and 2 plus the design question. Chosen (also what the orchestrator's brief asks).

What each text says first: the answer (no for domain-delete, with the reason; only fbe494a has problems). What goes in: the missing cases that the tests prove, one proof link. What stays out: the event map, the parse numbers beyond one clause, the commit-by-commit branch description beyond one sentence.

Decision the comment takes: ask, not decide, whether #65 restores the cache or rebases on ben's restore. Evidence: ben wrote the cache and marmarek offered #65 to him as "a proposed fix for your previous approach"; the owner of the feature should choose (qubes-code-quality C6.3).

No plan council round: the orchestrator's brief fixed the decision (answer in place, ask the one design question), so the council rounds are on the texts (cut-only, --kind reply).
