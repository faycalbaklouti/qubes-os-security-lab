Below are a draft and the fact sheet it was written from. Make the draft shorter without changing what it says.

- draft: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/body.md
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/CONTEXT.md
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/RULE-CHANGE.md
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/round-1-RESPONSES.md
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/round-2-RESPONSES.md
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/VERBATIM-CHECK.txt
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/tree-check.txt
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/proof-README.md
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/pr-485.diff
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/current-body.md
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/run-10996-before.log
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/10996-before-terminal.log
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/run-10996-after.log
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/regress-10996.log
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/A-tests-only-on-main.log
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/baseline-main.log
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/A-full-suite.log
- fact sheet or context: /srv/lanes/council/MARTA-485-READABLE/round-3/inputs/in-ctr-test.sh

Return a list of edits, one per line:
DELETE "<exact text from the draft>" because <reason>
REPLACE "<exact text>" WITH "<shorter plain text>" because <reason>

Look for sentences that restate the title or the diff, explain how Qubes OS works, give a second example of the same point, tell how the bug was found, put testing details outside the testing fold, reassure the reader about what was kept or left unchanged, hedge without a reason, or carry more than two code names.

Each edit removes or shortens text, and every claim stays as it is. Never cut the security grounds, a behaviour change, the issue line, the proof link or the final disclosure line. If nothing should go, return NO EDITS.
