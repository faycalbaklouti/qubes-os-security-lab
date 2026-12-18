Below are a draft and the fact sheet it was written from. Make the draft shorter without changing what it says.

- draft: /srv/lanes/council/DOCS-PROOFS-05-A2/round-3/inputs/docs.patch
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-05-A2/round-3/inputs/CONTEXT.md
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-05-A2/round-3/inputs/PLAN.md
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-05-A2/round-3/inputs/RESPONSES-round-1.md
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-05-A2/round-3/inputs/RESPONSES-round-2.md
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-05-A2/round-3/inputs/ctx-261-after.png
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-05-A2/round-3/inputs/ctx-261-before.png
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-05-A2/round-3/inputs/ctx-712-after.png
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-05-A2/round-3/inputs/ctx-712-before.png
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-05-A2/round-3/inputs/ctx-win19-after.png
- fact sheet or context: /srv/lanes/council/DOCS-PROOFS-05-A2/round-3/inputs/ctx-win19-before.png

Return a list of edits, one per line:
DELETE "<exact text from the draft>" because <reason>
REPLACE "<exact text>" WITH "<shorter plain text>" because <reason>

Look for sentences that restate the title or the diff, explain how Qubes OS works, give a second example of the same point, tell how the bug was found, put testing details outside the testing fold, reassure the reader about what was kept or left unchanged, hedge without a reason, or carry more than two code names.

Each edit removes or shortens text, and every claim stays as it is. Never cut the security grounds, a behaviour change, the issue line, the proof link or the final disclosure line. If nothing should go, return NO EDITS.
