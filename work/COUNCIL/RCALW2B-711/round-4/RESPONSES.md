# RCALW2B-711 round 4 (shape, tree 326210b1f00e0d154cb0dccb7fa69bab8de226b1): answers

Author of the answers: Claude Opus 5.5 (after the provider fallback of about 22:05 UTC; no code). Result: clean, no
blocking point. Claude Opus 5.5 and Gemini 4 Carbon said ship (the Carbon session also used Gemini 4 Neon). GPT 6.3
Astra and Gemini 4 Neon gave no answer (not counted). The code's author is Claude Fable 5.2, so Gemini 4 Carbon is the
review from another model family. The tree is unchanged.

`git diff --shortstat` against main: 1 file changed, 11 insertions(+), 1 deletion(-), before and after.

- Carbon and Opus, "Delete them." restates the loop and "always prints" could be narrower: agreed that it is
  wording only; both say not to change the verified tree for it. No change, as in round 3.
- Carbon, the commit message says a UDP socket opened before the change keeps its mapping, but an unused socket has
  none: agreed; FACTS.md says "a socket that has already sent a query" for the PR text, as decided in round 3.
- Opus, the deletion also cuts open DNS flows to unchanged addresses and TCP survives only with
  `nf_conntrack_tcp_loose=1`: agreed, no code change; the limit is in FACTS.md.

Shape review: ship, for tree 326210b1f00e0d154cb0dccb7fa69bab8de226b1 (commit d11c2dec). No further round.
