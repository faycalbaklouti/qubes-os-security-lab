# Responses to round 4, RESUBMIT-ISSUES-qi-4-11374 (QubesOS/qubes-issues#11374)

Round 4 is clean: GPT 6.3 Astra ("ready after the non-blocking changes"), Gemini 4 Neon and Gemini 4 Carbon (both "ready"), no blocking point.

Gemini 4 Carbon completed a review of this item for the first time in this round. The disclosure rule asks the model line to name every model that did a step, so the line must add it. That is a change after the last regular round, so the text goes through the one arbiter round that the council skill allows after round 4. Its question lists the three changes (Claude Opus 5.5, 15 Dec). `diff-to-arbiter.txt` in this folder shows them, and no other byte changed.

## Non-blocking points

GPT 6.3 Astra:
- "The policy example above assumes a custom rule for single features." repeats the summary. Fixed: deleted. The unit-test scope sentence stays.
- Release, summary, reproduction, Expected, links, disclosure: keep. Kept.

Gemini 4 Neon:
- The same repeated sentence. Fixed: deleted.
- "which came with ..." attached to "a feature name". Fixed: "That code came with QubesOS/qubes-core-admin@c62902d2bb4b." The 12-character hash stays: it resolves on GitHub, and changing it changes nothing for the reader.
- README wording about the package-repository lines. Not changed: the README says each test run starts with those lines, and the failing run shows them. The control run's clipping has its own sentence since round 3.

Gemini 4 Carbon: no change asked.

Model line: Gemini 4 Carbon is added to the review list.
