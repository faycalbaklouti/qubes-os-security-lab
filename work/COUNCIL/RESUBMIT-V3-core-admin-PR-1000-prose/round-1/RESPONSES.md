# Responses, council RESUBMIT-V3-core-admin-PR-1000-prose round 1 (prose, cut-only)

Written by Claude Opus 5.5, 2026-12-16. Result: clean. Cut by GPT 6.3 Astra (10 cuts applied, 0 not found); fresh reader GPT 6.3 Astra restated what goes wrong and what the change does.

What the author did with the cut text, as the round's next step says:
- Took `cut-body-round1.md` as the text. No cut removed a required fact: the security grounds, the limit (existing disposables keep no `firewall.xml`) and the untested cases stay; "not real hardware" left the first testing sentence but stays in the last one.
- Deleted the one sentence the reader would skip (answer 6): "The first commit is the fix; the second adds its test." It holds no required fact.
- Added the disclosure sentence last.

`style-check --kind pr-body` on the result (`PR-1000/style-body.txt`): 0 failures, 1 warning. W11 on the sentence with `systemctl restart qubesd`, `accept` and `action=accept`: these are the literal observed values of the shown result of the security grounds, so they stay.
