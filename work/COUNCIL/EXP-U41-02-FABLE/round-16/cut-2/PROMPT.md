Below are a draft and the fact sheet it was written from. Make the draft shorter without changing what it says.

- draft: /srv/lanes/council/EXP-U41-02-FABLE/round-16/inputs/0001-igb-remove-the-MAC-filters-of-a-VF-when-the-VF-is-re.patch
- fact sheet or context: /srv/lanes/council/EXP-U41-02-FABLE/round-16/inputs/ctx-review-frame.md
- fact sheet or context: /srv/lanes/council/EXP-U41-02-FABLE/round-16/inputs/ctx-review-frame-r15.md
- fact sheet or context: /srv/lanes/council/EXP-U41-02-FABLE/round-16/inputs/ctx-hold.txt
- fact sheet or context: /srv/lanes/council/EXP-U41-02-FABLE/round-16/inputs/ctx-PLAN.md
- fact sheet or context: /srv/lanes/council/EXP-U41-02-FABLE/round-16/inputs/ctx-round14-responses.md
- fact sheet or context: /srv/lanes/council/EXP-U41-02-FABLE/round-16/inputs/ctx-round15-responses.md
- fact sheet or context: /srv/lanes/council/EXP-U41-02-FABLE/round-16/inputs/ctx-results.txt
- fact sheet or context: /srv/lanes/council/EXP-U41-02-FABLE/round-16/inputs/ctx-checks.txt
- fact sheet or context: /srv/lanes/council/EXP-U41-02-FABLE/round-16/inputs/ctx-rebase.txt
- fact sheet or context: /srv/lanes/council/EXP-U41-02-FABLE/round-16/inputs/ctx-kernel-process.txt
- fact sheet or context: /srv/lanes/council/EXP-U41-02-FABLE/round-16/inputs/ctx-after-series.c
- fact sheet or context: /srv/lanes/council/EXP-U41-02-FABLE/round-16/inputs/ctx-tree.txt

Return a list of edits, one per line:
DELETE "<exact text from the draft>" because <reason>
REPLACE "<exact text>" WITH "<shorter plain text>" because <reason>

Look for sentences that restate the title or the diff, explain how Qubes OS works, give a second example of the same point, tell how the bug was found, put testing details outside the testing fold, reassure the reader about what was kept or left unchanged, hedge without a reason, or carry more than two code names.

Each edit removes or shortens text, and every claim stays as it is. Never cut the security grounds, a behaviour change, the issue line, the proof link or the final disclosure line. If nothing should go, return NO EDITS.
