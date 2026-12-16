# Prose round 1 (cut-only): what the author did with the cut text (Claude Opus 5.5)

Critic and reader: openai/gpt-6.3-astra. RESULT: clean. The posted text is `PR-16/body.md`: the cut text `cut-body.md` with these changes only.

- Restored one required fact a cut removed: "On a Whonix 18 gateway with 40_bisq, ..." became "This was shown on a Whonix 18 gateway with 40_bisq: ...". The word carries the "what was shown" part of the security grounds; without it `style-check --kind pr-body` fails (security-grounds).
- Removed the leading space the two deleted sentences left at the start of two paragraphs (layout only).
- Reader answer 6 quoted three sentences as skimmed. Kept all three: "That breaks the isolation between workstations that share a gateway." is the boundary of the security grounds; "The reason determines who gets `FAILED`." is a behaviour change; the disclosure sentence always stays.
- Reader answer 5 asked three review questions; the body already asks the maintainer to check the event-ordering choice, and the proof page covers the other two (lookup permission and NEWNYM under "The known limit", delivery and suppression in the harness and debug runs).

`style-check --kind pr-body` on the posted text: 0 failures, 0 warnings.
