# Responses, council RESUBMIT-V3-core-admin-PR-1029-prose round 1 (prose, cut-only)

Written by Claude Opus 5.5, 2026-12-16. Result: clean. Cut by GPT 6.3 Astra (13 cuts applied, 0 not found); fresh reader GPT 6.3 Astra restated what goes wrong and what the change does.

What the author did with the cut text, as the round's next step says:
- Took `cut-body-round1.md` as the text. No cut removed a required fact: the grounds, both behaviour changes (the `default_netvm` refusal and the paused-HVM refusal, read from the code) and the untested cases stay.
- Of the six sentences the reader would skip (answer 6), kept two because they hold the shown result of the security grounds ("The issue's Linux reproducer showed this on Qubes OS 4.3.2." and the 19-packets sentence), and deleted four that hold no required fact: the stopgap attribution, the `virt_mode` quote, "The interface identifies affected qubes." and the commit-split sentence.
- Removed one leading space a cut left at a paragraph start, and added the disclosure sentence last (shortened once to stay under the long-sentence limit).

`style-check --kind pr-body` on the result (`PR-1029/style-body.txt`): 0 failures, 2 warnings. S6 on the first sentence: it carries the attacker, what it controls and the boundary in the form the grounds need, as the cut left it. W12 on "the stubdomain's interface ... the qube's stubdomain": two short possessives in the sentence that states the change, as the cut left it.
